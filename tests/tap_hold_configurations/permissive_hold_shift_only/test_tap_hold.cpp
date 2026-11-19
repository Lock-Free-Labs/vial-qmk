/* Tests for is_permissive_hold_key and permissive_hold_shift_only in
 * quantum/permissive_hold_shift_only.h.
 *
 * The wired Sofle defines PERMISSIVE_HOLD_SHIFT_ONLY. Then only a mod-tap
 * whose one modifier is Shift gets Permissive Hold. Thus a nested tap under F
 * or J gives Shift, so "why?" and a fast "!" work. A nested tap under A, S, D,
 * K, L, or ; types two letters when the key comes up before the tapping term.
 * Thus a fast "smile" never gives Alt+M. The wireless Sofle and the wireless
 * Corne have the same rule (issue timmattison/keyboards#35).
 */

#include "keyboard_report_util.hpp"
#include "keycode.h"
#include "test_common.hpp"
#include "action_tapping.h"
#include "test_fixture.hpp"
#include "test_keymap_key.hpp"
#include "permissive_hold_shift_only.h"

// The firmware calls permissive_hold_shift_only from get_permissive_hold in
// qmk_settings.c with the Vial switch. No test build compiles that file, so
// this stand-in calls the same function with the switch on.
bool get_permissive_hold(uint16_t keycode, keyrecord_t *record) {
    return permissive_hold_shift_only(true, keycode);
}

using testing::_;
using testing::InSequence;

class PermissiveHoldShiftOnly : public TestFixture {};

TEST_F(PermissiveHoldShiftOnly, only_a_shift_mod_tap_gets_permissive_hold) {
    // The Shift home row mods of the wired Sofle.
    EXPECT_TRUE(is_permissive_hold_key(LSFT_T(KC_F)));
    EXPECT_TRUE(is_permissive_hold_key(RSFT_T(KC_J)));

    // The other home row mods of the wired Sofle.
    EXPECT_FALSE(is_permissive_hold_key(LCTL_T(KC_A)));
    EXPECT_FALSE(is_permissive_hold_key(LALT_T(KC_S)));
    EXPECT_FALSE(is_permissive_hold_key(LGUI_T(KC_D)));
    EXPECT_FALSE(is_permissive_hold_key(RGUI_T(KC_K)));
    EXPECT_FALSE(is_permissive_hold_key(RALT_T(KC_L)));
    EXPECT_FALSE(is_permissive_hold_key(RCTL_T(KC_SCLN)));

    // A mod-tap with Shift and a second modifier is not a Shift key.
    EXPECT_FALSE(is_permissive_hold_key(MT(MOD_LCTL | MOD_LSFT, KC_A)));
    EXPECT_FALSE(is_permissive_hold_key(MT(MOD_RALT | MOD_RSFT, KC_L)));
}

TEST_F(PermissiveHoldShiftOnly, a_tap_hold_key_that_is_not_a_mod_tap_keeps_the_setting) {
    EXPECT_TRUE(is_permissive_hold_key(LT(1, KC_A)));
}

TEST_F(PermissiveHoldShiftOnly, the_vial_switch_gates_each_key) {
    // With the switch off, no key gets Permissive Hold, Shift included.
    EXPECT_FALSE(permissive_hold_shift_only(false, LSFT_T(KC_F)));
    EXPECT_FALSE(permissive_hold_shift_only(false, RSFT_T(KC_J)));
    EXPECT_FALSE(permissive_hold_shift_only(false, LALT_T(KC_S)));
    EXPECT_FALSE(permissive_hold_shift_only(false, LT(1, KC_A)));

    // With the switch on, the key rule decides.
    EXPECT_TRUE(permissive_hold_shift_only(true, LSFT_T(KC_F)));
    EXPECT_FALSE(permissive_hold_shift_only(true, LALT_T(KC_S)));
    EXPECT_TRUE(permissive_hold_shift_only(true, LT(1, KC_A)));
}

TEST_F(PermissiveHoldShiftOnly, nested_tap_under_shift_gives_shift) {
    TestDriver driver;
    InSequence s;
    auto       mod_tap_hold_key = KeymapKey(0, 1, 0, LSFT_T(KC_P));
    auto       regular_key      = KeymapKey(0, 2, 0, KC_A);

    set_keymap({mod_tap_hold_key, regular_key});

    /* Press mod-tap-hold key */
    EXPECT_NO_REPORT(driver);
    mod_tap_hold_key.press();
    run_one_scan_loop();
    VERIFY_AND_CLEAR(driver);

    /* Press regular key */
    EXPECT_NO_REPORT(driver);
    regular_key.press();
    run_one_scan_loop();
    VERIFY_AND_CLEAR(driver);

    /* Release regular key: Permissive Hold makes Shift */
    EXPECT_REPORT(driver, (KC_LEFT_SHIFT));
    EXPECT_REPORT(driver, (KC_LEFT_SHIFT, regular_key.report_code));
    EXPECT_REPORT(driver, (KC_LEFT_SHIFT));
    regular_key.release();
    run_one_scan_loop();
    VERIFY_AND_CLEAR(driver);

    /* Release mod-tap-hold key */
    EXPECT_EMPTY_REPORT(driver);
    mod_tap_hold_key.release();
    run_one_scan_loop();
    VERIFY_AND_CLEAR(driver);
}

TEST_F(PermissiveHoldShiftOnly, nested_tap_under_alt_types_two_letters) {
    TestDriver driver;
    InSequence s;
    auto       mod_tap_hold_key = KeymapKey(0, 1, 0, LALT_T(KC_S));
    auto       regular_key      = KeymapKey(0, 2, 0, KC_M);

    set_keymap({mod_tap_hold_key, regular_key});

    /* Press mod-tap-hold key */
    EXPECT_NO_REPORT(driver);
    mod_tap_hold_key.press();
    run_one_scan_loop();
    VERIFY_AND_CLEAR(driver);

    /* Press regular key */
    EXPECT_NO_REPORT(driver);
    regular_key.press();
    run_one_scan_loop();
    VERIFY_AND_CLEAR(driver);

    /* Release regular key: no Permissive Hold, so no decision yet */
    EXPECT_NO_REPORT(driver);
    regular_key.release();
    run_one_scan_loop();
    VERIFY_AND_CLEAR(driver);

    /* Release mod-tap-hold key before the tapping term: "sm", not Alt+M */
    EXPECT_REPORT(driver, (KC_S));
    EXPECT_REPORT(driver, (KC_S, KC_M));
    EXPECT_REPORT(driver, (KC_S));
    EXPECT_EMPTY_REPORT(driver);
    mod_tap_hold_key.release();
    run_one_scan_loop();
    VERIFY_AND_CLEAR(driver);
}
