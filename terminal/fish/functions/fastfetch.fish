function fastfetch --description 'fastfetch, with the dot-matrix picture when the terminal is kitty or Ghostty'
    set -l png ~/.config/fastfetch/framework-dots.png
    grep -qs '^ColorScheme=FrameworkGraphiteLight' ~/.config/kdeglobals; and test -e ~/.config/fastfetch/framework-dots-light.png; and set png ~/.config/fastfetch/framework-dots-light.png
    set -l conf ~/.config/fastfetch/config.jsonc
    if test (count $argv) -gt 0; or not isatty stdout
        command fastfetch $argv
    else if not grep -qs 'framework-dots.txt' $conf
        # The compact and minimal designs are small enough as they are
        if test "$COLUMNS" -lt 52
            command fastfetch --logo none
        else
            printf '\e[?7l'
            command fastfetch
            printf '\e[?7h'
        end
    else if test "$COLUMNS" -lt 62
        command fastfetch --logo none
    else if contains -- "$TERM" xterm-kitty xterm-ghostty; and not set -q SSH_TTY; and not set -q TMUX; and test -e $png
        # The picture shrinks in narrow windows, and lines that are still too long are cut off instead of wrapping
        set -l size 34 14
        test "$COLUMNS" -lt 96; and set size 24 10
        printf '\e[?7l'
        command fastfetch --logo-type kitty-direct --logo $png --logo-width $size[1] --logo-height $size[2]
        printf '\e[?7h'
    else if test "$COLUMNS" -lt 92
        command fastfetch --logo none
    else
        command fastfetch
    end
end
