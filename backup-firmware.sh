#!/usr/bin/env bash
# Backup firmware by building from current source
# Usage: ./backup-firmware.sh [keyboard-name]
# Example: ./backup-firmware.sh totem
#          ./backup-firmware.sh all

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$SCRIPT_DIR/firmware-backups"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)

# Add QMK toolchains to PATH
export PATH="/opt/homebrew/opt/arm-none-eabi-gcc@8/bin:/opt/homebrew/opt/arm-none-eabi-binutils/bin:/opt/homebrew/opt/avr-gcc@8/bin:$PATH"

# My keyboards
declare -A KEYBOARDS=(
    ["totem"]="geigeigeist/totem"
    ["crkbd"]="crkbd/rev1"
    ["sofle"]="sofle/rev1"
    ["lotus58"]="tweetydabird/lotus58"
    ["lily58"]="lily58/r2g"
)

show_usage() {
    echo "Usage: $0 <keyboard-name|all>"
    echo ""
    echo "Builds firmware from current source and saves to firmware-backups/"
    echo ""
    echo "Available keyboards:"
    for name in "${!KEYBOARDS[@]}"; do
        printf "  %-10s -> %s\n" "$name" "${KEYBOARDS[$name]}"
    done
    echo "  all        -> backup all keyboards"
    echo ""
    echo "Example: $0 totem"
    echo "         $0 all"
}

backup_keyboard() {
    local name="$1"
    local path="$2"

    echo "============================================"
    echo "Building $name ($path:vial)..."
    echo "============================================"

    cd "$SCRIPT_DIR"
    if make "${path}:vial"; then
        # Find the output file (could be .uf2 or .hex depending on MCU)
        local safe_path="${path//\//_}"
        local uf2_file="${safe_path}_vial.uf2"
        local hex_file="${safe_path}_vial.hex"

        mkdir -p "$BACKUP_DIR"

        if [ -f "$uf2_file" ]; then
            local backup_name="${name}-${TIMESTAMP}.uf2"
            cp "$uf2_file" "$BACKUP_DIR/$backup_name"
            echo "✓ Backed up to: $BACKUP_DIR/$backup_name"
        elif [ -f "$hex_file" ]; then
            local backup_name="${name}-${TIMESTAMP}.hex"
            cp "$hex_file" "$BACKUP_DIR/$backup_name"
            echo "✓ Backed up to: $BACKUP_DIR/$backup_name"
        else
            echo "⚠ Warning: Could not find output file for $name"
            return 1
        fi
    else
        echo "✗ Failed to build $name"
        return 1
    fi
}

if [ -z "$1" ]; then
    show_usage
    exit 1
fi

if [ "$1" = "all" ]; then
    echo "Backing up all keyboards..."
    echo ""
    failed=0
    for name in "${!KEYBOARDS[@]}"; do
        if ! backup_keyboard "$name" "${KEYBOARDS[$name]}"; then
            ((failed++))
        fi
        echo ""
    done

    echo "============================================"
    echo "Backup complete!"
    echo "Location: $BACKUP_DIR"
    if [ $failed -gt 0 ]; then
        echo "Warning: $failed keyboard(s) failed to build"
        exit 1
    fi
else
    KEYBOARD_NAME="$1"
    KEYBOARD_PATH="${KEYBOARDS[$KEYBOARD_NAME]}"

    if [ -z "$KEYBOARD_PATH" ]; then
        echo "Error: Unknown keyboard '$KEYBOARD_NAME'"
        echo ""
        show_usage
        exit 1
    fi

    backup_keyboard "$KEYBOARD_NAME" "$KEYBOARD_PATH"
    echo ""
    echo "Backup complete!"
    echo "Location: $BACKUP_DIR"
fi
