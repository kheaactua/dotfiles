function fix-x11 --description 'Sync DISPLAY/XAUTHORITY/SSH_AUTH_SOCK from the tmux session env'
    if not set -q TMUX
        echo "fix-x11: not inside tmux" >&2
        return 1
    end
    for v in DISPLAY XAUTHORITY SSH_AUTH_SOCK
        set -l line (tmux show-environment $v 2>/dev/null)
        if string match -q -- "$v=*" $line
            set -gx $v (string replace -- "$v=" "" $line)
        else if test "$line" = "-$v"
            set -e $v
        end
    end
    echo "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY"
    if test -z "$DISPLAY"
        echo "fix-x11: DISPLAY unset; did you ssh with -X/-Y? (or run fix-x11-console)" >&2
        return 1
    end
end
