#!/usr/bin/env bash
# Tests for build-my-keyboard.sh.
#
# Usage: ./test-build-my-keyboard.sh
#
# Each test runs the script inside a private sandbox. The sandbox holds a fake
# QMK tree and a fake `make` that records its arguments and runs no build. Thus
# a test proves which make target the script chooses, and it compiles nothing.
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
# the script under test, and an empty keyboard tree. A test that needs a
# `config.h` writes it itself, so every test states its own fixture.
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
        mkdir -p "$sandbox/tree/keyboards/${keyboard%%:*}/keymaps/${keyboard##*:}"
    done

    cat > "$sandbox/bin/make" <<'SHIM'
#!/usr/bin/env bash
printf '%s' "$*" > "$MAKE_ARGV_FILE"
if [ -n "${MAKE_ARTIFACT:-}" ]; then
    : > "$MAKE_ARTIFACT"
fi
SHIM
    chmod +x "$sandbox/bin/make"

    printf '%s' "$sandbox"
}

# Writes a config.h into the sandbox tree. Give the path below `keyboards/`.
write_config() {
    local sandbox="$1" relative_path="$2" body="$3"
    mkdir -p "$sandbox/tree/keyboards/$(dirname "$relative_path")"
    printf '%s\n' "$body" > "$sandbox/tree/keyboards/$relative_path"
}

# Runs the script in the sandbox. Sets OUTPUT, STATUS, and MAKE_ARGV.
# MAKE_ARGV stays empty when the script never reaches make.
run_in_sandbox() {
    local sandbox="$1"
    shift

    local argv_file="$sandbox/make-argv.txt"
    rm -f "$argv_file"

    OUTPUT="$(
        cd "$sandbox/tree" &&
        PATH="$sandbox/bin:$PATH" \
        MAKE_ARGV_FILE="$argv_file" \
        MAKE_ARTIFACT="${MAKE_ARTIFACT:-}" \
        ./build-my-keyboard.sh "$@" 2>&1
    )"
    STATUS=$?
    MAKE_ARGV="$(cat "$argv_file" 2>/dev/null || true)"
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

assert_file_exists() {
    local path="$1"
    if [ -f "$path" ]; then
        pass
    else
        fail "wanted the file [$path], and it does not exist"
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

# --- The tests against the real tree ----------------------------------------
#
# The sandbox tests prove the logic. These two prove that the logic reads the
# real keyboards, so a fixture that drifts from the tree cannot stay green.

test_the_real_totem_is_split_handed() {
    start_test "the real totem in this repository is split-handed"
    local sandbox
    sandbox="$(new_sandbox)"
    local argv_file="$sandbox/make-argv.txt"
    OUTPUT="$(
        cd "$TEST_DIR" &&
        PATH="$sandbox/bin:$PATH" MAKE_ARGV_FILE="$argv_file" \
        ./build-my-keyboard.sh totem 2>&1
    )"
    STATUS=$?
    MAKE_ARGV="$(cat "$argv_file" 2>/dev/null || true)"
    assert_refused "EE_HANDS"
}

test_the_real_lily58_is_not_split_handed() {
    start_test "the real lily58 in this repository takes one file"
    local sandbox
    sandbox="$(new_sandbox)"
    local argv_file="$sandbox/make-argv.txt"
    OUTPUT="$(
        cd "$TEST_DIR" &&
        PATH="$sandbox/bin:$PATH" MAKE_ARGV_FILE="$argv_file" \
        ./build-my-keyboard.sh lily58 2>&1
    )"
    STATUS=$?
    MAKE_ARGV="$(cat "$argv_file" 2>/dev/null || true)"
    assert_make_argv "lily58/r2g:vial"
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
test_a_commented_define_is_not_a_definition
test_ee_hands_in_the_keymap_config_counts
test_ee_hands_in_a_parent_directory_counts
test_ee_hands_in_a_post_config_counts
test_a_define_that_starts_with_ee_hands_does_not_count
test_a_define_that_ends_with_ee_hands_does_not_count
test_an_unrelated_define_does_not_count
test_a_missing_keyboard_directory_fails_closed
test_the_real_totem_is_split_handed
test_the_real_lily58_is_not_split_handed

printf '\n%d passed, %d failed\n' "$PASS_COUNT" "$FAIL_COUNT"
[ "$FAIL_COUNT" -eq 0 ]
