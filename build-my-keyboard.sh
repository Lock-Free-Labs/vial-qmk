#!/usr/bin/env bash
# Build script for my keyboards
# Usage: ./build-my-keyboard.sh <keyboard-name> [left|right]
# Example: ./build-my-keyboard.sh totem left
#
# A keyboard that defines EE_HANDS keeps its handedness in the EEPROM. Each half
# of such a keyboard needs its own run of this script, so the script asks for a
# side and refuses to guess. A keyboard without EE_HANDS takes one file, so the
# script refuses a side for it.
#
# The side reaches the EEPROM by one of two roads, and the bootloader of the
# board sets the road. A ChibiOS board compiles the side into the firmware, so
# the two halves hold different bytes. An AVR board sends the side through the
# programmer, so the two halves take one firmware file.
#
# `./test-build-my-keyboard.sh` tests this script.

# -u stops the script on an unset variable. The script defaults every optional
# argument with `${1:-}`, and it sets every other variable before it reads it.
#
# Do not add `pipefail`. `split_flash_target` runs `qmk info | sed`, and it
# expects a failing QMK CLI to give an empty answer. The function then names
# that keyboard in its own error. `pipefail` would stop the script first, and
# the reader would lose the name.
set -eu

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
        crkbd) echo "rp2040_ce" ;;
        *)     echo "" ;;
    esac
}

# Answers the bootloader that a converter puts on a keyboard.
#
# A converter replaces the board of a keyboard, so it replaces the bootloader
# too. `qmk info` reads the keyboard alone, and the keyboard names the board
# that it shipped with. Thus the CLI answers for hardware that a converted
# build never runs, and `split_flash_target` cannot ask it.
#
# QMK keeps the true answer in the converter. Each converter directory carries
# the name <original>_to_<target>, and its converter.mk sets BOOTLOADER. This
# function reads that line, so it repeats no table of its own.
#
# QMK names one directory for each board that a converter replaces, such as
# promicro_to_rp2040_ce and elite_c_to_rp2040_ce. Every one of them names the
# same bootloader today. The function refuses two answers, because a pick
# between two bootloaders is a guess.
#
# A deprecated converter name carries no converter.mk. It carries a
# pre_converter.mk that names the converter that took its place, so the
# function follows that name once. QMK chains no deeper than one name today.
#
# A hop leaves this function on the replacement name. The error below keeps the
# name of the caller too, because the caller knows that name alone.
converter_bootloader() {
    local converter="$1"
    local asked_converter="$1"
    local file answers answer replacement

    for _ in 1 2; do
        answers="$(
            for file in "$SCRIPT_DIR"/platforms/*/converters/*_to_"$converter"/converter.mk; do
                [ -f "$file" ] || continue
                sed -n 's/^[[:space:]]*BOOTLOADER[[:space:]]*:\{0,1\}=[[:space:]]*//p' "$file"
            done | sed 's/[[:space:]]*$//' | sed '/^$/d' | sort -u
        )"

        if [ -n "$answers" ]; then
            if [ "$(printf '%s\n' "$answers" | wc -l)" -gt 1 ]; then
                echo "Error: the converters for $converter name more than one bootloader:" >&2
                while IFS= read -r answer; do
                    printf '    %s\n' "$answer" >&2
                done <<< "$answers"
                echo "This script cannot pick between them. Flash this keyboard by hand." >&2
                return 1
            fi
            printf '%s' "$answers"
            return 0
        fi

        replacement="$(
            for file in "$SCRIPT_DIR"/platforms/*/converters/*_to_"$converter"/pre_converter.mk; do
                [ -f "$file" ] || continue
                sed -n 's/^[[:space:]]*ACTIVE_CONVERTER[[:space:]]*:\{0,1\}=[[:space:]]*//p' "$file"
            done | sed 's/[[:space:]]*$//' | sed '/^$/d' | sort -u
        )"

        [ -n "$replacement" ] || break
        [ "$(printf '%s\n' "$replacement" | wc -l)" -eq 1 ] || break
        converter="$replacement"
    done

    echo "Error: no converter of QMK names a bootloader for $asked_converter." >&2
    if [ "$converter" != "$asked_converter" ]; then
        echo "QMK deprecates $asked_converter, and $converter took its place." >&2
    fi
    echo "Look for platforms/*/converters/*_to_$converter/converter.mk." >&2
    return 1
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

# Answers the make target that flashes one half and writes its handedness.
#
# The target differs per bootloader. A ChibiOS board takes `uf2-split-<side>`
# or `dfu-util-split-<side>`, and platforms/chibios/flash.mk:50-56 adds
# -DINIT_EE_HANDS_<SIDE> for both. An AVR board takes `avrdude-split-<side>` or
# `dfu-split-<side>`, and platforms/avr/flash.mk:70-74 and 126-130 send
# eeprom-lefthand.eep or eeprom-righthand.eep to the EEPROM of the board through
# the programmer. One hardcoded family serves one platform and breaks the other.
#
# The bootloader reaches this function by one of two roads, and the converter
# picks the road.
#
# A keyboard with no converter keeps its own board. The QMK CLI answers for it,
# because QMK resolves `development_board` into a processor and a bootloader.
# This script must not repeat that table.
#
# A converted keyboard runs on the board of the converter, and the CLI never
# sees that board. `converter_bootloader` reads the converter instead.
#
# The function refuses every bootloader that it cannot map, and it names the
# bootloader when it refuses. A guess here flashes the wrong thing.
split_flash_target() {
    local keyboard_path="$1"
    local side="$2"
    local converter="$3"

    local bootloader
    if [ -n "$converter" ]; then
        if ! bootloader="$(converter_bootloader "$converter")"; then
            return 1
        fi
    else
        bootloader="$(qmk info -kb "$keyboard_path" -f text 2>/dev/null |
            sed -n 's/^bootloader: //p')"

        if [ -z "$bootloader" ]; then
            echo "Error: the QMK CLI named no bootloader for $keyboard_path." >&2
            echo "Run 'qmk info -kb $keyboard_path -f text' and read the error." >&2
            return 1
        fi
    fi

    # Each row holds the bootloaders that reach one flashing tool.
    #
    # platforms/chibios/flash.mk:62 makes `uf2-split-<side>` run the `flash`
    # rule, and that rule sends tinyuf2, uf2boot, and rp2040 to
    # EXEC_UF2_UTIL_DEPLOY at lines 102-107.
    #
    # platforms/chibios/flash.mk:58 makes `dfu-util-split-<side>` run the
    # `dfu-util` target, and that target runs plain dfu-util at lines 41-43.
    # The `flash` rule sends the STM32, AT32, and GD32V families to the same
    # tool at lines 112-119, so the three bootloaders below agree with it.
    #
    # wb32-dfu takes no row. The `flash` rule sends the WB32 family to
    # EXEC_WB32_DFU_UPDATER at lines 114-115, and that macro runs
    # wb32-dfu-updater_cli. `dfu-util-split-<side>` reaches the `dfu-util`
    # target instead, so it would flash a WB32 board with the wrong tool.
    case "$bootloader" in
        rp2040|tinyuf2|uf2boot)     echo "uf2-split-$side" ;;
        caterina)                   echo "avrdude-split-$side" ;;
        atmel-dfu|lufa-dfu|qmk-dfu) echo "dfu-split-$side" ;;
        stm32-dfu|apm32-dfu|gd32v-dfu)
                                    echo "dfu-util-split-$side" ;;
        *)
            echo "Error: $keyboard_path uses the $bootloader bootloader." >&2
            echo "This script knows no split-handed flash target for $bootloader." >&2
            return 1
            ;;
    esac
}

# Shows the usage on stderr.
#
# The script has no help flag, so it prints the usage on three paths only: no
# argument, an unknown keyboard, and an unknown side. Each of the three then
# stops the script with a non-zero exit, and no successful build prints the
# usage. Thus the usage is part of a refusal, and it takes the stream that the
# Error: lines take. Stdout then holds the build progress alone.
show_usage() {
    {
        echo "Usage: $0 <keyboard-name> [left|right]"
        echo ""
        echo "Available keyboards:"
        echo "  totem      -> geigeigeist/totem"
        echo "  crkbd      -> crkbd/rev1 (CONVERT_TO=rp2040_ce)"
        echo "  sofle      -> sofle/rev1:bertotrackpad (CONVERT_TO=rp2040_ce)"
        echo "  lotus58    -> tweetydabird/lotus58"
        echo "  lily58     -> lily58/r2g"
        echo ""
        echo "A keyboard that defines EE_HANDS needs a side. Build it twice, once"
        echo "for each half. Every other keyboard takes one file and no side."
        echo ""
        echo "A build with a side also flashes that half. The bootloader of the"
        echo "board sets the tool, and the tool sets what the build waits for. A UF2"
        echo "board gives a drive. An AVR board gives a serial port or a DFU device."
        echo ""
        echo "Example: $0 totem left"
    } >&2
}

if [ -z "${1:-}" ]; then
    show_usage
    exit 1
fi

KEYBOARD_NAME="$1"
SIDE="${2:-}"
KEYBOARD_PATH=$(get_keyboard_path "$KEYBOARD_NAME")

if [ -z "$KEYBOARD_PATH" ]; then
    echo "Error: Unknown keyboard '$KEYBOARD_NAME'" >&2
    echo "" >&2
    show_usage
    exit 1
fi

if [ -n "$SIDE" ] && [ "$SIDE" != "left" ] && [ "$SIDE" != "right" ]; then
    echo "Error: Unknown side '$SIDE'. The side is left or right." >&2
    echo "" >&2
    show_usage
    exit 1
fi

cd "$SCRIPT_DIR"

CONVERTER=$(get_converter "$KEYBOARD_NAME")
KEYMAP=$(get_keymap "$KEYBOARD_NAME")

if uses_ee_hands "$KEYBOARD_PATH" "$KEYMAP"; then
    if [ -z "$SIDE" ]; then
        echo "Error: $KEYBOARD_NAME defines EE_HANDS, so each half needs its own build." >&2
        echo "Name the side, and run the script once for each half:" >&2
        echo "" >&2
        echo "    $0 $KEYBOARD_NAME left" >&2
        echo "    $0 $KEYBOARD_NAME right" >&2
        exit 1
    fi
elif [ -n "$SIDE" ]; then
    echo "Error: $KEYBOARD_NAME takes one file for both halves, so it accepts no side." >&2
    echo "It defines no EE_HANDS. Run:" >&2
    echo "" >&2
    echo "    $0 $KEYBOARD_NAME" >&2
    exit 1
fi

TARGET="${KEYBOARD_PATH}:${KEYMAP}"
FIRMWARE="${KEYBOARD_PATH//\//_}_${KEYMAP}"

if [ -n "$CONVERTER" ]; then
    FIRMWARE="${FIRMWARE}_${CONVERTER}"
fi

if [ -n "$SIDE" ]; then
    if ! SPLIT_TARGET="$(split_flash_target "$KEYBOARD_PATH" "$SIDE" "$CONVERTER")"; then
        exit 1
    fi
    TARGET="${TARGET}:${SPLIT_TARGET}"
    echo "Building $KEYBOARD_NAME ($KEYBOARD_PATH:$KEYMAP) for the $SIDE half..."
    case "$SPLIT_TARGET" in
        uf2-*)
            echo "Put the $SIDE half into the bootloader. The build waits for the drive."
            ;;
        *)
            echo "Plug in the $SIDE half. Reset it when the build asks for it."
            ;;
    esac
else
    echo "Building $KEYBOARD_NAME ($KEYBOARD_PATH:$KEYMAP)..."
fi

if [ -n "$CONVERTER" ]; then
    make "$TARGET" CONVERT_TO="$CONVERTER"
else
    make "$TARGET"
fi

# The side changes the firmware on the ChibiOS targets, and it changes no
# firmware byte on the AVR targets.
#
# platforms/chibios/flash.mk:50-56 adds -DINIT_EE_HANDS_LEFT or
# -DINIT_EE_HANDS_RIGHT for `uf2-split-<side>` and for `dfu-util-split-<side>`.
# Thus the two halves hold different bytes. Both sides write the same file name,
# so the second build overwrites the first. Rename each one, and keep both.
#
# platforms/avr/flash.mk:70-74 and 126-130 send eeprom-lefthand.eep or
# eeprom-righthand.eep to the EEPROM of the board through the programmer, and
# they add no compiler define. Thus the .hex holds the same bytes for both
# halves. A sided name there would claim a difference that the file does not
# hold, so the AVR targets keep the plain name.

# The extension follows the target. A UF2 build writes a .uf2, a dfu-util build
# writes a .bin, and a build also leaves a .hex beside them.
SIDED_EXTENSIONS=(uf2 hex bin)

if [ -n "$SIDE" ]; then
    case "$SPLIT_TARGET" in
        uf2-split-*|dfu-util-split-*)
            RENAMED=""
            for EXTENSION in "${SIDED_EXTENSIONS[@]}"; do
                if [ -f "$FIRMWARE.$EXTENSION" ]; then
                    mv "$FIRMWARE.$EXTENSION" "${FIRMWARE}_${SIDE}.$EXTENSION"
                    echo "Kept the firmware as ${FIRMWARE}_${SIDE}.$EXTENSION"
                    RENAMED="yes"
                fi
            done
            # The rename holds the only copy of this half. With no file to
            # rename, the next build overwrites the half that this build made.
            if [ -z "$RENAMED" ]; then
                echo "Error: the $SIDE build left no firmware file to keep." >&2
                echo "The script looked for these files:" >&2
                for EXTENSION in "${SIDED_EXTENSIONS[@]}"; do
                    echo "    $FIRMWARE.$EXTENSION" >&2
                done
                exit 1
            fi
            ;;
        avrdude-split-*|dfu-split-*)
            echo "Both halves take one firmware file, and the build kept it."
            echo "The programmer wrote the $SIDE handedness into the EEPROM."
            ;;
        *)
            echo "Error: the script does not know what $SPLIT_TARGET leaves." >&2
            echo "Add the target to the rename below make, and run again." >&2
            exit 1
            ;;
    esac
fi
