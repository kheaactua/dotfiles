#!/bin/bash

# Hostname-aware i3lock-color with different themes for each machine
# Makes it easy to identify which computer is locked

HOSTNAME=$(hostname)

# Which theme a host gets, first match wins:
#   1. ~/.config/lock-colours, lines of "<hostname glob> <theme>".  Not tracked
#      here, so hosts that shouldn't be named in a public repo go in it (a
#      dotfiles-secret-* repo can stow it).
#   2. The hosts listed below.
#   3. A theme picked by hashing the hostname, so it is stable per host.
THEME=""
COLOURS_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/lock-colours"
if [[ -r "$COLOURS_FILE" ]]; then
    while read -r pattern name _ || [[ -n "$pattern" ]]; do
        [[ -z "$pattern" || "$pattern" == \#* ]] && continue
        # shellcheck disable=SC2053
        if [[ "$HOSTNAME" == $pattern ]]; then
            THEME="$name"
            break
        fi
    done < "$COLOURS_FILE"
fi

if [[ -z "$THEME" ]]; then
    case "$HOSTNAME" in
        khea) THEME="purple" ;;
        *)
            # purple is left out so that it always means khea
            palette=(blue green orange teal red)
            read -r sum _ < <(printf '%s' "$HOSTNAME" | cksum)
            THEME="${palette[sum % ${#palette[@]}]}"
            ;;
    esac
fi

# i3lock-color uses RRGGBBAA format (with alpha channel)
TEXT_COLOR="ffffffff"         # White text
VERIF_COLOR="10b981ff"        # Green when verifying
WRONG_COLOR="ef4444ff"        # Red when wrong
case "$THEME" in
    blue)
        BG_COLOR="1e3a8aff"; RING_COLOR="3b82f6ff"; INSIDE_COLOR="1e40afff" ;;
    green)
        BG_COLOR="166534ff"; RING_COLOR="22c55eff"; INSIDE_COLOR="15803dff"
        VERIF_COLOR="3b82f6ff" ;;
    purple)
        BG_COLOR="581c87ff"; RING_COLOR="a855f7ff"; INSIDE_COLOR="7c3aedff" ;;
    orange)
        BG_COLOR="9a3412ff"; RING_COLOR="f97316ff"; INSIDE_COLOR="c2410cff" ;;
    teal)
        BG_COLOR="115e59ff"; RING_COLOR="14b8a6ff"; INSIDE_COLOR="0f766eff" ;;
    *)
        # red, and any misspelt theme name
        BG_COLOR="991b1bff"; RING_COLOR="ef4444ff"; INSIDE_COLOR="dc2626ff"
        WRONG_COLOR="fbbf24ff" ;;
esac

# Plain i3lock rejects the i3lock-color options below and would exit without
# locking, so fall back to a simple lock.  i3lock-color's version ends in ".c.N".
if ! i3lock --version 2>&1 | grep -qE '[0-9]\.c\.[0-9]'; then
    # Lock in the host colour (RRGGBB, no alpha), then blank the displays
    i3lock --ignore-empty-password --nofork --color="${BG_COLOR:0:6}" &
    sleep 3 && xset dpms force suspend
    wait
    command -v numlockx >/dev/null && numlockx on
    exit 0
fi

# Pause notifications while locked so they don't show through the lock screen
command -v dunstctl >/dev/null && dunstctl set-paused true

# Lock with hostname-specific theme
# i3lock-color has tons of customization options!
i3lock --nofork \
    --show-failed-attempts \
    --color="$BG_COLOR" \
    --insidever-color="$VERIF_COLOR" \
    --insidewrong-color="$WRONG_COLOR" \
    --inside-color="$INSIDE_COLOR" \
    --ringver-color="$VERIF_COLOR" \
    --ringwrong-color="$WRONG_COLOR" \
    --ring-color="$RING_COLOR" \
    --line-uses-ring \
    --keyhl-color="fbbf24ff" \
    --bshl-color="$WRONG_COLOR" \
    --separator-color="$RING_COLOR" \
    --verif-color="$TEXT_COLOR" \
    --wrong-color="$TEXT_COLOR" \
    --time-color="$TEXT_COLOR" \
    --date-color="$TEXT_COLOR" \
    --layout-color="$TEXT_COLOR" \
    --radius=120 \
    --ring-width=15 \
    --modif-size=10 \
    --modif-pos="x+w/2:y+h/2" \
    --time-str="%H:%M:%S" \
    --date-str="%A, %B %d" \
    --verif-text="Verifying..." \
    --wrong-text="Wrong!" \
    --noinput-text="No Input" \
    --lock-text="Locking..." \
    --lockfailed-text="Lock Failed" \
    --time-font="sans-serif" \
    --date-font="sans-serif" \
    --verif-font="sans-serif" \
    --wrong-font="sans-serif" \
    --clock \
    --indicator \
    --force-clock \
    --time-size=48 \
    --date-size=24 \
    --time-pos="x+w/2:y+h/2-200" \
    --date-pos="x+w/2:y+h/2-150" \
    --ind-pos="x+w/2:y+h/2"

# Re-enable numlock after unlocking (because i3lock turns it off)
command -v numlockx >/dev/null && numlockx on

# Resume notifications after unlock
command -v dunstctl >/dev/null && dunstctl set-paused false
