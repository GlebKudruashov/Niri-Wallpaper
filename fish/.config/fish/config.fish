set -g fish_greeting ""


function __on_theme_change --on-signal USR1
    clear
    fastfetch
    commandline -f repaint
end

alias eye="env ASCIIEYE_CONFIG=/home/glebkudr/.config/asciieye/theme.ini /home/glebkudr/.cargo/bin/asciieye"
