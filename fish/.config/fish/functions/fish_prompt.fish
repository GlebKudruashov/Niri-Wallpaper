function fish_prompt
    set -l theme_name "MECHA GREY"
    if test -f ~/.config/quickshell/current_theme.json
        set theme_name (python3 -c "import json; print(json.load(open('/home/glebkudr/.config/quickshell/current_theme.json'))['name'].upper())" 2>/dev/null)
    end
    set_color $fish_color_host
    echo -n "┌─["
    set_color --bold $fish_color_user
    echo -n "◈ $theme_name"
    set_color $fish_color_host
    echo -n "]─["
    set_color --bold $fish_color_cwd
    echo -n (prompt_pwd)
    set_color $fish_color_host
    echo -n "]"
    set -l git_branch (git branch --show-current 2>/dev/null)
    if test -n "$git_branch"
        echo -n "─("
        set_color --bold $fish_color_command
        echo -n " $git_branch"
        set_color $fish_color_host
        echo -n ")"
    end
    echo ""
    echo -n "└─❯ "
    set_color normal
end
