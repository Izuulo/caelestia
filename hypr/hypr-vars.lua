-- Caelestia variable overrides (loaded by Caelestia's hyprland.lua from ~/.config/caelestia/hypr-vars.lua,
-- which dots links here). Same apps as yomichi, so trying Caelestia doesn't mean new apps.
-- The wallpaper's colours (caelestia scheme: dynamic, tonalspot, dark), rewritten on every wallpaper change.
local scheme = require("scheme.current")

return {
    -- Look: see-through, blurred windows with a 2px border in the wallpaper's colour on the focused one
    windowBorderSize           = 2,
    activeWindowBorderColour   = "rgba(" .. scheme.primary .. "ff)",
    inactiveWindowBorderColour = "rgba(" .. scheme.onSurfaceVariant .. "11)",
    windowOpacity              = 0.92,     -- apps without their own glass; kitty does its own (hypr-user.lua)
    blurSize                   = 10,
    blurPasses                 = 3,

    terminal     = "kitty",
    browser      = "brave --password-store=kwallet6",
    editor       = "zeditor",
    fileExplorer = "luciole",
    cursorTheme  = "WhiteSur-cursors",

    -- The shared keybinds (yomichi's config/hypr/binds-shared.lua, loaded by hypr-user.lua) win on every key they
    -- use. Caelestia's features that lived on those keys move here instead of disappearing:
    kbLauncher           = "SUPER + SHIFT + Space",        -- was Super tap (now Spotlight)
    kbShowSidebar        = "SUPER + ALT + N",              -- was Super+N (now nvim)
    kbScreenshot         = "CTRL + Print",                 -- was Print (now yomichi's screenshot.sh)
    kbScreenshotFreeze   = "SUPER + CTRL + SHIFT + S",     -- was Super+Shift+S (now yomichi's region shot)
    kbClipboard          = "SUPER + CTRL + V",             -- was Super+V (now Spotlight's clipboard)
    kbSpecialWs          = "CTRL + SUPER + S",             -- toggle-and-launch versions; Super+S/M/D/Ctrl+Shift+Esc
    kbMusicWs            = "CTRL + SUPER + M",             --   are the plain yomichi toggles now
    kbCommunicationWs    = "CTRL + SUPER + D",
    kbSystemMonitorWs    = "CTRL + SUPER + Escape",
    -- Same job as the shared key, so no second key: media and mute go through playerctl/wpctl (no Caelestia OSD).
    kbMediaToggle        = "",
    kbMediaNext          = "",
    kbMediaPrev          = "",
    kbVolumeMute         = "",
    kbColorPicker        = "",
}
