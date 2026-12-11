function fix-x11-console --description 'Point DISPLAY/XAUTHORITY at the local X server (auto-detected; optional display arg)'
    set -l uid (id -u)

    # Display: explicit arg, else the first live socket in /tmp/.X11-unix
    set -l display
    if test (count $argv) -gt 0
        set display $argv[1]
    else
        for sock in /tmp/.X11-unix/X*
            test -S $sock; or continue
            set -l d ":"(string replace -r '.*/X' '' $sock)
            if command -q xdpyinfo
                env DISPLAY=$d xdpyinfo >/dev/null 2>&1; or continue
            end
            set display $d
            break
        end
        test -n "$display"; or set display :0
    end

    # Auth file: prefer the -auth argument of the running Xorg/Xwayland
    set -l auth
    for args in (ps -u $uid -o args= 2>/dev/null | string match -r '.*(?:Xorg|Xwayland).*')
        set -l m (string match -r -- '-auth (\S+)' $args)
        if test (count $m) -ge 2; and test -r $m[2]
            set auth $m[2]
            break
        end
    end
    if test -z "$auth"
        for f in /run/user/$uid/gdm/Xauthority /run/user/$uid/.mutter-Xwaylandauth.* ~/.Xauthority
            if test -r $f
                set auth $f
                break
            end
        end
    end

    set -gx DISPLAY $display
    if test -n "$auth"
        set -gx XAUTHORITY $auth
    else
        set -e XAUTHORITY
    end
    if set -q TMUX
        tmux set-environment DISPLAY $DISPLAY
        if set -q XAUTHORITY
            tmux set-environment XAUTHORITY $XAUTHORITY
        end
    end
    echo "DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY"
end
