-- Our additions to Caelestia's Hyprland config (Caelestia loads ~/.config/caelestia/hypr-user.lua last;
-- dots links it here while the caelestia profile is active).
local home = os.getenv("HOME")
local dots = home .. "/.local/bin/dots"

-- Caelestia's shell needs upstream Quickshell; bin/qs sends `qs -c caelestia` there and everything else to the
-- system qs (noctalia-qs). First on PATH for everything this Hyprland starts. Guarded: reloads re-run this file.
local qsbin = home .. "/.config/caelestia/bin"
local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin"
if not (":" .. path .. ":"):find(":" .. qsbin .. ":", 1, true) then hl.env("PATH", qsbin .. ":" .. path) end

-- This machine's monitors and other local lines (hypr/local.lua, gitignored; see local.example.lua)
pcall(dofile, home .. "/.config/caelestia/hypr-local.lua")

-- Caelestia's execs.lua starts gnome-keyring and polkit-gnome. Both outlive Hyprland, and gnome-keyring takes
-- org.freedesktop.secrets from KWallet: Electron apps then can't read their saved logins, in Caelestia and
-- back in yomichi. Skip them and start what yomichi starts instead (config/hypr/hyprland.lua).
local skip = { "^gnome%-keyring%-daemon", "polkit%-gnome%-authentication%-agent" }
local exec_cmd = hl.exec_cmd
hl.exec_cmd = function(cmd, ...)
    for _, pat in ipairs(skip) do
        if type(cmd) == "string" and cmd:find(pat) then return end
    end
    return exec_cmd(cmd, ...)
end

-- yomichi's hypr folder (linked here by the profile): the shared keybinds and the scripts they run. Spotlight reads
-- YOMICHI_HYPR to find its spotlight-binds.lua and the shared binds for its guide (~/.config/hypr is Caelestia's here).
local yhypr = home .. "/.config/caelestia/yomichi-hypr"
hl.env("YOMICHI_HYPR", yhypr)
hl.env("YOMICHI_SPOTLIGHT", home .. "/.config/quickshell/spotlight")   -- Spotlight's folder: its engine and plugins are hosted by Caelestia's launcher

hl.on("hyprland.start", function()
    hl.exec_cmd(dots .. " splash in")             -- "Welcome to Caelestia" until its bar is up (only right after a switch)
    hl.exec_cmd("/usr/lib/pam_kwallet_init")      -- unlock KWallet with the login password, as in yomichi
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")
end)

-- The keys every profile shares (config/hypr/binds-shared.lua). They replace Caelestia's binds on the same keys;
-- Caelestia's own features on those keys moved to other keys in hypr-vars.lua.
-- Ctrl+Super+Left/Right: the shared default steps to the next *occupied* workspace ("m+1"), which does nothing on an
-- empty desktop, so go to workspace id +/- 1 (1-10, no wrap, empty ones included) like Caelestia's own bar does.
local function step_workspace(dir)
    local m = hl.get_active_monitor()
    local cur = m and m.active_workspace and m.active_workspace.id
    if not cur or cur < 1 then return end
    local target = cur + dir
    if target >= 1 and target <= 10 then hl.dispatch(hl.dsp.focus({ workspace = target })) end
end
-- Tap Super / Super+Space / Super+V open Caelestia's own launcher (Spotlight's search is hosted inside it), so no
-- separate Spotlight daemon runs here.
dofile(yhypr .. "/binds-shared.lua")({
    scripts = yhypr .. "/scripts/", step = step_workspace,
    launcher = "qs -c caelestia ipc call drawers toggle launcher",
    clipboard = "qs -c caelestia ipc call launcher open '#'",
})

-- ## Session
hl.bind("SUPER + CTRL + ALT + Y", hl.dsp.exec_cmd(dots .. " switch yomichi"))   -- back to the yomichi desktop (dots)

-- dots switch overlay: kitty-like glass over the wallpaper, faded in and out by Hyprland (as in yomichi)
hl.layer_rule({ match = { namespace = "dots-switch" }, blur = true, animation = "fade" })

-- wallfx's transition layer animates itself: Hyprland's layer slide-in/out moved the whole wallpaper (the "jump")
hl.layer_rule({ match = { namespace = "quickshell:wallfx" }, no_anim = true })
-- the same for the video player / scene renderer: a closing one slid out OVER the transition (a ghost of the old wallpaper)
hl.layer_rule({ match = { namespace = "skwd-paper.*" }, no_anim = true })
hl.layer_rule({ match = { namespace = "linux-wallpaperengine" }, no_anim = true })

-- ## Mouse
-- Same cursor feel as yomichi: flat acceleration (same speed at any hand speed), sensitivity 0 (-1..1; lower = slower).
hl.config({ input = { accel_profile = "flat", sensitivity = 0 } })

-- ## Music
-- Spotifast (class "spotifast") isn't in Caelestia's music_player tag, so send it to the Super+M workspace like Spotify.
hl.window_rule({ match = { class = "^([Ss]potify|spotifast)$" }, workspace = "special:music" })

-- ## Theme
hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd(home .. "/.local/bin/theme-mode toggle"))   -- monochrome <-> wallpaper-coloured theme (tm)

-- ## Wallpaper
hl.bind("ALT + X", hl.dsp.exec_cmd("qs -c caelestia ipc call launcher wallpaper"))   -- wallpaper strip (>wallpaper: pictures, videos, Engine scenes, Wallhaven, Workshop); again closes it

-- ## Look
-- kitty draws its own see-through background, so Hyprland keeps it opaque and its text stays crisp.
hl.window_rule({ match = { class = "kitty" }, opacity = "1.0 override" })
-- Brave tabs with video or thumbnails stay fully solid; every other tab keeps Caelestia's windowOpacity glass. Opacity is per
-- window and Hyprland only sees the title (not the URL), so media sites are matched by name. Titles look like "(548) YouTube - Brave"
-- (home), "<video> - YouTube - Brave", "Reddit - The heart of the internet - Brave", "<post> / X - Brave". Add a site = add a
-- regex fragment to brave_media_sites. "override" is needed: without it the 1.0 is multiplied by the global windowOpacity rule.
local brave_media_sites = { "YouTube", "Twitch", "Netflix", "Crunchyroll", "Disney\\+", "Prime Video", "MyAnimeList(\\.net)?", "AniList",
                            "pixiv", "Pinterest", "Reddit", "Imgur[^-]*" }
local brave_media_title = "^(\\(\\d+\\) )?(.+ - )?(" .. table.concat(brave_media_sites, "|") .. ")( - .+)? - Brave$"
                          .. "|^.+ / X - Brave$"
hl.window_rule({ name = "brave-media-opaque", match = { class = "^(brave-browser)$", title = brave_media_title }, opacity = "1.0 override" })
hl.window_rule({ name = "pip-opaque", match = { title = "Picture(-| )in(-| )[Pp]icture" }, opacity = "1.0 override" })
-- Tankobon (anime/manga viewer) is all video and pages: no glass at all, or the wallpaper shows through the picture.
hl.window_rule({ name = "tankobon-opaque", match = { class = "^tankobon$" }, opacity = "1.0 override" })
-- wallfx renders a Wallpaper Engine scene to a still (`linux-wallpaperengine --window ... --screenshot`, shell/wallpicker/wallfx/wallfx)
-- before the outline plays over it. The window it needs is a throwaway: invisible (it still renders, opacity 0), no focus, no animation.
-- "override" is needed here too, and "0.0 0.0" does not work (the rule in config/hypr/hyprland.lua is for the yomichi profile only).
hl.window_rule({ name = "wallfx-render", match = { initial_title = "^wallpaperengine$" }, float = true, opacity = "0.0 override", no_focus = true, no_anim = true })
hl.env("CAELESTIA_KITTY", home .. "/.config/caelestia/kitty.conf")   -- the main kitty.conf includes it: 0.65 glass
-- Colours follow the wallpaper: Caelestia's dynamic scheme, pastel (tonalspot), light or dark by the wallpaper (bin/caelestia-look-init;
-- the shell's smart scheme flips it to light on a light wallpaper; caelestia-tankobon-sync feeds the Tankobon app).
hl.on("hyprland.start", function()
    hl.exec_cmd(qsbin .. "/caelestia-look-init")
end)
