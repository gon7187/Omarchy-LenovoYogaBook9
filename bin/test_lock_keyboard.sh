#!/bin/bash
# Exercise the real installer with an isolated home and desktop IPC boundary.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
task=$(mktemp -d)
trap 'rm -rf "$task"' EXIT
export HOME="$task/home" PATH="$task/bin:$PATH" LOCK_TEST="$task"
mkdir -p "$HOME" "$task/bin" "$task/builtin" "$task/repo/bin" "$task/repo/config/omarchy/lock" "$task/repo/config/omarchy/hooks"
cp /usr/share/omarchy/shell/plugins/lock/{Service.qml,LockView.qml,manifest.json,FingerprintModel.js} "$task/builtin/"
sed -e "s|^BUILTIN=.*|BUILTIN=$task/builtin|" "$repo/bin/yoga-lock-keyboard" > "$task/repo/bin/yoga-lock-keyboard"
cp "$repo/config/omarchy/lock/TouchKeys.qml" "$task/repo/config/omarchy/lock/"
cp "$repo/config/omarchy/hooks/90-yoga-check" "$task/repo/config/omarchy/hooks/"
run="$task/repo/bin/yoga-lock-keyboard"
cat > "$task/bin/omarchy-shell" <<'EOF'
#!/bin/bash
set -eu
case "$*" in
  'lock status') cat "${LOCK_TEST}/status" ;;
  'shell rescanPlugins') exit 1 ;;
  *) exit 2 ;;
esac
EOF
cat > "$task/bin/omarchy" <<'EOF'
#!/bin/bash
set -eu
case "$*" in
  'plugin list --json')
    count=$(cat "$LOCK_TEST/discovery" 2>/dev/null || echo 0)
    echo "$((count + 1))" > "$LOCK_TEST/discovery"
    if (( count < 2 )); then echo '[]'; else jq -n --arg id "$(id -un).lock" '[{id:$id}]'; fi
    ;;
  'plugin enable '* )
    test "$(cat "$LOCK_TEST/discovery")" -ge 3
    jq -n --arg id "$3" '{plugins:[{id:$id}],disabledPlugins:["omarchy.lock"]}' > "$HOME/.config/omarchy/shell.json"
    # Omarchy may lose the IPC reply after applying the clone selection.
    exit 1
    ;;
  'plugin disable '* ) echo '{"plugins":[],"disabledPlugins":[]}' > "$HOME/.config/omarchy/shell.json" ;;
  'hook install post-update '* )
    mkdir -p "$HOME/.config/omarchy/hooks/post-update.d"
    cp "$4" "$HOME/.config/omarchy/hooks/post-update.d/"
    ;;
  'restart shell')
    grep -q 'TouchKeys { view: root }' "$HOME/.config/omarchy/plugins/$(id -un).lock/LockView.qml"
    echo restart >> "$LOCK_TEST/events"
    ;;
  *) exit 2 ;;
esac
EOF
chmod +x "$task/bin/omarchy" "$task/bin/omarchy-shell"
echo '{"locked":false,"requested":false}' > "$task/status"
before=$(sha256sum "$task/builtin/"*)
bash "$run" install
clone="$HOME/.config/omarchy/plugins/$(id -un).lock"
test "$before" = "$(sha256sum "$task/builtin/"*)"
grep -q 'readonly property int idleMs: 60000' "$clone/Service.qml"
cmp "$repo/config/omarchy/lock/TouchKeys.qml" "$clone/TouchKeys.qml"
bash "$run" check
count=$(wc -l < "$task/events")
bash "$run" apply
test "$(wc -l < "$task/events")" -gt "$count"
echo '// updated upstream' >> "$task/builtin/Service.qml"
bash "$run" apply
grep -q '// updated upstream' "$clone/Service.qml"
test "$(grep -c 'TouchKeys { view: root }' "$clone/LockView.qml")" = 1
before=$(sha256sum "$clone/"*)
echo '{"locked":true,"requested":true}' > "$task/status"
if bash "$run" apply; then echo 'FAIL: refreshed an active lock' >&2; exit 1; fi
test "$before" = "$(sha256sum "$clone/"*)"
echo '{"locked":false,"requested":false}' > "$task/status"
sed -i 's/BorderSurface {/ChangedSurface {/' "$task/builtin/LockView.qml"
if bash "$run" apply; then echo 'FAIL: accepted incompatible LockView' >&2; exit 1; fi
test "$before" = "$(sha256sum "$clone/"*)"
bash "$run" remove
if bash "$run" check; then echo 'FAIL: reports removed keyboard active' >&2; exit 1; fi
echo 'PASS: keyboard installation, update, package preservation and locked/incompatible refusal'
