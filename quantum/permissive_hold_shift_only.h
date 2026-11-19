/* The keys that get Permissive Hold when PERMISSIVE_HOLD_SHIFT_ONLY is
 * defined.
 *
 * Vial holds one Permissive Hold switch (QMK Settings, Tap-Hold) for the
 * whole keyboard. A keymap that defines PERMISSIVE_HOLD_SHIFT_ONLY in its
 * config.h narrows that switch with permissive_hold_shift_only, which
 * get_permissive_hold in qmk_settings.c calls. Each other keyboard keeps the
 * switch for each key.
 *
 * The test tests/tap_hold_configurations/permissive_hold_shift_only calls the
 * same function, because no QMK test build compiles qmk_settings.c.
 */

#pragma once

#include <stdbool.h>
#include <stdint.h>
#include "keycodes.h"
#include "modifiers.h"
#include "quantum_keycodes.h"

/**
 * Say whether a tap-hold key gets Permissive Hold.
 *
 * A mod-tap gets it only when Shift, of either hand, is its one modifier.
 * Thus a nested tap under a Shift home row key gives Shift before the tapping
 * term. A nested tap under Control, Alt, or GUI types two letters when the
 * mod-tap comes up before the tapping term. Held past the tapping term, the
 * key gives its modifier. A mod-tap with Shift and a second modifier does not
 * get it. A tap-hold key that is not a mod-tap, such as a layer-tap, keeps the
 * setting.
 *
 * @param keycode The keycode of the tap-hold key, such as `LSFT_T(KC_F)`.
 * @return True when the key gets Permissive Hold.
 */
static inline bool is_permissive_hold_key(uint16_t keycode) {
    if (!IS_QK_MOD_TAP(keycode)) {
        return true;
    }
    uint8_t mods = QK_MOD_TAP_GET_MODS(keycode);
    return mods == MOD_LSFT || mods == MOD_RSFT;
}

/**
 * Say whether a tap-hold key gets Permissive Hold, with the Vial switch.
 *
 * With the switch off, no key gets Permissive Hold. With the switch on,
 * is_permissive_hold_key decides.
 *
 * @param setting The Permissive Hold switch of Vial.
 * @param keycode The keycode of the tap-hold key, such as `LSFT_T(KC_F)`.
 * @return True when the key gets Permissive Hold.
 */
static inline bool permissive_hold_shift_only(bool setting, uint16_t keycode) {
    return setting && is_permissive_hold_key(keycode);
}
