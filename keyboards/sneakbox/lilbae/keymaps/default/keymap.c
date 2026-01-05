/*
<<<<<<<< HEAD:keyboards/flehrad/bigswitch/keymaps/vial/keymap.c
Copyright 2018 QMK Contributors
========
Copyright 2022 Bryan Ong
>>>>>>>> 0.30.0:keyboards/sneakbox/lilbae/keymaps/default/keymap.c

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
#define LOCK_OSX LSFT(LCTL(KC_KB_POWER))
#define SLEEP_OSX LALT(LGUI(KC_KB_POWER))

<<<<<<<< HEAD:keyboards/flehrad/bigswitch/keymaps/vial/keymap.c
const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {

LAYOUT(SLEEP_OSX),

========
// Defines names for use in layer keycodes and the keymap
enum layer_names {
    _BASE
};

const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [_BASE] = LAYOUT_bae(
              KC_ENT)
>>>>>>>> 0.30.0:keyboards/sneakbox/lilbae/keymaps/default/keymap.c
};
