#!/bin/bash
# Enable workspace numbers in polybar themes
# Usage: polybar-workspace-numbers [enable|disable|icons-only]

POLYBAR_DIR="$HOME/.config/polybar"
ACTION="${1:-enable}"

enable_numbers() {
    echo "Enabling workspace numbers in all themes..."
    
    for theme in blocks colorblocks cuts docky forest grayblocks hack material shades shapes; do
        modules_file="$POLYBAR_DIR/$theme/modules.ini"
        
        if [[ -f "$modules_file" ]]; then
            # Backup
            cp "$modules_file" "$modules_file.bak-workspace"
            
            # Update xworkspaces module labels to show numbers
            sed -i '/^\[module\/workspaces\]/,/^\[module\// {
                s/^label-active = .*/label-active = %name%/
                s/^label-occupied = .*/label-occupied = %name%/
                s/^label-urgent = .*/label-urgent = %name%/
                s/^label-empty = .*/label-empty = %name%/
            }' "$modules_file"
            
            # Also update i3 module if it exists
            sed -i '/^;;\[module\/i3\]/,/^;;label-separator/ {
                s/^;;label-focused = .*/;;label-focused = %name%/
                s/^;;label-unfocused = .*/;;label-unfocused = %name%/
                s/^;;label-visible = .*/;;label-visible = %name%/
                s/^;;label-urgent = .*/;;label-urgent = %name%/
            }' "$modules_file"
            
            echo "  ✓ Updated $theme"
        fi
    done
    
    echo ""
    echo "Reloading polybar..."
    python3 ~/.config/autorandr/postswitch.py
    echo "✓ Done! Workspaces now show numbers"
}

enable_icons() {
    echo "Enabling workspace icons (numbers hidden)..."
    
    for theme in blocks colorblocks cuts docky forest grayblocks hack materialdes shapes; do
        modules_file="$POLYBAR_DIR/$theme/modules.ini"
        
        if [[ -f "$modules_file" ]]; then
            # Update xworkspaces module labels to show icons only
            sed -i '/^\[module\/workspaces\]/,/^\[module\// {
                s/^label-active = .*/label-active = /
                s/^label-occupied = .*/label-occupied = /
                s/^label-urgent = .*/label-urgent = /
                s/^label-empty = .*/label-empty = /
            }' "$modules_file"
            
            echo "  ✓ Updated $theme"
        fi
    done
    
    echo ""
    echo "Reloading polybar..."
    python3 ~/.config/autorandr/postswitch.py
    echo "✓ Done! Workspaces now show icons only"
}

enable_both() {
    echo "Enabling workspace numbers + icons..."
    
    for theme in blocks colorblocks cuts docky forest grayblocks hack material shades shapes; do
        modules_file="$POLYBAR_DIR/$theme/modules.ini"
        
        if [[ -f "$modules_file" ]]; then
            # Update xworkspaces module labels to show icon + number
            sed -i '/^\[module\/workspaces\]/,/^\[module\// {
                s/^label-active = .*/label-active =  %name%/
                s/^label-occupied = .*/label-occupied =  %name%/
                s/^label-urgent = .*/label-urgent =  %name%/
                s/^label-empty = .*/label-empty =  %name%/
            }' "$modules_file"
            
            echo "  ✓ Updated $theme"
        fi
    done
    
    echo ""
    echo "Reloading polybar..."
    python3 ~/.config/autorandr/postswitch.py
    echo "✓ Done! Workspaces now show icons + numbers"
}

disable_workspaces() {
    echo "Restoring from backup..."
    
    for theme in blocks colorblocks cuts docky forest grayblocks hack material shades shapes; do
        modules_file="$POLYBAR_DIR/$theme/modules.ini"
        backup="$modules_file.bak-workspace"
        
        if [[ -f "$backup" ]]; then
            cp "$backup" "$modules_file"
            echo "  ✓ Restored $theme"
        fi
    done
    
    echo ""
    echo "Reloading polybar..."
    python3 ~/.config/autorandr/postswitch.py
    echo "✓ Done! Restored original workspace labels"
}

case "$ACTION" in
    enable|numbers)
        enable_numbers
        ;;
    icons|icons-only)
        enable_icons
        ;;
    both|icons-and-numbers)
        enable_both
        ;;
    disable|restore)
        disable_workspaces
        ;;
    *)
        echo "Usage: $(basename $0) [enable|icons-only|both|restore]"
        echo ""
        echo "Options:"
        echo "  enable (or numbers)        - Show workspace numbers only"
        echo "  icons-only                 - Show workspace icons only (current)"
        echo "  both (or icons-and-numbers) - Show both icons and numbers"
        echo "  restore                    - Restore from backup"
        echo ""
        echo "Examples:"
        echo "  Workspace 1:  1    (numbers only)"
        echo "  Workspace 1:      (icons only)"
        echo "  Workspace 1:   1  (both)"
        exit 1
        ;;
esac
