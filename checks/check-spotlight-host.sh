#!/bin/sh
# Live check: Caelestia's shell hosts Spotlight's engine and answers queries over IPC. Never opens anything on screen.
set -e
q() { qs -c caelestia ipc call spotlight "$@"; }
trap 'q setText "" >/dev/null 2>&1' EXIT
ok=$(q dump | jq -r .ready); [ "$ok" = true ] || { echo "FAIL: engine not ready: $(q dump)"; exit 1; }
q setText "=2+2*3" >/dev/null; sleep 0.8
q dump | jq -e '.rows | map(select(. == "8")) | length > 0' >/dev/null && echo "PASS calc" || { echo "FAIL calc: $(q dump)"; exit 1; }
q setText "kitty" >/dev/null; sleep 0.5
q dump | jq -e '.rows | map(ascii_downcase) | any(. == "kitty")' >/dev/null && echo "PASS apps" || { echo "FAIL apps: $(q dump)"; exit 1; }
q setText "> power" >/dev/null; sleep 0.5
q dump | jq -e '(.rows | index("# Actions")) == null' >/dev/null && echo "PASS > is not Spotlight's" || { echo "FAIL >: Spotlight's Actions plugin answered: $(q dump)"; exit 1; }
