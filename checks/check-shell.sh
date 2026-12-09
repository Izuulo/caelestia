#!/bin/sh
# dots preflight for the caelestia profile: Caelestia's shell must load with the qs the profile uses
# (bin/qs: upstream Quickshell from a private prefix for `-c caelestia`, see config/dots/README.md).
# noctalia-qs, the system qs, can't load it ("Unrecognized pragma DefaultEnv").
# Loaded offscreen with its own runtime dir and no session bus or display, so it can't touch the running desktop.
# Offscreen has no layer shell, so a good load stops at its first window: Qt reports that as a chain
# "Failed to load configuration / caused by … / caused by …: No PanelWindow backend loaded." That chain is fine
# when it ends there; any other root cause, or an ERROR outside the chain, fails the check.
# Loads this repo's shell/ by path, so it works before the switch (~/.config/quickshell/caelestia only exists while
# Caelestia is active).
R=$(cd "$(dirname "$0")/.." && pwd)                 # the Izuulo/caelestia checkout
upstream=${QS_UPSTREAM:-$HOME/.local/opt/quickshell-upstream}
QS=${DOTS_CAELESTIA_QS:-$upstream/bin/qs}
[ -f "$R/shell/shell.qml" ] || { echo "no Caelestia shell in $R/shell (dots install caelestia)"; exit 1; }
rt=$(mktemp -d) || exit 1
chmod 700 "$rt"
out=$(env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE XDG_RUNTIME_DIR="$rt" \
      DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent QT_QPA_PLATFORM=offscreen \
      QML_IMPORT_PATH="$upstream/lib/qt6/qml" timeout 8 "$QS" -p "$R/shell" -n 2>&1)
rm -rf "$rt"
errs=$(printf '%s\n' "$out" | sed 's/\x1b\[[0-9;]*m//g' | grep 'ERROR')
root=$(printf '%s\n' "$errs" | grep 'caused by' | tail -1)
other=$(printf '%s\n' "$errs" | grep -v -e 'Failed to load configuration' -e 'caused by' -e '^$')
if [ -n "$other" ] || { [ -n "$root" ] && ! printf '%s' "$root" | grep -q 'No PanelWindow backend loaded'; }; then
    printf '%s\n' "${other:-$root}" | head -3
    if [ -x "$upstream/bin/qs" ]; then
        echo "Caelestia's shell doesn't load with $upstream/bin/qs ($("$upstream/bin/qs" --version 2>&1 | head -1))."
        echo "Rebuild it after a Qt update: dots install caelestia --rebuild-qs"
    else
        echo "Caelestia's shell needs upstream Quickshell in $upstream (the system qs is $(pacman -Qqo /usr/bin/qs 2>/dev/null || echo unknown))."
        echo "Build it (no root): dots install caelestia"
    fi
    exit 1
fi
# The QML must match the installed C++ plugin (the AUR caelestia-shell package): warn when they drift apart.
want=$(cat "$R/shell/.upstream-version" 2>/dev/null); have=$(pacman -Q caelestia-shell 2>/dev/null | awk '{print $2}')
case $have in "${want#v}"-*) ;; *) echo "warning: shell/ is ${want:-unknown}, installed caelestia-shell is ${have:-missing}" >&2 ;; esac
exit 0
