#!/usr/bin/env bash
# Tests for build-my-keyboard.sh.
#
# Usage: ./test-build-my-keyboard.sh
#        SKIP_BUILD_TESTS=1 ./test-build-my-keyboard.sh   (compiles nothing)
#
# Each test runs the script inside a private sandbox. The sandbox holds a fake
# QMK tree and a fake `make` that records its arguments and runs no build. Thus
# a test proves which make target the script chooses, and it compiles nothing.
#
# The compile smoke test near the bottom is the one exception. It runs the real
# `make`, and it really builds firmware, because a fake `make` sees no compiler
# error. That section states its own rules.
#
# `mktemp -d` creates each sandbox, so two concurrent runs of this file never
# share a path. Never replace it with a fixed name under /tmp.

set -u

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_UNDER_TEST="$TEST_DIR/build-my-keyboard.sh"

PASS_COUNT=0
FAIL_COUNT=0
CURRENT_TEST=""
SANDBOXES=()

# --- The sandbox ------------------------------------------------------------

# Creates a sandbox and echoes its path. The sandbox holds `bin/make`, a copy of
# the script under test, and a keyboard tree with no config.h. Each keyboard
# gets its keymap at the mapped level, which is the usual shape. A test that
# needs a `config.h`, or a keymap at a different level, writes it itself. Thus
# every test states its own fixture.
new_sandbox() {
    local sandbox
    sandbox="$(mktemp -d "${TMPDIR:-/tmp}/build-my-keyboard-test-$$-XXXXXXXX")"
    SANDBOXES+=("$sandbox")

    mkdir -p "$sandbox/bin" "$sandbox/tree"
    cp "$SCRIPT_UNDER_TEST" "$sandbox/tree/build-my-keyboard.sh"

    local keyboard
    for keyboard in \
        geigeigeist/totem:vial \
        sofle/rev1:bertotrackpad \
        crkbd/rev1:vial \
        lily58/r2g:vial \
        tweetydabird/lotus58:vial
    do
        mkdir -p "$sandbox/tree/keyboards/${keyboard%%:*}"
        write_keymap "$sandbox" "${keyboard%%:*}/keymaps/${keyboard##*:}"
    done

    cat > "$sandbox/bin/make" <<'SHIM'
#!/usr/bin/env bash
printf '%s' "$*" > "$MAKE_ARGV_FILE"
if [ -n "${MAKE_ARTIFACT:-}" ]; then
    : > "$MAKE_ARTIFACT"
fi
SHIM
    chmod +x "$sandbox/bin/make"

    # The script asks the QMK CLI for the bootloader, because the make target
    # that writes handedness differs per bootloader. This shim answers with
    # QMK_BOOTLOADER. The sentinel `none` makes it answer nothing, which is what
    # a QMK CLI that cannot read the keyboard does.
    # It lives outside `bin`, so a test against the real tree can take the fake
    # `make` and leave the real QMK CLI in place.
    mkdir -p "$sandbox/qmk-bin"
    cat > "$sandbox/qmk-bin/qmk" <<'SHIM'
#!/usr/bin/env bash
[ "${QMK_BOOTLOADER:-}" = "none" ] && exit 0
printf 'bootloader: %s\n' "${QMK_BOOTLOADER:-rp2040}"
SHIM
    chmod +x "$sandbox/qmk-bin/qmk"

    printf '%s' "$sandbox"
}

# Writes a config.h into the sandbox tree. Give the path below `keyboards/`.
write_config() {
    local sandbox="$1" relative_path="$2" body="$3"
    mkdir -p "$sandbox/tree/keyboards/$(dirname "$relative_path")"
    printf '%s\n' "$body" > "$sandbox/tree/keyboards/$relative_path"
}

# The two file names that carry a converter definition.
CONVERTER_MK_NAME='converter.mk'
PRE_CONVERTER_MK_NAME='pre_converter.mk'

# Writes a converter definition into the sandbox tree. Give the platform
# directory, the converter directory name, and the body.
#
# A converter replaces the board of a keyboard, so it replaces the bootloader
# too. QMK keeps that bootloader in this file, and the script reads it from
# here. The QMK CLI cannot answer for it, because the CLI reads the keyboard
# and reports the board that the keyboard names.
write_converter() {
    local sandbox="$1" platform="$2" directory="$3" body="$4"
    local converter_dir="$sandbox/tree/platforms/$platform/converters/$directory"
    mkdir -p "$converter_dir"
    printf '%s\n' "$body" > "$converter_dir/$CONVERTER_MK_NAME"
}

# Writes a pre_converter.mk into the sandbox tree, with the same arguments.
# QMK gives a deprecated converter name this file alone, and the file names the
# converter that took its place.
write_pre_converter() {
    local sandbox="$1" platform="$2" directory="$3" body="$4"
    local converter_dir="$sandbox/tree/platforms/$platform/converters/$directory"
    mkdir -p "$converter_dir"
    printf '%s\n' "$body" > "$converter_dir/$PRE_CONVERTER_MK_NAME"
}

# The two file names that make a directory a keymap.
KEYMAP_C_NAME='keymap.c'
KEYMAP_JSON_NAME='keymap.json'

# Puts a keymap into the sandbox tree. Give the keymap directory below
# `keyboards/`, and the keymap file name. The name defaults to keymap.c. QMK
# finds a keymap by that file, so the directory alone is not a keymap. The
# keymap directory sets which config.h QMK reads.
write_keymap() {
    local sandbox="$1" relative_path="$2" file_name="${3:-$KEYMAP_C_NAME}"
    local body='// a keymap'
    if [ "$file_name" = "$KEYMAP_JSON_NAME" ]; then
        body='{}'
    fi
    mkdir -p "$sandbox/tree/keyboards/$relative_path"
    printf '%s\n' "$body" > "$sandbox/tree/keyboards/$relative_path/$file_name"
}

# Removes a directory from the sandbox tree. Give the path below `keyboards/`.
# A test uses it to take the keymaps away from one level of the tree.
remove_from_tree() {
    local sandbox="$1" relative_path="$2"
    rm -rf "${sandbox:?}/tree/keyboards/$relative_path"
}

# Runs the script under test, and records what each stream held. Sets
# STDOUT_TEXT, STDERR_TEXT, OUTPUT, STATUS, and MAKE_ARGV. OUTPUT holds both
# streams together, and STDOUT_TEXT and STDERR_TEXT hold them apart, because a
# test asserts which stream carries an error. MAKE_ARGV stays empty when the
# script never reaches make.
#
# Give the sandbox, the directory to run the script in, and the PATH for the
# run. Every caller takes the fake `make` from the sandbox, so the run compiles
# nothing.
capture_run() {
    local sandbox="$1" work_dir="$2" run_path="$3"
    shift 3

    local argv_file="$sandbox/make-argv.txt"
    local stderr_file="$sandbox/stderr.txt"
    rm -f "$argv_file" "$stderr_file"

    STDOUT_TEXT="$(
        cd "$work_dir" &&
        PATH="$run_path" \
        MAKE_ARGV_FILE="$argv_file" \
        MAKE_ARTIFACT="${MAKE_ARTIFACT:-}" \
        QMK_BOOTLOADER="${QMK_BOOTLOADER:-}" \
        ./build-my-keyboard.sh "$@" 2>"$stderr_file"
    )"
    STATUS=$?
    STDERR_TEXT="$(cat "$stderr_file" 2>/dev/null || true)"
    OUTPUT="$STDOUT_TEXT
$STDERR_TEXT"
    MAKE_ARGV="$(cat "$argv_file" 2>/dev/null || true)"
}

# Runs the script against the fake keyboard tree of the sandbox, and against the
# fake QMK CLI.
run_in_sandbox() {
    local sandbox="$1"
    shift
    capture_run "$sandbox" "$sandbox/tree" "$sandbox/bin:$sandbox/qmk-bin:$PATH" "$@"
}

# --- The assertions ---------------------------------------------------------

start_test() {
    CURRENT_TEST="$1"
}

fail() {
    FAIL_COUNT=$((FAIL_COUNT + 1))
    printf 'FAIL  %s\n      %s\n' "$CURRENT_TEST" "$1"
}

pass() {
    PASS_COUNT=$((PASS_COUNT + 1))
    printf 'ok    %s\n' "$CURRENT_TEST"
}

assert_make_argv() {
    local expected="$1"
    if [ "$MAKE_ARGV" = "$expected" ]; then
        pass
    else
        fail "make wanted [$expected], make got [$MAKE_ARGV]"
    fi
}

assert_refused() {
    local expected_text="$1"
    if [ "$STATUS" -eq 0 ]; then
        fail "wanted a non-zero exit, got 0"
    elif [ -n "$MAKE_ARGV" ]; then
        fail "wanted no make call, got [$MAKE_ARGV]"
    elif [[ "$OUTPUT" != *"$expected_text"* ]]; then
        fail "wanted the message to hold [$expected_text], got [$OUTPUT]"
    else
        pass
    fi
}

# Asserts that stderr holds the text, and that stdout holds no part of it. An
# error on stdout mixes the refusal into the build progress, and a caller that
# keeps stdout for the progress then reads the refusal as progress.
assert_stderr_holds() {
    local expected_text="$1"
    if [[ "$STDERR_TEXT" != *"$expected_text"* ]]; then
        fail "wanted stderr to hold [$expected_text], got [$STDERR_TEXT]"
    elif [[ "$STDOUT_TEXT" == *"$expected_text"* ]]; then
        fail "wanted stdout to hold no [$expected_text], got [$STDOUT_TEXT]"
    else
        pass
    fi
}

assert_file_exists() {
    local path="$1"
    if [ -f "$path" ]; then
        pass
    else
        fail "wanted the file [$path], and it does not exist"
    fi
}

assert_file_absent() {
    local path="$1"
    if [ -e "$path" ]; then
        fail "wanted no file [$path], and it exists"
    else
        pass
    fi
}

# Asserts that the build finished, and that its output holds the text.
assert_output_holds() {
    local expected_text="$1"
    if [ "$STATUS" -ne 0 ]; then
        fail "wanted a zero exit, got $STATUS, output [$OUTPUT]"
    elif [[ "$OUTPUT" != *"$expected_text"* ]]; then
        fail "wanted the output to hold [$expected_text], got [$OUTPUT]"
    else
        pass
    fi
}

# Asserts that the script stopped with a non-zero exit, and that its output
# holds the text. The script runs make first here, so assert_refused, which
# also wants no make call, does not fit.
assert_stopped_with() {
    local expected_text="$1"
    if [ "$STATUS" -eq 0 ]; then
        fail "wanted a non-zero exit, got 0, output [$OUTPUT]"
    elif [[ "$OUTPUT" != *"$expected_text"* ]]; then
        fail "wanted the message to hold [$expected_text], got [$OUTPUT]"
    else
        pass
    fi
}

# --- The tests --------------------------------------------------------------

EE_HANDS_CONFIG='#pragma once
#define EE_HANDS'

NO_EE_HANDS_CONFIG='#pragma once
#define TAPPING_TERM 170'

test_left_side_picks_the_split_left_target() {
    start_test "a left side gives the uf2-split-left target"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem left
    assert_make_argv "geigeigeist/totem:vial:uf2-split-left"
}

test_right_side_picks_the_split_right_target() {
    start_test "a right side gives the uf2-split-right target"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem right
    assert_make_argv "geigeigeist/totem:vial:uf2-split-right"
}

test_a_caterina_keyboard_flashes_with_avrdude() {
    start_test "a caterina keyboard gives the avrdude-split-left target"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" lily58/config.h "$EE_HANDS_CONFIG"
    QMK_BOOTLOADER=caterina run_in_sandbox "$sandbox" lily58 left
    assert_make_argv "lily58/r2g:vial:avrdude-split-left"
}

test_a_dfu_keyboard_flashes_with_dfu() {
    start_test "an atmel-dfu keyboard gives the dfu-split-right target"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" lily58/config.h "$EE_HANDS_CONFIG"
    QMK_BOOTLOADER=atmel-dfu run_in_sandbox "$sandbox" lily58 right
    assert_make_argv "lily58/r2g:vial:dfu-split-right"
}

test_a_uf2boot_keyboard_flashes_with_uf2() {
    start_test "a uf2boot keyboard gives the uf2-split-left target"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" lily58/config.h "$EE_HANDS_CONFIG"
    QMK_BOOTLOADER=uf2boot run_in_sandbox "$sandbox" lily58 left
    unset QMK_BOOTLOADER
    assert_make_argv "lily58/r2g:vial:uf2-split-left"
}

test_an_stm32_keyboard_flashes_with_dfu_util() {
    start_test "an stm32-dfu keyboard gives the dfu-util-split-left target"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" lily58/config.h "$EE_HANDS_CONFIG"
    QMK_BOOTLOADER=stm32-dfu run_in_sandbox "$sandbox" lily58 left
    unset QMK_BOOTLOADER
    assert_make_argv "lily58/r2g:vial:dfu-util-split-left"
}

# `dfu-util-split-left` runs the `dfu-util` target of
# platforms/chibios/flash.mk:58, and that target runs plain dfu-util through
# EXEC_DFU_UTIL (lines 41-43). The `flash` rule of the same file sends a WB32
# board to EXEC_WB32_DFU_UPDATER on MCU_FAMILY, not on the bootloader name
# (lines 114-115), and that rule runs wb32-dfu-updater_cli. Thus a WB32 board on
# `dfu-util-split-<side>` takes the wrong tool, and the script must refuse it.
test_a_wb32_keyboard_is_refused() {
    start_test "a wb32-dfu keyboard is refused, and named"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" lily58/config.h "$EE_HANDS_CONFIG"
    QMK_BOOTLOADER=wb32-dfu run_in_sandbox "$sandbox" lily58 left
    unset QMK_BOOTLOADER
    assert_refused "wb32-dfu"
}

test_an_unknown_bootloader_is_refused() {
    start_test "a bootloader with no split target is refused, and named"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" lily58/config.h "$EE_HANDS_CONFIG"
    QMK_BOOTLOADER=bootloader-from-mars run_in_sandbox "$sandbox" lily58 left
    assert_refused "bootloader-from-mars"
}

test_a_silent_qmk_cli_stops_the_build() {
    start_test "a QMK CLI that names no bootloader stops the build"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" lily58/config.h "$EE_HANDS_CONFIG"
    QMK_BOOTLOADER=none run_in_sandbox "$sandbox" lily58 left
    assert_refused "bootloader"
}

# The converter of the sandbox sofle, and the bootloader that it carries.
SANDBOX_CONVERTER_DIR='promicro_to_rp2040_ce'
SANDBOX_CONVERTER_BOOTLOADER='BOOTLOADER := rp2040'

# The converter that a deprecated name of the sandbox hands the build to. QMK
# gives the same name to the real promicro_rp2040 converter of this tree.
SANDBOX_REPLACEMENT_CONVERTER='sparkfun_pm2040'

# A converter replaces the board, so it replaces the bootloader of the build.
# The QMK CLI reads the keyboard alone, and it reports the board that the
# keyboard names. Thus the CLI answers for hardware that a converted build
# never runs, and the script must read the converter instead.
#
# QMK_BOOTLOADER is caterina here, which is an AVR bootloader and gives an
# avrdude target. The converter names rp2040. A script that reads the CLI takes
# caterina and flashes a UF2 board with avrdude, so this test fails on the
# answer that the CLI gives.
test_a_converted_keyboard_that_needs_a_side_takes_the_converter_bootloader() {
    start_test "a converter plus a side takes the bootloader of the converter"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" sofle/config.h "$EE_HANDS_CONFIG"
    write_converter "$sandbox" chibios "$SANDBOX_CONVERTER_DIR" \
        "$SANDBOX_CONVERTER_BOOTLOADER"
    MAKE_ARTIFACT="sofle_rev1_bertotrackpad_rp2040_ce.uf2" QMK_BOOTLOADER=caterina \
        run_in_sandbox "$sandbox" sofle left
    unset MAKE_ARTIFACT
    unset QMK_BOOTLOADER
    assert_make_argv "sofle/rev1:bertotrackpad:uf2-split-left CONVERT_TO=rp2040_ce"
}

# The sided name reaches a converted build too. platforms/chibios/flash.mk:50-56
# adds -DINIT_EE_HANDS_LEFT for `uf2-split-left`, so the two halves hold
# different bytes, and both files are worth a name.
test_a_converted_sided_build_keeps_the_file_under_a_sided_name() {
    start_test "a converted sided build renames the firmware to hold the side"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" sofle/config.h "$EE_HANDS_CONFIG"
    write_converter "$sandbox" chibios "$SANDBOX_CONVERTER_DIR" \
        "$SANDBOX_CONVERTER_BOOTLOADER"
    MAKE_ARTIFACT="sofle_rev1_bertotrackpad_rp2040_ce.uf2" \
        run_in_sandbox "$sandbox" sofle left
    unset MAKE_ARTIFACT
    assert_file_exists "$sandbox/tree/sofle_rev1_bertotrackpad_rp2040_ce_left.uf2"
}

# A converter that QMK does not define leaves the script with no bootloader. A
# guess there flashes a board with the wrong tool, so the script must refuse and
# name the converter.
test_a_converter_that_qmk_does_not_define_is_refused() {
    start_test "a converter with no definition in QMK is refused, and named"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" sofle/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" sofle left
    assert_refused "rp2040_ce"
}

# QMK gives a deprecated converter name a pre_converter.mk and no converter.mk.
# That file names the converter that took its place, and the bootloader lives
# with the replacement. The script follows that name.
test_a_deprecated_converter_follows_its_replacement() {
    start_test "a converter that names a replacement takes the bootloader of it"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" sofle/config.h "$EE_HANDS_CONFIG"
    write_pre_converter "$sandbox" chibios "$SANDBOX_CONVERTER_DIR" \
        "ACTIVE_CONVERTER:=$SANDBOX_REPLACEMENT_CONVERTER"
    write_converter "$sandbox" chibios "promicro_to_$SANDBOX_REPLACEMENT_CONVERTER" \
        "$SANDBOX_CONVERTER_BOOTLOADER"
    MAKE_ARTIFACT="sofle_rev1_bertotrackpad_rp2040_ce.uf2" \
        run_in_sandbox "$sandbox" sofle left
    unset MAKE_ARTIFACT
    assert_make_argv "sofle/rev1:bertotrackpad:uf2-split-left CONVERT_TO=rp2040_ce"
}

# A hop leaves the function on the replacement name, and the caller knows the
# name that it gave alone. Thus a refusal after a hop must name the converter of
# the caller. It must name the replacement too, because the missing
# converter.mk belongs to the replacement.
#
# The replacement here carries no converter.mk, so the hop ends with no
# bootloader.
test_a_refusal_after_a_hop_names_the_converter_that_was_asked_for() {
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" sofle/config.h "$EE_HANDS_CONFIG"
    write_pre_converter "$sandbox" chibios "$SANDBOX_CONVERTER_DIR" \
        "ACTIVE_CONVERTER:=$SANDBOX_REPLACEMENT_CONVERTER"
    run_in_sandbox "$sandbox" sofle left

    start_test "a refusal after a hop names the converter that was asked for"
    assert_refused "rp2040_ce"

    start_test "a refusal after a hop names the replacement converter too"
    assert_refused "$SANDBOX_REPLACEMENT_CONVERTER"
}

# QMK names one converter directory for each board that the converter replaces,
# such as promicro_to_rp2040_ce and elite_c_to_rp2040_ce. Every one of them
# names the same bootloader today. Two answers would leave the script with no
# way to pick, and a pick between two bootloaders is a guess.
test_converters_that_disagree_on_the_bootloader_are_refused() {
    start_test "converters that name two bootloaders are refused, and named"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" sofle/config.h "$EE_HANDS_CONFIG"
    write_converter "$sandbox" chibios "$SANDBOX_CONVERTER_DIR" \
        "$SANDBOX_CONVERTER_BOOTLOADER"
    write_converter "$sandbox" chibios elite_c_to_rp2040_ce 'BOOTLOADER := stm32-dfu'
    run_in_sandbox "$sandbox" sofle left
    assert_refused "rp2040_ce"
}

# A converter names a bootloader that the case table of the script does not
# hold. The script must refuse it exactly as it refuses an unmapped bootloader
# from the QMK CLI.
test_a_converter_bootloader_with_no_split_target_is_refused() {
    start_test "a converter bootloader with no split target is refused, and named"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" sofle/config.h "$EE_HANDS_CONFIG"
    write_converter "$sandbox" chibios "$SANDBOX_CONVERTER_DIR" \
        'BOOTLOADER := bootloader-from-mars'
    run_in_sandbox "$sandbox" sofle left
    assert_refused "bootloader-from-mars"
}

test_a_split_handed_keyboard_needs_a_side() {
    start_test "a keyboard with EE_HANDS refuses to build without a side"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem
    assert_refused "EE_HANDS"
}

test_a_split_handed_keyboard_names_both_sides_in_the_message() {
    start_test "the refusal names both sides"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem
    assert_refused "totem right"
}

test_a_single_file_keyboard_refuses_a_side() {
    start_test "a keyboard without EE_HANDS refuses a side"
    local sandbox
    sandbox="$(new_sandbox)"
    run_in_sandbox "$sandbox" sofle left
    assert_refused "one file"
}

test_an_unknown_side_is_refused() {
    start_test "a side that is not left or right is refused"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem sideways
    assert_refused "sideways"
}

test_the_converter_keyboard_still_builds() {
    start_test "the sofle keeps its keymap and its converter"
    local sandbox
    sandbox="$(new_sandbox)"
    run_in_sandbox "$sandbox" sofle
    assert_make_argv "sofle/rev1:bertotrackpad CONVERT_TO=rp2040_ce"
}

test_a_plain_keyboard_still_builds() {
    start_test "the lily58 keeps its plain target"
    local sandbox
    sandbox="$(new_sandbox)"
    run_in_sandbox "$sandbox" lily58
    assert_make_argv "lily58/r2g:vial"
}

test_an_unknown_keyboard_is_refused() {
    start_test "an unknown keyboard name is refused"
    local sandbox
    sandbox="$(new_sandbox)"
    run_in_sandbox "$sandbox" glove80
    assert_refused "glove80"
}

test_no_argument_shows_the_usage() {
    start_test "no argument shows the usage"
    local sandbox
    sandbox="$(new_sandbox)"
    run_in_sandbox "$sandbox"
    assert_refused "Usage"
}

test_a_sided_build_keeps_the_file_under_a_sided_name() {
    start_test "a sided build renames the firmware to hold the side"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$EE_HANDS_CONFIG"
    MAKE_ARTIFACT="geigeigeist_totem_vial.uf2" \
        run_in_sandbox "$sandbox" totem left
    unset MAKE_ARTIFACT
    assert_file_exists "$sandbox/tree/geigeigeist_totem_vial_left.uf2"
}

# A ChibiOS dfu-util build writes a .bin, and the side reaches the compiler
# there too: platforms/chibios/flash.mk:50-56 adds -DINIT_EE_HANDS_LEFT for
# `dfu-util-split-left` exactly as it does for `uf2-split-left`. Thus the two
# halves hold different bytes, and both files are worth a name.
test_a_sided_dfu_util_build_keeps_the_bin_under_a_sided_name() {
    start_test "a sided dfu-util build renames the .bin to hold the side"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" lily58/config.h "$EE_HANDS_CONFIG"
    MAKE_ARTIFACT="lily58_r2g_vial.bin" QMK_BOOTLOADER=stm32-dfu \
        run_in_sandbox "$sandbox" lily58 left
    unset MAKE_ARTIFACT
    unset QMK_BOOTLOADER
    assert_file_exists "$sandbox/tree/lily58_r2g_vial_left.bin"
}

# The sentence that a build prints when the side changes no firmware byte.
ONE_FILE_TEXT='Both halves take one firmware file'

# The AVR split targets send the handedness through the programmer, from
# eeprom-lefthand.eep or eeprom-righthand.eep: `dfu-split-left` at
# platforms/avr/flash.mk:70-74, and `avrdude-split-left` at lines 126-130.
# Neither target adds a compiler define, so the .hex holds the same bytes for
# both halves. A sided name on that file would claim a difference that the file
# does not hold.
AVR_SIDED_BOOTLOADERS=(caterina atmel-dfu)

test_a_sided_avr_build_keeps_one_file_for_both_halves() {
    local bootloader sandbox
    for bootloader in "${AVR_SIDED_BOOTLOADERS[@]}"; do
        sandbox="$(new_sandbox)"
        write_config "$sandbox" lily58/config.h "$EE_HANDS_CONFIG"
        MAKE_ARTIFACT="lily58_r2g_vial.hex" QMK_BOOTLOADER="$bootloader" \
            run_in_sandbox "$sandbox" lily58 left
        unset MAKE_ARTIFACT
        unset QMK_BOOTLOADER

        start_test "a $bootloader build keeps the .hex under its plain name"
        assert_file_exists "$sandbox/tree/lily58_r2g_vial.hex"

        start_test "a $bootloader build writes no sided .hex"
        assert_file_absent "$sandbox/tree/lily58_r2g_vial_left.hex"

        start_test "a $bootloader build says that both halves take one file"
        assert_output_holds "$ONE_FILE_TEXT"
    done
}

# The rename holds the only copy of one half. When the build leaves no file,
# the rename has nothing to keep, and the next build overwrites the half that
# this build made. Thus the script must stop, and it must name the files that
# it looked for.
test_a_sided_uf2_build_with_no_firmware_stops() {
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem left

    start_test "a sided uf2 build that writes no firmware stops the script"
    assert_stopped_with "geigeigeist_totem_vial.uf2"

    start_test "a sided uf2 build that writes no firmware keeps no sided file"
    assert_file_absent "$sandbox/tree/geigeigeist_totem_vial_left.uf2"
}

test_a_commented_define_is_not_a_definition() {
    start_test "a commented-out EE_HANDS does not make a keyboard split-handed"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h '#pragma once
// #define EE_HANDS'
    run_in_sandbox "$sandbox" totem
    assert_make_argv "geigeigeist/totem:vial"
}

test_ee_hands_in_the_keymap_config_counts() {
    start_test "EE_HANDS in the keymap config.h makes a keyboard split-handed"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/keymaps/vial/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem
    assert_refused "EE_HANDS"
}

test_ee_hands_in_a_keymap_above_the_keyboard_counts() {
    start_test "EE_HANDS in a keymap above the keyboard directory makes a keyboard split-handed"
    local sandbox
    sandbox="$(new_sandbox)"
    remove_from_tree "$sandbox" crkbd/rev1/keymaps
    write_keymap "$sandbox" crkbd/keymaps/vial
    write_config "$sandbox" crkbd/keymaps/vial/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" crkbd
    assert_refused "EE_HANDS"
}

test_a_keymap_json_keymap_counts() {
    start_test "a keymap.json above the keyboard directory also gives the config.h"
    local sandbox
    sandbox="$(new_sandbox)"
    remove_from_tree "$sandbox" crkbd/rev1/keymaps
    write_keymap "$sandbox" crkbd/keymaps/vial "$KEYMAP_JSON_NAME"
    write_config "$sandbox" crkbd/keymaps/vial/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" crkbd
    assert_refused "EE_HANDS"
}

test_the_deepest_keymap_hides_the_keymaps_above_it() {
    start_test "a keymap beside the keyboard hides the keymap above it"
    local sandbox
    sandbox="$(new_sandbox)"
    write_keymap "$sandbox" crkbd/keymaps/vial
    write_config "$sandbox" crkbd/keymaps/vial/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" crkbd
    assert_make_argv "crkbd/rev1:vial CONVERT_TO=rp2040_ce"
}

test_ee_hands_in_a_parent_directory_counts() {
    start_test "EE_HANDS in a parent directory config.h makes a keyboard split-handed"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" sofle/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" sofle
    assert_refused "EE_HANDS"
}

test_ee_hands_in_a_post_config_counts() {
    start_test "EE_HANDS in post_config.h makes a keyboard split-handed"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" crkbd/post_config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" crkbd
    assert_refused "EE_HANDS"
}

test_a_define_that_starts_with_ee_hands_does_not_count() {
    start_test "a define named EE_HANDS_LEFT is not EE_HANDS"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h '#pragma once
#define EE_HANDS_LEFT'
    run_in_sandbox "$sandbox" totem
    assert_make_argv "geigeigeist/totem:vial"
}

test_a_define_that_ends_with_ee_hands_does_not_count() {
    start_test "a define named INIT_EE_HANDS_LEFT is not EE_HANDS"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h '#pragma once
#define INIT_EE_HANDS_LEFT'
    run_in_sandbox "$sandbox" totem
    assert_make_argv "geigeigeist/totem:vial"
}

test_an_unrelated_define_does_not_count() {
    start_test "a config.h without EE_HANDS leaves a keyboard on one file"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$NO_EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem
    assert_make_argv "geigeigeist/totem:vial"
}

test_a_missing_keyboard_directory_fails_closed() {
    start_test "a keyboard directory that does not exist stops the build"
    local sandbox
    sandbox="$(new_sandbox)"
    rm -rf "$sandbox/tree/keyboards/geigeigeist"
    run_in_sandbox "$sandbox" totem
    assert_refused "keyboards/geigeigeist/totem"
}

# --- The streams ------------------------------------------------------------
#
# Every error goes to stderr, and the build progress goes to stdout. Thus a
# caller keeps the progress on stdout, and it still reads the refusal.

test_an_unknown_keyboard_writes_its_error_to_stderr() {
    start_test "an unknown keyboard writes its error to stderr"
    local sandbox
    sandbox="$(new_sandbox)"
    run_in_sandbox "$sandbox" glove80
    assert_stderr_holds "Error: Unknown keyboard"
}

test_an_unknown_side_writes_its_error_to_stderr() {
    start_test "an unknown side writes its error to stderr"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem sideways
    assert_stderr_holds "Error: Unknown side"
}

test_a_missing_side_writes_its_error_to_stderr() {
    start_test "a keyboard that needs a side writes its error to stderr"
    local sandbox
    sandbox="$(new_sandbox)"
    write_config "$sandbox" geigeigeist/totem/config.h "$EE_HANDS_CONFIG"
    run_in_sandbox "$sandbox" totem
    assert_stderr_holds "Error: totem defines EE_HANDS"
}

test_a_side_on_a_single_file_keyboard_writes_its_error_to_stderr() {
    start_test "a side on a single-file keyboard writes its error to stderr"
    local sandbox
    sandbox="$(new_sandbox)"
    run_in_sandbox "$sandbox" sofle left
    assert_stderr_holds "Error: sofle takes one file"
}

# `show_usage` runs on the no-argument path, and on two error paths. Every one
# of the three then stops the script with a non-zero exit, and no successful
# build prints the usage. Thus the usage is part of a refusal, and it goes to
# stderr with the errors.
test_the_usage_goes_to_stderr() {
    start_test "the usage goes to stderr"
    local sandbox
    sandbox="$(new_sandbox)"
    run_in_sandbox "$sandbox"
    assert_stderr_holds "Usage:"
}

# --- The tests against the real tree ----------------------------------------
#
# The sandbox tests prove the logic. These tests prove that the logic reads the
# real keyboards, so a fixture that drifts from the tree cannot stay green.
# They cover every keyboard that the script maps, because a keyboard that no
# test names is a keyboard whose answer nobody checks.

# The answer for a keyboard that needs a side. Any other answer in the table
# below is the make command line that the script runs.
NEEDS_A_SIDE='needs-a-side'

# Every keyboard that the script maps, and the answer that this repository
# gives today. Each answer is a literal. Never compute an answer from the
# script under test, because a computed answer proves nothing.
#
# Three of these keyboards keep the keymap above the mapped directory:
# crkbd/rev1:vial takes keyboards/crkbd/keymaps/vial, sofle/rev1:bertotrackpad
# takes keyboards/sofle/keymaps/bertotrackpad, and lily58/r2g:vial takes
# keyboards/lily58/keymaps/vial.
REAL_TREE_ROWS=(
    "totem|$NEEDS_A_SIDE"
    "crkbd|$NEEDS_A_SIDE"
    "sofle|sofle/rev1:bertotrackpad CONVERT_TO=rp2040_ce"
    "lily58|lily58/r2g:vial"
    "lotus58|tweetydabird/lotus58:vial"
)

# Runs the script against the real keyboard tree of this repository, with the
# fake `make` on PATH. Sets the same variables that run_in_sandbox sets. The
# build compiles nothing, and it writes nothing below `keyboards/`.
#
# The PATH holds `bin` only, never `qmk-bin`. Thus the fake `make` builds
# nothing, and the real QMK CLI answers for the real keyboard.
run_against_the_real_tree() {
    local sandbox="$1"
    shift
    capture_run "$sandbox" "$TEST_DIR" "$sandbox/bin:$PATH" "$@"
}

# Answers with every keyboard name that get_keyboard_path maps. The names come
# from the script itself. Thus a new keyboard with no row in REAL_TREE_ROWS
# makes the coverage test below fail.
mapped_keyboard_names() {
    sed -n '/^get_keyboard_path()/,/^}/p' "$SCRIPT_UNDER_TEST" |
        sed -n 's/^[[:space:]]*\([a-z0-9][a-z0-9]*\))[[:space:]]*echo "[^"]*".*/\1/p'
}

test_the_real_tree_rows_cover_every_mapped_keyboard() {
    start_test "the real-tree table covers every keyboard the script maps"
    local mapped rows
    mapped="$(mapped_keyboard_names | sort | tr '\n' ' ')"
    rows="$(printf '%s\n' "${REAL_TREE_ROWS[@]%%|*}" | sort | tr '\n' ' ')"
    if [ -z "$mapped" ]; then
        fail "read no keyboard name from get_keyboard_path in $SCRIPT_UNDER_TEST"
    elif [ "$mapped" != "$rows" ]; then
        fail "the script maps [$mapped], and the table covers [$rows]"
    else
        pass
    fi
}

test_the_real_tree_gives_the_expected_answer() {
    local row keyboard expected sandbox
    for row in "${REAL_TREE_ROWS[@]}"; do
        keyboard="${row%%|*}"
        expected="${row#*|}"
        sandbox="$(new_sandbox)"
        run_against_the_real_tree "$sandbox" "$keyboard"
        if [ "$expected" = "$NEEDS_A_SIDE" ]; then
            start_test "the real $keyboard in this repository needs a side"
            assert_refused "EE_HANDS"
        else
            start_test "the real $keyboard in this repository takes one file"
            assert_make_argv "$expected"
        fi
    done
}

# Every keyboard of this repository that needs a side, and the make target that
# the real tree gives for its left half. A keyboard that asks for a side must
# also name a target that its own platform defines.
#
# The two rows reach the bootloader by two different roads. The Totem names its
# own board, so the QMK CLI answers for it. The wired Corne names a Pro Micro
# and converts to rp2040_ce, so the CLI answers caterina, which is the board
# that the converter replaces. Only the converter holds the true answer.
#
# Both roads end at a UF2 target today. The sandbox tests above hold the AVR,
# the STM32, and the refused answers, so no bootloader family loses its test.
REAL_TREE_SIDED_ROWS=(
    "totem|geigeigeist/totem:vial:uf2-split-left"
    "crkbd|crkbd/rev1:vial:uf2-split-left CONVERT_TO=rp2040_ce"
)

test_the_real_tree_sided_rows_cover_every_split_handed_keyboard() {
    start_test "the sided table covers every keyboard that the real tree sides"
    local row keyboard sandbox needs=() covered
    for row in "${REAL_TREE_ROWS[@]}"; do
        [ "${row#*|}" = "$NEEDS_A_SIDE" ] && needs+=("${row%%|*}")
    done
    covered="$(printf '%s\n' "${REAL_TREE_SIDED_ROWS[@]%%|*}" | sort | tr '\n' ' ')"
    keyboard="$(printf '%s\n' "${needs[@]:-}" | sort | tr '\n' ' ')"
    if [ "$keyboard" != "$covered" ]; then
        fail "the real tree sides [$keyboard], and the sided table covers [$covered]"
    else
        pass
    fi
}

test_the_real_tree_gives_the_expected_sided_target() {
    local row keyboard expected sandbox
    for row in "${REAL_TREE_SIDED_ROWS[@]}"; do
        keyboard="${row%%|*}"
        expected="${row#*|}"
        sandbox="$(new_sandbox)"
        run_against_the_real_tree "$sandbox" "$keyboard" left
        start_test "the real $keyboard gives the $expected target"
        assert_make_argv "$expected"
    done
}

# --- The shell scripts themselves -------------------------------------------
#
# ShellCheck reads the scripts of this repository. A review found two ShellCheck
# problems in one file at one time, so a reader alone does not hold this line.

# The command that installs shellcheck on this machine.
SHELLCHECK_INSTALL_COMMAND='brew install shellcheck'

# Every shell script at the root of this repository. Add a script to this list,
# and shellcheck reads it too. Never name a script anywhere else, because a
# second list drifts from this one.
ROOT_SHELL_SCRIPTS=(
    build-my-keyboard.sh
    test-build-my-keyboard.sh
)

# Runs shellcheck on the script, and reports what it found. Give the path below
# the repository root.
#
# The severity stays at the default, which reports every message. SC2086 comes
# in at the info level, so a stricter severity drops it.
#
# The test fails closed. When shellcheck is not on PATH, it fails and names the
# install command. It never skips, because a skip prints no failure, and a
# reader then reads a hole in the coverage as a clean run.
check_with_shellcheck() {
    local script="$1" findings
    start_test "shellcheck finds no problem in $script"
    if ! command -v shellcheck >/dev/null 2>&1; then
        fail "shellcheck is not on PATH. Install it with: $SHELLCHECK_INSTALL_COMMAND"
    elif ! findings="$(shellcheck "$TEST_DIR/$script" 2>&1)"; then
        fail "shellcheck reports:
$findings"
    else
        pass
    fi
}

test_the_root_shell_scripts_pass_shellcheck() {
    local script
    for script in "${ROOT_SHELL_SCRIPTS[@]}"; do
        check_with_shellcheck "$script"
    done
}

# --- The compile smoke test -------------------------------------------------
#
# Every test above runs a fake `make`, so no test above compiles one byte. The
# QMK 2025 update broke the Corne keymap in three ways at one time, and each way
# stopped a compiler, a linker, or an archiver. A fake `make` reads none of
# them. Thus this section runs the real `make`, and it really builds firmware.
#
# The section runs by default, because a guard behind a flag guards nothing.
# Set SKIP_BUILD_TESTS to leave it out, and read the notice that the skip
# prints. A silent skip looks exactly like a pass.
#
# The build shares `.build/` at the root of this repository with every other
# build of this tree, and it keeps that directory, because a private build
# directory makes every run a cold build of some minutes. Thus this section is
# the one part of this file that two concurrent runs share. Two builds of one
# tree at one time clash for the same reason that two runs of `make` clash, and
# the clash gives a loud failure, never a false pass. Set SKIP_BUILD_TESTS in a
# run beside another build.
#
# A build that stops in the middle can also leave objects from two different
# configurations in `.build/`, and QMK does not always replace them. The link
# step then reports an undefined reference to a symbol that a `#define`
# controls, such as nvm_dynamic_keymap_set_alt_repeat_key. That failure holds
# until somebody removes the object directory of the target. Remove
# `.build/obj_<target>` and run the suite again.

# The environment variable that leaves this section out. Any value counts.
SKIP_BUILD_TESTS_NAME='SKIP_BUILD_TESTS'

# Every firmware that this suite compiles. Each row holds three fields: the make
# target, the extra arguments of the build, and a note. An empty second field
# means no extra argument. Add a row of one line, and the suite compiles that
# firmware too.
#
# The note goes into the name of the test, because a reader of the results reads
# the names alone. Thus a note must say what a green row proves, and it must say
# what that row does not prove.
#
# The QMK 2025 update broke this keymap in three ways, and each row holds part
# of that ground:
#
#   RGB_MATRIX_MAXIMUM_BRIGHTNESS redefined     ->  the rp2040_ce row
#   the dynamic macros below the EEPROM floor   ->  the :elf row
#   SERIAL_DRIVER = vendor                      ->  the :elf row
#
# Neither of the last two reaches an RP2040 build. The EEPROM assertion fires on
# the 1024 bytes of an ATmega32U4 alone, and the converter overrides the serial
# driver value that broke the AVR archive step. Thus the rp2040_ce row alone
# leaves two of the three defects free to come back.
#
# The second row asks for `:elf`, and that target stops before check-size on
# purpose. This keymap links to 48094 bytes, an ATmega32U4 holds 28672, and
# check-size therefore fails a plain `crkbd/rev1:vial` row with every fix in
# place. That is the reason a plain AVR row cannot exist here. The `:elf` row
# compiles and links the AVR build, which is where both AVR defects stop it, and
# it makes no claim about a board.

# The build of the RP2040 Corne. The macro probes below read the flag file that
# this build leaves, so they take the target from here. Thus a probe always
# reads a build that ran.
RP2040_BUILD_TARGET='crkbd/rev1:vial'
RP2040_BUILD_ARGUMENTS='CONVERT_TO=rp2040_ce'

BUILD_ROWS=(
    "$RP2040_BUILD_TARGET|$RP2040_BUILD_ARGUMENTS|This firmware runs on the RP2040 Corne of this owner."
    "crkbd/rev1:vial:elf||This AVR object is too large for an ATmega32U4, and it guards the keymap configuration alone."
)

# The number of lines of build output that a failure reports. A compiler error
# and the make lines below it fit in this many, so the reader sees the reason
# without a second build of some minutes.
BUILD_OUTPUT_TAIL_LINES=30

# The extensions that a QMK build gives a firmware file. The build leaves one
# such file beside this script, and the cleanup below takes it away.
FIRMWARE_EXTENSIONS=(uf2 hex bin)

# Answers with the toolchain directories that build-my-keyboard.sh puts on
# PATH. The compilers live there, and a build without them finds no compiler.
# The answer comes from the script under test, so the two never drift.
#
# The `[$]` of the pattern is a literal dollar sign. A `\$` reads the same to
# sed, and ShellCheck reads it as a variable that single quotes hold back.
toolchain_path() {
    sed -n 's/^export PATH="\(.*\):[$]PATH"$/\1/p' "$SCRIPT_UNDER_TEST"
}

# Splits a build row into its three fields. Sets ROW_TARGET, ROW_ARGUMENTS, and
# ROW_NOTE. Two callers read a row, and one reader keeps them on one format.
split_build_row() {
    local row="$1" rest
    ROW_TARGET="${row%%|*}"
    rest="${row#*|}"
    ROW_ARGUMENTS="${rest%%|*}"
    ROW_NOTE="${rest#*|}"
}

# Answers with the make command line of a build row, without the word `make`. A
# row with no extra argument gives the target alone, and thus no trailing space.
build_row_label() {
    local target="$1" arguments="$2"
    if [ -n "$arguments" ]; then
        printf '%s %s' "$target" "$arguments"
    else
        printf '%s' "$target"
    fi
}

# Answers with the firmware file name that a build row leaves beside this
# script, without its extension. QMK names that file after the make target,
# with every / and : as _, and it appends the converter of a converted build.
#
# A make target of the form keyboard:keymap:step carries a third field, which
# names the build step. QMK keeps no part of that field in the file name, so
# `cut` drops it. The `:elf` row writes no file beside this script at all, and
# a row that names a flash step does write one.
build_firmware_base() {
    local target="$1" arguments="$2" base converter
    base="$(printf '%s' "$target" | cut -d: -f1,2)"
    base="${base//\//_}"
    base="${base//:/_}"
    converter="$(printf '%s\n' "$arguments" |
        sed -n 's/.*CONVERT_TO=\([^ ]*\).*/\1/p')"
    [ -n "$converter" ] && base="${base}_${converter}"
    printf '%s' "$base"
}

# Takes the firmware file of a build row away from the root of this repository.
# Give the file name without its extension.
#
# The file is gitignored, so it dirties no commit. It still must go:
# build-my-keyboard.sh reads that file after its own build, and a file that this
# test left behind answers for a build that never ran.
#
# `.build/` stays, because the next run reads it and compiles only what changed.
remove_root_firmware() {
    local base="$1" extension
    [ -n "$base" ] || return 0
    for extension in "${FIRMWARE_EXTENSIONS[@]}"; do
        rm -f "$TEST_DIR/$base.$extension"
    done
}

# Compiles one build row with the real `make`, and reports what it found. Give
# the make target, the extra arguments, and the note of the row.
#
# The build runs at the root of this repository, because QMK builds from there
# alone. A failure reports the tail of the build output, so the reader reads the
# compiler error here and never runs the build again to see it.
compile_build_row() {
    local target="$1" arguments="$2" note="$3" toolchain base output status
    local make_argv=("$target") extra=()

    start_test "$(build_row_label "$target" "$arguments") compiles. $note"

    toolchain="$(toolchain_path)"
    if [ -z "$toolchain" ]; then
        fail "read no toolchain PATH from $SCRIPT_UNDER_TEST"
        return
    fi

    if [ -n "$arguments" ]; then
        read -r -a extra <<< "$arguments"
        make_argv+=("${extra[@]}")
    fi

    base="$(build_firmware_base "$target" "$arguments")"
    output="$(cd "$TEST_DIR" && PATH="$toolchain:$PATH" make "${make_argv[@]}" 2>&1)"
    status=$?
    remove_root_firmware "$base"

    if [ "$status" -eq 0 ]; then
        pass
    else
        fail "make ${make_argv[*]} exited $status. The build output ends with:
$(printf '%s\n' "$output" | tail -n "$BUILD_OUTPUT_TAIL_LINES")"
    fi
}

# Prints the skip notice. It names every row that compiled nothing, and it names
# the probes that read those builds, because a reader who counts the passes
# alone reads a skipped row as a green row.
announce_the_skipped_builds() {
    local row
    printf '\n!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\n'
    printf '!!!!  %s IS SET. NO TEST IN THIS RUN COMPILED FIRMWARE.\n' \
        "$SKIP_BUILD_TESTS_NAME"
    for row in "${BUILD_ROWS[@]}"; do
        split_build_row "$row"
        printf '!!!!  SKIPPED BUILD: make %s\n' \
            "$(build_row_label "$ROW_TARGET" "$ROW_ARGUMENTS")"
    done
    printf '!!!!  SKIPPED PROBE: the macros of make %s\n' \
        "$(build_row_label "$RP2040_BUILD_TARGET" "$RP2040_BUILD_ARGUMENTS")"
    printf '!!!!  Unset %s to compile these builds.\n' "$SKIP_BUILD_TESTS_NAME"
    printf '!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!\n\n'
}

test_every_build_row_compiles() {
    local row
    if [ -n "${SKIP_BUILD_TESTS:-}" ]; then
        announce_the_skipped_builds
        return
    fi
    for row in "${BUILD_ROWS[@]}"; do
        split_build_row "$row"
        compile_build_row "$ROW_TARGET" "$ROW_ARGUMENTS" "$ROW_NOTE"
    done
}

# --- The macro probes -------------------------------------------------------
#
# A build row proves that the firmware compiles. It proves nothing about the
# macros that the compiler read, and a macro decides which code the build takes.
# A grep of one config.h proves nothing either, because a macro reaches the
# compiler through five config files, a converter, and the command line.
#
# Thus a probe asks the compiler. Each build writes its flags to
# `.build/obj_<target>/cflags.txt`, and that file holds every -I path and every
# -D of the build. GCC reads such a file through `@`, and it reads the quotes
# and the backslashes of it exactly as the shell of `make` reads them. A
# translation unit that takes those flags therefore sees the macros that the
# firmware sources see, and an #error inside it reports the macro state. The
# exit code of the compiler carries the answer.
#
# A probe needs the flag file of a finished build, so the probes run after the
# build rows, and SKIP_BUILD_TESTS leaves them out with those rows. The notice
# above names them.

# The compiler that reads the flags of the RP2040 build. Those flags name a
# Cortex-M0+, so no other compiler reads them.
PROBE_COMPILER='arm-none-eabi-gcc'

# Compiles a probe translation unit with the exact flags of a finished build.
# Give the make target, the extra arguments of that build, and the body of the
# probe. Sets PROBE_OUTPUT and PROBE_STATUS.
#
# The probe runs at the root of this repository, because the flags of the build
# name relative paths. It stops at -fsyntax-only, so it links nothing and it
# writes no object.
#
# It fails closed. A missing flag file, a missing toolchain, and a missing
# compiler each give a non-zero PROBE_STATUS with a reason, because a probe that
# runs nothing prints no failure, and a reader then reads that hole as a pass.
run_macro_probe() {
    local target="$1" arguments="$2" body="$3"
    local toolchain flags_file probe_dir
    PROBE_OUTPUT=''
    PROBE_STATUS=1

    toolchain="$(toolchain_path)"
    if [ -z "$toolchain" ]; then
        PROBE_OUTPUT="read no toolchain PATH from $SCRIPT_UNDER_TEST"
        return
    fi
    if ! PATH="$toolchain:$PATH" command -v "$PROBE_COMPILER" >/dev/null 2>&1; then
        PROBE_OUTPUT="$PROBE_COMPILER is not in [$toolchain] and not on PATH"
        return
    fi

    flags_file=".build/obj_$(build_firmware_base "$target" "$arguments")/cflags.txt"
    if [ ! -f "$TEST_DIR/$flags_file" ]; then
        PROBE_OUTPUT="the build of [$target $arguments] left no $flags_file"
        return
    fi

    probe_dir="$(mktemp -d "${TMPDIR:-/tmp}/build-my-keyboard-probe-$$-XXXXXXXX")"
    SANDBOXES+=("$probe_dir")
    printf '%s\n' "$body" > "$probe_dir/probe.c"

    PROBE_OUTPUT="$(
        cd "$TEST_DIR" &&
        PATH="$toolchain:$PATH" "$PROBE_COMPILER" "@$flags_file" \
            -fsyntax-only "$probe_dir/probe.c" 2>&1
    )"
    PROBE_STATUS=$?
}

# Asserts that the probe compiled. A failure reports what the compiler said,
# because the #error line of the probe carries the reason.
assert_probe_compiles() {
    if [ "$PROBE_STATUS" -eq 0 ]; then
        pass
    else
        fail "the probe did not compile:
$PROBE_OUTPUT"
    fi
}

# Asserts that the probe did not compile, and that the compiler named the text.
assert_probe_fails_with() {
    local expected_text="$1"
    if [ "$PROBE_STATUS" -eq 0 ]; then
        fail "wanted a non-zero exit from $PROBE_COMPILER, got 0"
    elif [[ "$PROBE_OUTPUT" != *"$expected_text"* ]]; then
        fail "wanted the compiler to name [$expected_text], got [$PROBE_OUTPUT]"
    else
        pass
    fi
}

# The two halves of a split keyboard must agree on which half talks to the host.
# A macro picks the road. With SPLIT_USB_DETECT,
# quantum/split_common/split_util.c:66-77 polls usb_connected_state() for up to
# SPLIT_USB_TIMEOUT. Without it, lines 78-81 read the VBUS pin one time.
#
# platforms/chibios/chibios_config.h:20-21 defines SPLIT_USB_DETECT only when no
# USB_VBUS_PIN exists, and
# platforms/chibios/converters/promicro_to_rp2040_ce/converter.mk:10 adds
# -DUSB_VBUS_PIN=19U. Thus this converter alone moves the keyboard to the pin,
# and the pin answers correctly only if the board wires GPIO 19 to VBUS. The
# owner of this board does not know that wiring, and a floating pin gives a half
# that never becomes the master.
#
# The keymap config.h therefore defines SPLIT_USB_DETECT, and the build keeps
# the polling road that every build before this converter took. This probe reads
# that macro in the build, so it holds for either wiring of the board.
SPLIT_USB_DETECT_PROBE='#include "quantum.h"
#if !defined(SPLIT_USB_DETECT)
#    error "SPLIT_USB_DETECT is not defined, so this build reads the VBUS pin"
#endif'

# The text of a probe that no configuration compiles.
PROBE_MUTATION_TEXT='this probe must fail'

# A probe that must fail. run_macro_probe answers with the exit code of the
# compiler, and a helper that always answers zero leaves every probe green
# forever. This body holds an #error that no macro removes, so a green run of it
# reports a broken helper.
ALWAYS_FAILING_PROBE="$(printf '#include "quantum.h"\n#error "%s"\n' \
    "$PROBE_MUTATION_TEXT")"

test_the_rp2040_build_detects_usb_by_polling() {
    if [ -n "${SKIP_BUILD_TESTS:-}" ]; then
        return
    fi

    start_test "the RP2040 Corne build polls for USB, and reads no VBUS pin"
    run_macro_probe "$RP2040_BUILD_TARGET" "$RP2040_BUILD_ARGUMENTS" \
        "$SPLIT_USB_DETECT_PROBE"
    assert_probe_compiles

    start_test "the macro probe reports a probe that the compiler refuses"
    run_macro_probe "$RP2040_BUILD_TARGET" "$RP2040_BUILD_ARGUMENTS" \
        "$ALWAYS_FAILING_PROBE"
    assert_probe_fails_with "$PROBE_MUTATION_TEXT"
}

# --- The runner -------------------------------------------------------------

cleanup() {
    local sandbox
    for sandbox in "${SANDBOXES[@]:-}"; do
        [ -n "$sandbox" ] && rm -rf "$sandbox"
    done
}
trap cleanup EXIT

if [ ! -x "$SCRIPT_UNDER_TEST" ]; then
    printf 'FAIL  %s is not an executable file\n' "$SCRIPT_UNDER_TEST"
    exit 1
fi

test_left_side_picks_the_split_left_target
test_right_side_picks_the_split_right_target
test_a_split_handed_keyboard_needs_a_side
test_a_split_handed_keyboard_names_both_sides_in_the_message
test_a_single_file_keyboard_refuses_a_side
test_an_unknown_side_is_refused
test_the_converter_keyboard_still_builds
test_a_plain_keyboard_still_builds
test_an_unknown_keyboard_is_refused
test_no_argument_shows_the_usage
test_a_sided_build_keeps_the_file_under_a_sided_name
test_a_sided_dfu_util_build_keeps_the_bin_under_a_sided_name
test_a_sided_avr_build_keeps_one_file_for_both_halves
test_a_sided_uf2_build_with_no_firmware_stops
test_a_commented_define_is_not_a_definition
test_ee_hands_in_the_keymap_config_counts
test_ee_hands_in_a_keymap_above_the_keyboard_counts
test_a_keymap_json_keymap_counts
test_the_deepest_keymap_hides_the_keymaps_above_it
test_ee_hands_in_a_parent_directory_counts
test_ee_hands_in_a_post_config_counts
test_a_define_that_starts_with_ee_hands_does_not_count
test_a_define_that_ends_with_ee_hands_does_not_count
test_an_unrelated_define_does_not_count
test_a_missing_keyboard_directory_fails_closed
test_a_caterina_keyboard_flashes_with_avrdude
test_a_dfu_keyboard_flashes_with_dfu
test_a_uf2boot_keyboard_flashes_with_uf2
test_an_stm32_keyboard_flashes_with_dfu_util
test_a_wb32_keyboard_is_refused
test_an_unknown_bootloader_is_refused
test_a_silent_qmk_cli_stops_the_build
test_a_converted_keyboard_that_needs_a_side_takes_the_converter_bootloader
test_a_converted_sided_build_keeps_the_file_under_a_sided_name
test_a_converter_that_qmk_does_not_define_is_refused
test_a_deprecated_converter_follows_its_replacement
test_a_refusal_after_a_hop_names_the_converter_that_was_asked_for
test_converters_that_disagree_on_the_bootloader_are_refused
test_a_converter_bootloader_with_no_split_target_is_refused
test_an_unknown_keyboard_writes_its_error_to_stderr
test_an_unknown_side_writes_its_error_to_stderr
test_a_missing_side_writes_its_error_to_stderr
test_a_side_on_a_single_file_keyboard_writes_its_error_to_stderr
test_the_usage_goes_to_stderr
test_the_real_tree_rows_cover_every_mapped_keyboard
test_the_real_tree_gives_the_expected_answer
test_the_real_tree_sided_rows_cover_every_split_handed_keyboard
test_the_real_tree_gives_the_expected_sided_target
test_the_root_shell_scripts_pass_shellcheck
test_every_build_row_compiles
test_the_rp2040_build_detects_usb_by_polling

printf '\n%d passed, %d failed\n' "$PASS_COUNT" "$FAIL_COUNT"
[ "$FAIL_COUNT" -eq 0 ]
