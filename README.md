# caelestia (riced)

[Caelestia](https://github.com/caelestia-dots) — the Quickshell desktop shell and Hyprland dots by caelestia-dots — with
my own changes on top: a see-through glass look, wallpaper-coloured window borders, and pieces of my other desktop
([yomichi](https://github.com/Izuulo/yomichi)) such as its wallpaper picker and launcher plugins.

All credit for Caelestia itself goes to caelestia-dots. This repo is GPL-3.0 like their shell.

## Layout
| Path | What |
|---|---|
| `shell/` | Caelestia's shell QML, imported from [caelestia-dots/shell](https://github.com/caelestia-dots/shell) (version in `shell/.upstream-version`) with my edits. Runs as `qs -c caelestia` when linked to `~/.config/quickshell/caelestia`. |
| `hypr/hypr-user.lua`, `hypr/hypr-vars.lua` | Additions and variable overrides for Caelestia's Hyprland config (it loads `~/.config/caelestia/hypr-user.lua` and `hypr-vars.lua`). |
| `hypr/local.lua` | This machine's lines (monitors). Not committed; start from `hypr/local.example.lua`. |
| `bin/qs` | `qs` wrapper: `qs -c caelestia` runs upstream Quickshell from a private prefix, everything else the system `qs`. |
| `checks/` | Preflight checks run before switching to Caelestia (the shell loads; no second keyring or polkit agent). |
| `tests/run.sh` | The checks plus a scan for personal details. |

## Install
With yomichi's `dots` switcher: `dots install caelestia` clones this repo into `~/yomichi/external/caelestia` (plus
caelestia-dots/caelestia for the rest of the dots) and builds upstream Quickshell; `dots switch caelestia` links it all.

By hand: install `caelestia-shell` and `caelestia-cli` (AUR, same version as `shell/.upstream-version`), the
caelestia-dots/caelestia dots, then link:
```
~/.config/quickshell/caelestia      -> shell/
~/.config/caelestia/hypr-user.lua   -> hypr/hypr-user.lua
~/.config/caelestia/hypr-vars.lua   -> hypr/hypr-vars.lua
~/.config/caelestia/hypr-local.lua  -> hypr/local.lua
~/.config/caelestia/bin             -> bin/
```

## Updating Caelestia's shell
When the `caelestia-shell` package moves to a new tag (its C++ plugin must match the QML):
```
git subtree pull --prefix shell https://github.com/caelestia-dots/shell.git <tag> --squash
echo <tag> > shell/.upstream-version
```
