<div align="center">

# 月夜 tsukiyo

**A moonlit Hyprland rice built on [Caelestia](https://github.com/caelestia-dots/caelestia):<br>
see-through glass, colours that follow the wallpaper, a Spotlight-style launcher and animated wallpaper transitions.**

![Hyprland](https://img.shields.io/badge/Hyprland-Lua_config-58E1FF?style=flat-square&logo=hyprland&logoColor=white)
![Quickshell](https://img.shields.io/badge/Quickshell-QML-8A7CFF?style=flat-square)
![CachyOS](https://img.shields.io/badge/CachyOS-Arch-1793D1?style=flat-square&logo=archlinux&logoColor=white)
![License](https://img.shields.io/badge/license-GPL--3.0-lightgrey?style=flat-square)

<img src="docs/screenshots/lockscreen.webp" alt="tsukiyo lock screen: weather, clock, system stats and media" width="100%">

</div>

<!-- More shots: run scripts/screenshots.sh (unlocked, on an empty workspace), then uncomment this gallery.
| | |
|---|---|
| ![Desktop](docs/screenshots/desktop.webp) | ![Launcher with Spotlight](docs/screenshots/launcher.webp) |
| ![Dashboard](docs/screenshots/dashboard.webp) | ![Wallpaper strip](docs/screenshots/wallpapers.webp) |
-->

## What's in it

| | |
|---|---|
| 🌙 **Glass look** | Caelestia's shell, forked: see-through panels, lighter blur, wallpaper-coloured borders, and a readable light mode that crossfades when it flips. |
| 🔎 **Spotlight** | A Spotlight-style search inside Caelestia's launcher: apps, windows, files, calculator, web, emoji, clipboard, actions and plugins (Tankobon, power, settings, …). |
| 🖼️ **Wallpapers** | A wallpaper strip (`Alt+X`) for pictures, videos and Wallpaper Engine scenes, Wallhaven and Steam Workshop downloads, and a "Recent" tab. |
| ✨ **wallfx** | Wallpaper transitions: a line draws the new wallpaper's subject, fills it in, and the rest grows out of it. Crops follow the subject on each screen. |
| 🎨 **Theming** | `tm` / `theme-mode`: wallpaper-coloured or monochrome, light or dark. kitty, Luciole, Tankobon, GTK, Qt, nvim, Spotify and the Wooting keyboard follow along. |
| 🔐 **Login** | A Quickshell greetd greeter styled like Caelestia's lock (same colours, wallpaper, avatar and clock, kept in sync automatically), with a plain-text fallback so you can always get in. |

## Layout

```
tsukiyo/
├── shell/           Caelestia's shell QML (forked from caelestia-dots/shell, version in shell/.upstream-version)
├── spotlight/       Spotlight: search engine + plugins, hosted by the launcher drawer
├── wallpaper/       wallpaper picker (skwd-wall based) and wallfx/ transitions
├── wallpapers/      a few wallpapers of my own (sources in wallpapers/SOURCES.md)
├── hypr/            hypr-user.lua + hypr-vars.lua (Caelestia's hooks), local.lua (this machine's monitors, not committed)
│   └── shared/      keybinds (binds-shared.lua) and the scripts they run (screenshots, clipboard, …)
├── login/           greetd greeter and the lock screen it reuses
├── config/          app configs: kitty, nvim, fastfetch, gtk, ghostty, luciole, btop, cava, yazi, spicetify, …
├── themes/          matugen templates, Kvantum, Brave theme
├── bin/             qs wrapper (upstream Quickshell for Caelestia), tm/theme-mode, wooting-sync, game launchers
├── fish/            fish additions (fastfetch wrapper, completions, cachyupdate)
├── kitty/           Caelestia's kitty glass
├── systemd/         user services: wallfx, skwd-daemon drop-in, Spotlight index, auto-tagging
├── checks/ tests/   preflight checks and tests (tests/run.sh)
└── install.sh       links all of the above into place
```

## Install

On Arch / CachyOS with Hyprland:

```sh
git clone https://github.com/Izuulo/tsukiyo.git ~/tsukiyo
cd ~/tsukiyo
./install.sh --dry-run    # see what would change
./install.sh              # link configs, clone Caelestia's dots, install services, build upstream Quickshell
```

- `install.sh` never deletes anything. A real file or folder where a link goes is moved to
  `~/.local/state/tsukiyo/backup/<date>/`. Re-running it is safe, and `--links` does only the links.
- Put your monitors in `hypr/local.lua`; it starts as a copy of `local.example.lua`.
- Caelestia's shell needs **upstream** Quickshell, while skwd-wall needs the system `qs` (noctalia-qs).
  `scripts/build-quickshell.sh` builds upstream into `~/.local/opt/quickshell-upstream`, and `bin/qs` sends
  `qs -c caelestia` there and everything else to `/usr/bin/qs`. Rebuild after a Qt update: `scripts/build-quickshell.sh --rebuild`.
- Packages: `caelestia-shell caelestia-cli foot kitty fish starship app2unit matugen skwd-daemon`
  (the installer lists the missing ones). The `caelestia-shell` version must match `shell/.upstream-version`.

## Keys

| Keys | Does |
|---|---|
| `Super` (tap) / `Super+Space` | launcher with Spotlight |
| `Super+V` | clipboard history |
| `Alt+X` | wallpaper strip |
| `Super+Shift+T` | monochrome ⇄ wallpaper colours |
| `Super+T` / `Super+N` / `Super+W` / `Super+E` | kitty / Neovim / browser / files |
| `Super+Q` · `Super+F` · `Super+Alt+Space` | close · fullscreen · float |
| `Super+1…0` · `Super+Alt+1…0` | go to · move to workspace |
| `Super+S` / `Super+M` / `Super+D` | scratchpad / music / chat workspace |
| `Super+Shift+S` · `Print` · `Super+Shift+A` | region shot · screen shot · annotate |
| `Super+Shift+Space` · `Super+Alt+N` | Caelestia's own launcher · sidebar |

The full list is in [`hypr/shared/binds-shared.lua`](hypr/shared/binds-shared.lua) (Spotlight's guide, `Ctrl+/`, reads it too).

## Working on it

```sh
cd ~/tsukiyo
tests/run.sh                     # shell loads, no stray keyring/polkit agent, JS tests, no personal details
caelestia shell -r               # restart the shell after QML changes
hyprctl reload                   # after hypr/ changes
scripts/screenshots.sh           # retake the README screenshots
```

Updating Caelestia's shell when `caelestia-shell` moves to a new tag:

```sh
git subtree pull --prefix shell https://github.com/caelestia-dots/shell.git <tag> --squash
echo <tag> > shell/.upstream-version
```

## Credits

- [caelestia-dots](https://github.com/caelestia-dots) for Caelestia's shell and Hyprland dots, which this is built on (GPL-3.0).
- [skwd-wall](https://github.com/liixini/skwd-wall) by liixini, the base of the wallpaper picker (MIT, `wallpaper/LICENSE`).
- [pocket-dots](https://github.com/diegoMalagrida/pocket-dots) by diegoMalagrida, where wallfx comes from (GPL-3.0).
- [Quickshell](https://quickshell.org), [Hyprland](https://hyprland.org), [matugen](https://github.com/InioX/matugen).

Previously part of [yomichi](https://github.com/Izuulo/yomichi), my earlier from-scratch desktop.

GPL-3.0, see [LICENSE](LICENSE).
