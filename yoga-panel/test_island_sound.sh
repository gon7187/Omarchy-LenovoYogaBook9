#!/bin/bash
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
export HOME="$fixture"
export XDG_CONFIG_HOME="$fixture/.config"
plugin="$XDG_CONFIG_HOME/omarchy/plugins/caionazario.island"
"$here/install-island-sound.sh" --no-start
[[ ! -e "$plugin" ]]
mkdir -p "$plugin"
cd "$plugin"
git init -q
cat > Service.qml <<'QML'
  NotificationFeed {
    id: notificationFeed

    serverEnabled: notificationTakeover.claimsNotifications
  }

  NotificationTakeover {
QML
"$here/install-island-sound.sh" --no-start
"$here/install-island-sound.sh" --no-start
[[ $(grep -c 'id: notificationChime' Service.qml) == 1 ]]
git apply --reverse --check "$here/island-notification.patch"
test -s "$HOME/.local/share/sounds/island/notification.wav"
