set -g fish_greeting ""

function fish_prompt
    set_color 708090
    echo -n "┌─["
    set_color d8dee9
    echo -n (whoami)"@"(hostname)
    set_color 708090
    echo -n "]─["
    set_color a9b7c6
    echo -n (prompt_pwd)
    set_color 708090
    echo "]"
    echo -n "└─❯ "
    set_color normal
end

function __on_theme_change --on-signal USR1
    clear
    fastfetch
    commandline -f repaint
end
