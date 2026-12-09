# Caelestia's fish sources ~/.config/caelestia/user-config.fish (dots links it here). Same fastfetch as yomichi:
# its config and art (~/.config/fastfetch stays yomichi's under this profile), the `fastfetch art|inv|reg|flip`
# wrapper and its completions, the `ff` abbreviation, and yomichi's plain-fastfetch greeting instead of Caelestia's
# banner + `fastfetch --key-padding-left 5` (that padding misaligns the art's labels).
# This repo sits in yomichi/external/caelestia when yomichi is installed; yomichi's fish config is then ../../config/fish.
set -l yfish (path resolve (path dirname (path resolve (status filename)))/../../../config/fish)
if test -d "$yfish"
    test -f $yfish/functions/fastfetch.fish; and source $yfish/functions/fastfetch.fish
    test -f $yfish/conf.d/fastfetch-art.fish; and source $yfish/conf.d/fastfetch-art.fish
end
abbr -a ff fastfetch

function fish_greeting
    fastfetch
end
