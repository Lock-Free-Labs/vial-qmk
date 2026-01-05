/*
<<<<<<<< HEAD:keyboards/nachie/evelyn/keymaps/default/keymap.c
Copyright 2024 nachie
========
Copyright 2022 Bryan Ong
>>>>>>>> 0.30.0:keyboards/sneakbox/lilbae/keymaps/ansi_enter/keymap.c

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 2 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>.
*/
#include QMK_KEYBOARD_H

<<<<<<<< HEAD:keyboards/nachie/evelyn/keymaps/default/keymap.c
const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {

    /* QWERTY */
	LAYOUT(
		KC_Q, KC_W, KC_E, KC_R, KC_T, KC_Y, KC_U, KC_I, KC_O, KC_P, KC_BSPC,
		KC_A, KC_S, KC_D, KC_F, KC_G, KC_H, KC_J, KC_K, KC_L, KC_ENT,
		KC_Z, KC_X, KC_C, KC_V, KC_B, KC_B, KC_N, KC_M, KC_DOT, KC_LSFT, MO(1),
		KC_LCTL, KC_LGUI, KC_SPC, KC_SPC, KC_RGUI, MO(1))
========
// Defines names for use in layer keycodes and the keymap
enum layer_names {
    _BASE
};

const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [_BASE] = LAYOUT_ansi_enter(
              KC_BSLS,
              KC_ENT)
>>>>>>>> 0.30.0:keyboards/sneakbox/lilbae/keymaps/ansi_enter/keymap.c
};
