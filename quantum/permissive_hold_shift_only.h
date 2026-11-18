/* The keys that get Permissive Hold when PERMISSIVE_HOLD_SHIFT_ONLY is
 * defined.
 *
 * Vial holds one Permissive Hold switch (QMK Settings, Tap-Hold) for the
 * whole keyboard. A keymap that defines PERMISSIVE_HOLD_SHIFT_ONLY in its
 * config.h narrows that switch with is_permissive_hold_key, through
 * get_permissive_hold in qmk_settings.c. Each other keyboard keeps the switch
 * for each key.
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
 * @param keycode The keycode of the tap-hold key, such as `LSFT_T(KC_F)`.
 * @return True when the key gets Permissive Hold.
 */
static inline bool is_permissive_hold_key(uint16_t keycode) {
    (void)keycode;
    return true;
}
