#!/bin/bash
# Build hyprbars (window title bars with a touch-friendly close button and
# drag-to-move) for the running Hyprland. Upstream pins a plugins commit per
# Hyprland commit in hyprpm.toml; hyprpm itself needs root, this does not.
set -euo pipefail
cd -- "$(dirname -- "$0")"
mkdir -p build
cache=${XDG_CACHE_HOME:-$HOME/.cache}/yoga-panel/hyprland-plugins
[[ -d $cache/.git ]] || git clone -q --filter=blob:none https://github.com/hyprwm/hyprland-plugins "$cache"
hyprland=$(hyprctl version -j | python3 -c "import json,sys;print(json.load(sys.stdin)['commit'])")
pin() { git -C "$cache" show origin/HEAD:hyprpm.toml | awk -F'"' -v sha="$hyprland" '$2 == sha { print $4 }'; }
commit=$(pin)
if [[ -z $commit ]]; then
    git -C "$cache" fetch -q origin
    commit=$(pin)
fi
[[ -n $commit ]] || { echo "hyprbars: no plugins commit pinned for Hyprland $hyprland" >&2; exit 1; }
git -C "$cache" cat-file -e "$commit^{commit}" 2>/dev/null || git -C "$cache" fetch -q origin "$commit"
src=$(mktemp -d); temporary=; trap 'rm -rf -- "$src" ${temporary:+"$temporary"}' EXIT
git -C "$cache" archive "$commit" hyprbars | tar -x -C "$src"
# Keep touch controls inside the window without reserving a title-bar row.
matched=false
for overlay in hyprbars-overlay-057.patch hyprbars-overlay.patch hyprbars-native-grip.patch; do
    [[ -s $overlay ]] || continue
    if patch --batch --forward --fuzz=0 --dry-run -s -d "$src" -p1 < "$overlay"; then
        patch --batch --forward --fuzz=0 -s -d "$src" -p1 < "$overlay"
        matched=true
        break
    fi
done
"$matched" || { echo 'No matching Yoga grip patch' >&2; exit 1; }
cp -- touch_transfer.hpp "$src/hyprbars/touch_transfer.hpp"
g++ -std=c++2b -O2 -Wall -Wextra -Werror -I"$src/hyprbars" test_touch_transfer.cpp -o "$src/test-touch-transfer"
"$src/test-touch-transfer"
temporary=$(mktemp build/hyprbars.XXXXXX.so)
# pkg-config emits separate compiler arguments.
# shellcheck disable=SC2046
g++ -std=c++2b -O2 -shared -fPIC -fno-gnu-unique -w $(pkg-config --cflags pixman-1 libdrm hyprland libinput libudev wayland-server xkbcommon) \
  "$src"/hyprbars/{main,barDeco,BarPassElement}.cpp -o "$temporary"
# Atomic replacement never truncates the inode mapped by a running compositor.
mv -- "$temporary" build/hyprbars.so
