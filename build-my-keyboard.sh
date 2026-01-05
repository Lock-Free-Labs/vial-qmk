#!/usr/bin/env bash
# Build script for my keyboards
# Usage: ./build-my-keyboard.sh <keyboard-name>
# Example: ./build-my-keyboard.sh totem

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Add QMK toolchains to PATH
export PATH="/opt/homebrew/opt/arm-none-eabi-gcc@8/bin:/opt/homebrew/opt/arm-none-eabi-binutils/bin:/opt/homebrew/opt/avr-gcc@8/bin:$PATH"

get_keyboard_path() {
    case "$1" in
        totem)   echo "geigeigeist/totem" ;;
        crkbd)   echo "crkbd/rev1" ;;
        sofle)   echo "sofle/rev1" ;;
        lotus58) echo "tweetydabird/lotus58" ;;
        lily58)  echo "lily58/r2g" ;;
        *)       echo "" ;;
    esac
}

get_converter() {
    case "$1" in
        sofle) echo "promicro_rp2040" ;;
        *)     echo "" ;;
    esac
}

get_keymap() {
    case "$1" in
        sofle) echo "bertotrackpad" ;;
        *)     echo "vial" ;;
    esac
}

show_usage() {
    echo "Usage: $0 <keyboard-name>"
    echo ""
    echo "Available keyboards:"
    echo "  totem      -> geigeigeist/totem"
    echo "  crkbd      -> crkbd/rev1"
    echo "  sofle      -> sofle/rev1:bertotrackpad (CONVERT_TO=promicro_rp2040)"
    echo "  lotus58    -> tweetydabird/lotus58"
    echo "  lily58     -> lily58/r2g"
    echo ""
    echo "Example: $0 totem"
}

if [ -z "$1" ]; then
    show_usage
    exit 1
fi

KEYBOARD_NAME="$1"
KEYBOARD_PATH=$(get_keyboard_path "$KEYBOARD_NAME")

if [ -z "$KEYBOARD_PATH" ]; then
    echo "Error: Unknown keyboard '$KEYBOARD_NAME'"
    echo ""
    show_usage
    exit 1
fi

cd "$SCRIPT_DIR"

CONVERTER=$(get_converter "$KEYBOARD_NAME")
KEYMAP=$(get_keymap "$KEYBOARD_NAME")

if [ -n "$CONVERTER" ]; then
    echo "Building $KEYBOARD_NAME ($KEYBOARD_PATH:$KEYMAP) with CONVERT_TO=$CONVERTER..."
    make "${KEYBOARD_PATH}:${KEYMAP}" CONVERT_TO="$CONVERTER"
else
    echo "Building $KEYBOARD_NAME ($KEYBOARD_PATH:$KEYMAP)..."
    make "${KEYBOARD_PATH}:${KEYMAP}"
fi
