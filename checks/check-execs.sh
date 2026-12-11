#!/bin/sh
# Preflight: what tsukiyo's Hyprland would start (check-execs.lua), plus a grep of
# its config tree for secret-service or polkit starters that don't go through hl.exec_cmd (exec-once lines,
# scripts, units), which our skip-list in hypr-user.lua can't catch. Never touches the running session.
D=${CAELESTIA_DOTS:-$HOME/.local/share/tsukiyo/caelestia-dots}
R=$(cd "$(dirname "$0")/.." && pwd)
[ -d "$D/hypr" ] || { echo "no Caelestia dots in $D (./install.sh)"; exit 1; }
sb=$(mktemp -d) || exit 1
trap 'rm -rf "$sb"' EXIT
# a throwaway $HOME with the links install.sh makes
mkdir -p "$sb/.config/caelestia"
ln -s "$D/hypr" "$sb/.config/hypr"
for f in hypr-user hypr-vars; do ln -s "$R/hypr/$f.lua" "$sb/.config/caelestia/$f.lua"; done
[ -f "$R/hypr/local.lua" ] && ln -s "$R/hypr/local.lua" "$sb/.config/caelestia/hypr-local.lua"
ln -s "$R/bin" "$sb/.config/caelestia/bin"
ln -s "$R" "$sb/.config/caelestia/tsukiyo"
lua=$(command -v lua5.4 || command -v lua) || { echo "no lua interpreter"; exit 1; }
HOME=$sb "$lua" "$(dirname "$0")/check-execs.lua" || exit 1
# Anything else that could start one. The two hl.exec_cmd lines in execs.lua are known and skipped by hypr-user.lua.
other=$(grep -rnE 'gnome-keyring|polkit-gnome|keepassxc.*secret|kwalletd|ksecretd' "$D/hypr" "$D/uwsm" 2>/dev/null \
        | grep -vE 'execs\.lua:[0-9]+: *hl\.exec_cmd\("(gnome-keyring-daemon|/usr/lib/polkit-gnome/)')
if [ -n "$other" ]; then
    printf '%s\n' "$other"
    echo "Caelestia's config starts a keyring or polkit agent some other way; hypr-user.lua's skip-list doesn't cover it."
    exit 1
fi
