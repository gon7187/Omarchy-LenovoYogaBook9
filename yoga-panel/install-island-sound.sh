#!/bin/bash
# Island is optional. Reapply only the tested change to the installed version.
set -euo pipefail
plugin="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/caionazario.island"
[[ -f "$plugin/Service.qml" ]] || exit 0
patch_file="$(cd -- "$(dirname -- "$0")" && pwd)/island-notification.patch"
sound_dir="$HOME/.local/share/sounds/island"
mkdir -p "$sound_dir"
if [[ ! -s "$sound_dir/notification.wav" ]]; then
  tmp=$(mktemp "$sound_dir/.notification.XXXXXX.wav")
  trap 'rm -f -- "$tmp"' EXIT
  ffmpeg -nostdin -v error -i /usr/share/sounds/freedesktop/stereo/complete.oga -c:a pcm_s16le -y "$tmp"
  mv -- "$tmp" "$sound_dir/notification.wav"
fi
cd -- "$plugin"
if ! git apply --reverse --check "$patch_file" 2>/dev/null; then
  git apply "$patch_file"
  if [[ ${1:-} != --no-start ]] && omarchy-shell shell ping >/dev/null 2>&1; then
    omarchy restart shell
  fi
fi
