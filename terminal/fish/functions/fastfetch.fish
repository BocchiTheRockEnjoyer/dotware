function fastfetch --description 'fastfetch, with the dot-matrix picture when the terminal is kitty or Ghostty'
    set -l png ~/.config/fastfetch/framework-dots.png
    grep -qs '^ColorScheme=FrameworkGraphiteLight' ~/.config/kdeglobals; and test -e ~/.config/fastfetch/framework-dots-light.png; and set png ~/.config/fastfetch/framework-dots-light.png
    set -l conf ~/.config/fastfetch/config.jsonc
    if test (count $argv) -gt 0; or not isatty stdout
        command fastfetch $argv
    else if not grep -qs 'framework-dots.txt' $conf
        # Your system's own logo is big; the minimal design is small enough as it is
        set -l room 52
        grep -qs '"type": "builtin"' $conf; and set room 92
        if test "$COLUMNS" -lt $room; and test $room -eq 92 -a "$COLUMNS" -ge 62
            # fastfetch's own small logo, for the systems that have one
            printf '\e[?7l'
            command fastfetch --logo-type small
            printf '\e[?7h'
        else if test "$COLUMNS" -lt $room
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
