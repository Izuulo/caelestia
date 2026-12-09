#!/bin/sh
# Go/no-go for the Spotlight-in-Caelestia launcher: Spotlight's apps and calc providers must run under the
# upstream Quickshell Caelestia uses. Offscreen, no session bus, own runtime dir (can't touch the desktop).
# usage: checks/check-spotlight-spike.sh   (needs YOMICHI_SPOTLIGHT, default ~/.config/quickshell/spotlight)
R=$(cd "$(dirname "$0")/.." && pwd)
upstream=${QS_UPSTREAM:-$HOME/.local/opt/quickshell-upstream}
export YOMICHI_SPOTLIGHT=${YOMICHI_SPOTLIGHT:-$HOME/.config/quickshell/spotlight}
rt=$(mktemp -d) || exit 1; chmod 700 "$rt"
out=$(env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE XDG_RUNTIME_DIR="$rt" \
      DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent QT_QPA_PLATFORM=offscreen \
      QML_IMPORT_PATH="$upstream/lib/qt6/qml" timeout 15 "$upstream/bin/qs" -p "$R/checks/spotlight-spike" -n 2>&1)
rm -rf "$rt"
printf '%s\n' "$out" | sed 's/\x1b\[[0-9;]*m//g' | grep -E 'SPIKE|ERROR|WARN' | head -20
printf '%s\n' "$out" | grep -q 'SPIKE apps \[.' && printf '%s\n' "$out" | grep -q 'SPIKE calc \["8"\]' && { echo "SPIKE OK"; exit 0; }
echo "SPIKE FAILED"; exit 1
