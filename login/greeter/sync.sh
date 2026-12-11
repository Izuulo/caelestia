#!/bin/sh
# Copy the greeter (login screen) + what it needs from your Caelestia setup (colour scheme, wallpaper, avatar,
# Google Sans Flex, 12/24 h clock) into /var/lib/qs-greeter, where the `greeter` user can read them (it can't
# read ~). Runs on every Caelestia wallpaper/scheme change (systemd/tsukiyo-greeter-sync.path) and from
# install.sh. /var/lib/qs-greeter is owned by you, no root.
set -e
D=${QS_GREETER_DATA:-/var/lib/qs-greeter}   # override for previews
[ -w "$D" ] || { echo "sync.sh: $D missing or not writable (run install.sh first)" >&2; exit 1; }
G="$HOME/.config/quickshell/greeter"
S="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia"
T="$(readlink -f "$G/../..")"                    # tsukiyo root (greeter -> tsukiyo/login/greeter)
put() { cp -fL "$1" "$D/$2.tmp" && mv -f "$D/$2.tmp" "$D/$2"; }   # atomic: the greeter may be reading

cp -f "$G/user-session.sh" "$D/user-session.sh.tmp" && chmod 755 "$D/user-session.sh.tmp" && mv -f "$D/user-session.sh.tmp" "$D/user-session.sh"
cp -f "$G/shell.qml" "$G/CaelestiaSurface.qml" "$D/"
sed -i "s/@GREETER_USER@/$(id -un)/" "$D/shell.qml"   # the login screen logs in as whoever runs sync.sh
rm -f "$D/LockSurface.qml" "$D/Cat.qml" "$D/Digit.qml" "$D/MediaCard.qml" "$D/colors.json"   # old yomichi look

[ -f "$S/scheme.json" ] && put "$S/scheme.json" scheme.json
if [ -e "$S/wallpaper/current" ]; then put "$S/wallpaper/current" wallpaper
elif [ -e "$HOME/.cache/hypr-wallpaper-current" ]; then put "$HOME/.cache/hypr-wallpaper-current" wallpaper; fi
if [ -e "$HOME/.face" ]; then put "$HOME/.face" face; else rm -f "$D/face"; fi
F="$T/shell/assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf"
[ -f "$F" ] && { cmp -s "$F" "$D/GoogleSansFlex.ttf" 2>/dev/null || put "$F" GoogleSansFlex.ttf; }

# 12 h clock: Caelestia's services.clockFormat if set, else your locale (the greeter's own locale may differ)
fmt=$(python3 -c 'import json,sys
try: print(json.load(open(sys.argv[1])).get("services",{}).get("clockFormat",""))
except Exception: print("")' "$HOME/.config/caelestia/shell.json" 2>/dev/null)
case "$fmt" in
    *[Tt]welve*|12*) tw=true ;;
    *[Tt]wenty*|24*) tw=false ;;
    *) case "$(locale -k LC_TIME 2>/dev/null | sed -n 's/^t_fmt=//p')" in *%p*|*%r*|*%I*) tw=true ;; *) tw=false ;; esac ;;
esac
printf '{"twelveHour": %s}\n' "$tw" > "$D/settings.json"
chmod -R a+rX "$D"
