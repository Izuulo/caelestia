#!/usr/bin/env bash
# Checks for this repo: the shell loads with upstream Quickshell, and no personal details are committed.
set -u
R=$(cd "$(dirname "$0")/.." && pwd); fail=0
"$R/checks/check-shell.sh" || fail=1
node --test "$R"/tests/*.test.mjs >/dev/null || { echo "node tests failed: node --test tests/*.test.mjs"; fail=1; }
if git -C "$R" grep -nE '/home/[a-z]|@gmail\.|192\.168\.' -- ':!shell' ':!tests/run.sh'; then
    echo "personal details committed"; fail=1
fi
[ $fail -eq 0 ] && echo "caelestia: ok"
exit $fail
