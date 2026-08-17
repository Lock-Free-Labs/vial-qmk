#!/usr/bin/env bash
# Build script for my keyboards
# Usage: ./build-my-keyboard.sh <keyboard-name> [left|right]
# Example: ./build-my-keyboard.sh totem left
#
# A keyboard that defines EE_HANDS keeps its handedness in the emulated EEPROM.
# Each half of such a keyboard needs its own build, so the script asks for a
# side and refuses to guess. A keyboard without EE_HANDS takes one file, so the
# script refuses a side for it.
#
# `./test-build-my-keyboard.sh` tests this script.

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
        sofle) echo "rp2040_ce" ;;
        *)     echo "" ;;
    esac
}

get_keymap() {
    case "$1" in
        sofle) echo "bertotrackpad" ;;
        *)     echo "vial" ;;
    esac
}

# Answers whether the keyboard defines EE_HANDS.
#
# QMK reads config.h from every directory between `keyboards/` and the keyboard
# itself, and it reads post_config.h beside each config.h. QMK then reads one
# keymap config.h, and one only. It finds that keymap directory by a search from
# the keyboard directory up to `keyboards/`, and it takes the first directory
# that holds `keymaps/<keymap>/keymap.c` or `keymaps/<keymap>/keymap.json`. QMK
# merges no keymap config.h from a second level. This function reads the same
# set.
#
# The search matters, because a keyboard usually keeps the keymap above the
# directory that the build names. `crkbd/rev1:vial` takes the keymap from
# `keyboards/crkbd/keymaps/vial`, because `keyboards/crkbd/rev1` holds no
# keymaps directory.
#
# The function stops the whole script when the keyboard directory is absent. A
# silent "no" there would build a firmware with no handedness, and a firmware
# with no handedness mirrors one half of the keyboard.
uses_ee_hands() {
    local keyboard_path="$1"
    local keymap="$2"
    local keyboard_dir="$SCRIPT_DIR/keyboards/$keyboard_path"

    if [ ! -d "$keyboard_dir" ]; then
        echo "Error: keyboards/$keyboard_path does not exist." >&2
        echo "The script cannot tell whether this keyboard needs a side." >&2
        exit 1
    fi

    local parts
    local walked="$SCRIPT_DIR/keyboards"
    local config_files=()
    local part

    IFS='/' read -r -a parts <<< "$keyboard_path"
    for part in "${parts[@]}"; do
        walked="$walked/$part"
        config_files+=("$walked/config.h" "$walked/post_config.h")
    done
    # QMK looks for the keymap beside the keyboard, then in each directory above
    # it, and it takes the first one that holds a keymap.c or a keymap.json. Thus
    # a keymap deeper in the tree hides every keymap above it, and this walk
    # reads the one config.h that QMK reads. `crkbd/rev1:vial` needs this walk,
    # because that keymap lives at `keyboards/crkbd/keymaps/vial`.
    local level="$keyboard_dir"
    while [ "$level" != "$SCRIPT_DIR/keyboards" ] && [ "$level" != "/" ]; do
        if [ -f "$level/keymaps/$keymap/keymap.c" ] ||
           [ -f "$level/keymaps/$keymap/keymap.json" ]; then
            config_files+=("$level/keymaps/$keymap/config.h")
            break
        fi
        level="$(dirname "$level")"
    done

    local file
    for file in "${config_files[@]}"; do
        [ -f "$file" ] || continue
        if grep -Eq '^[[:space:]]*#[[:space:]]*define[[:space:]]+EE_HANDS([[:space:]]|$)' "$file"; then
            return 0
        fi
    done

    return 1
}

show_usage() {
    echo "Usage: $0 <keyboard-name> [left|right]"
    echo ""
    echo "Available keyboards:"
    echo "  totem      -> geigeigeist/totem"
    echo "  crkbd      -> crkbd/rev1"
    echo "  sofle      -> sofle/rev1:bertotrackpad (CONVERT_TO=rp2040_ce)"
    echo "  lotus58    -> tweetydabird/lotus58"
    echo "  lily58     -> lily58/r2g"
    echo ""
    echo "A keyboard that defines EE_HANDS needs a side. Build it twice, once"
    echo "for each half. Every other keyboard takes one file and no side."
    echo ""
    echo "A build with a side also flashes. It waits for the bootloader drive,"
    echo "then it copies the firmware to that drive."
    echo ""
    echo "Example: $0 totem left"
}

if [ -z "${1:-}" ]; then
    show_usage
    exit 1
fi

KEYBOARD_NAME="$1"
SIDE="${2:-}"
KEYBOARD_PATH=$(get_keyboard_path "$KEYBOARD_NAME")

if [ -z "$KEYBOARD_PATH" ]; then
    echo "Error: Unknown keyboard '$KEYBOARD_NAME'"
    echo ""
    show_usage
    exit 1
fi

if [ -n "$SIDE" ] && [ "$SIDE" != "left" ] && [ "$SIDE" != "right" ]; then
    echo "Error: Unknown side '$SIDE'. The side is left or right."
    echo ""
    show_usage
    exit 1
fi

cd "$SCRIPT_DIR"

CONVERTER=$(get_converter "$KEYBOARD_NAME")
KEYMAP=$(get_keymap "$KEYBOARD_NAME")

if uses_ee_hands "$KEYBOARD_PATH" "$KEYMAP"; then
    if [ -z "$SIDE" ]; then
        echo "Error: $KEYBOARD_NAME defines EE_HANDS, so each half needs its own build."
        echo "Name the side, and run the script once for each half:"
        echo ""
        echo "    $0 $KEYBOARD_NAME left"
        echo "    $0 $KEYBOARD_NAME right"
        exit 1
    fi
elif [ -n "$SIDE" ]; then
    echo "Error: $KEYBOARD_NAME takes one file for both halves, so it accepts no side."
    echo "It defines no EE_HANDS. Run:"
    echo ""
    echo "    $0 $KEYBOARD_NAME"
    exit 1
fi

TARGET="${KEYBOARD_PATH}:${KEYMAP}"
FIRMWARE="${KEYBOARD_PATH//\//_}_${KEYMAP}"

if [ -n "$CONVERTER" ]; then
    FIRMWARE="${FIRMWARE}_${CONVERTER}"
fi

if [ -n "$SIDE" ]; then
    TARGET="${TARGET}:uf2-split-${SIDE}"
    echo "Building $KEYBOARD_NAME ($KEYBOARD_PATH:$KEYMAP) for the $SIDE half..."
    echo "Put the $SIDE half into the bootloader. The build waits for the drive."
else
    echo "Building $KEYBOARD_NAME ($KEYBOARD_PATH:$KEYMAP)..."
fi

if [ -n "$CONVERTER" ]; then
    make "$TARGET" CONVERT_TO="$CONVERTER"
else
    make "$TARGET"
fi

# Both sides write the same file name, so the second build would overwrite the
# first. Rename each one, and keep both.
if [ -n "$SIDE" ] && [ -f "$FIRMWARE.uf2" ]; then
    mv "$FIRMWARE.uf2" "${FIRMWARE}_${SIDE}.uf2"
    echo "Kept the firmware as ${FIRMWARE}_${SIDE}.uf2"
fi
