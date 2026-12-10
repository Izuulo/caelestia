# Caelestia's fish sources ~/.config/caelestia/user-config.fish (dots links it here). Same fastfetch as yomichi:
# its config and art (~/.config/fastfetch stays yomichi's under this profile), the `fastfetch art|inv|reg|flip`
# wrapper and its completions, the `ff` abbreviation, and yomichi's plain-fastfetch greeting instead of Caelestia's
# banner + `fastfetch --key-padding-left 5` (that padding misaligns the art's labels).
# This repo sits in yomichi/external/caelestia when yomichi is installed; yomichi's fish config is then ../../config/fish.
set -l yfish (path resolve (path dirname (path resolve (status filename)))/../../../config/fish)
if test -d "$yfish"
    test -f $yfish/functions/fastfetch.fish; and source $yfish/functions/fastfetch.fish
    test -f $yfish/conf.d/fastfetch-art.fish; and source $yfish/conf.d/fastfetch-art.fish
    # Tab completions of yomichi's own tools (`tm`): Caelestia's ~/.config/fish isn't ours, so add the folder to the path
    test -d $yfish/completions; and not contains $yfish/completions $fish_complete_path; and set -a fish_complete_path $yfish/completions
end
abbr -a ff fastfetch

function fish_greeting
    fastfetch
end

# zoxide: Caelestia's config.fish inits it as `cd` only (`--cmd cd`), so `z`/`zi` didn't exist. Add them on top.
if functions -q __zoxide_z
    function z --wraps=__zoxide_z --description 'zoxide jump'
        __zoxide_z $argv
    end
    function zi --wraps=__zoxide_zi --description 'zoxide interactive jump'
        __zoxide_zi $argv
    end
end

# Colour in the terminal: under the monochrome scheme (theme-mode) Caelestia's sequences.txt (cat'ed just before
# this file) sets ANSI colours 0-15 to greys, so fish highlighting/starship/ls all went monochrome. Reset just the
# 16-colour palette (OSC 104) back to the terminal's own (kitty: matugen-colors.conf) and keep the grey bg/fg.
if string match -q '*"variant": "monochrome"*' < ~/.local/state/caelestia/scheme.json 2>/dev/null
    printf '\e]104\e\\'
end
