#!/bin/bash
# Exercise the login check without input events or real desktop services.
set -euo pipefail
check=$(realpath "$(dirname "$0")/../bin/yoga-session-check")
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p "$fixture/.local/bin"
cat > "$fixture/stub" <<'STUB'
#!/bin/bash
case ${0##*/} in
  quickshell) echo closed ;;
  yoga-mode) cat "$HOME/mode" ;;
  yoga-recovery) [[ $1 == check ]] ;;
  systemctl)
    case $2 in
      show) echo active ;;
      restart) echo "$3" >> "$HOME/restarts"; touch "$HOME/grips" ;;
    esac ;;
  hyprctl)
    case $1 in
      plugin) if [[ -e $HOME/grips ]]; then echo '[{"name":"hyprbars"},{"name":"yoga-panel-gesture"}]'; else echo '[{"name":"yoga-panel-gesture"}]'; fi ;;
      devices) cat "$HOME/devices" ;;
      monitors) cat "$HOME/monitors" ;;
      yoga-gesture-last) echo 'fingers=0' ;;
    esac ;;
esac
STUB
chmod +x "$fixture/stub"
for program in systemctl hyprctl quickshell yoga-mode yoga-recovery; do
  ln -s "$fixture/stub" "$fixture/.local/bin/$program"
done
run_check() { env HOME="$fixture" PATH="$fixture/.local/bin:$PATH" "$check"; }
echo tablet-left > "$fixture/mode"
echo '[{"name":"eDP-1","disabled":false},{"name":"eDP-2","disabled":true}]' > "$fixture/monitors"
echo '{"touch":[{"name":"ingenic-gadget-serial-and-keyboard-touchscreen-top"}]}' > "$fixture/devices"
run_check
[[ $(cat "$fixture/restarts") == yoga-window-grips.service ]]
run_check
[[ $(wc -l < "$fixture/restarts") == 1 ]]
echo stand > "$fixture/mode"
if run_check > "$fixture/result" 2>&1; then echo 'Missing lower display and sensor passed' >&2; exit 1; fi
grep -q 'экранов' "$fixture/result" && grep -q 'сенсор' "$fixture/result"
