#!/usr/bin/env bash
# Build script for my keyboards
# Usage: ./build-my-keyboard <keyboard-name>
# Example: ./build-my-keyboard totem

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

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

# Keyboards that need CONVERT_TO flag (promicro form factor with RP2040)
declare -A CONVERTERS=(
    ["sofle"]="promicro_rp2040"
)

show_usage() {
    echo "Usage: $0 <keyboard-name>"
    echo ""
    echo "Available keyboards:"
    for name in "${!KEYBOARDS[@]}"; do
        printf "  %-10s -> %s\n" "$name" "${KEYBOARDS[$name]}"
    done
    echo ""
    echo "Example: $0 totem"
}

if [ -z "$1" ]; then
    show_usage
    exit 1
fi

KEYBOARD_NAME="$1"
KEYBOARD_PATH="${KEYBOARDS[$KEYBOARD_NAME]}"

if [ -z "$KEYBOARD_PATH" ]; then
    echo "Error: Unknown keyboard '$KEYBOARD_NAME'"
    echo ""
    show_usage
    exit 1
fi

cd "$SCRIPT_DIR"

CONVERTER="${CONVERTERS[$KEYBOARD_NAME]}"
if [ -n "$CONVERTER" ]; then
    echo "Building $KEYBOARD_NAME ($KEYBOARD_PATH:vial) with CONVERT_TO=$CONVERTER..."
    make "${KEYBOARD_PATH}:vial" CONVERT_TO="$CONVERTER"
else
    echo "Building $KEYBOARD_NAME ($KEYBOARD_PATH:vial)..."
    make "${KEYBOARD_PATH}:vial"
fi
