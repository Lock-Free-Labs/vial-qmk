<<<<<<<< HEAD:keyboards/jlw/deskcheck/keymaps/vial/keymap.c
// Copyright 2023 sporkus
========
// Copyright 2025 Nick Brassel (@tzarc)
>>>>>>>> 0.30.0:keyboards/handwired/onekey/keymaps/community_module/keymap.c
// SPDX-License-Identifier: GPL-2.0-or-later
#include QMK_KEYBOARD_H

<<<<<<<< HEAD:keyboards/jlw/deskcheck/keymaps/vial/keymap.c

const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    [0] = LAYOUT(
         KC_6,   KC_9,   KC_6,   KC_9 
    )
========
const uint16_t PROGMEM keymaps[][MATRIX_ROWS][MATRIX_COLS] = {
    LAYOUT_ortho_1x1(CM_HELO)
>>>>>>>> 0.30.0:keyboards/handwired/onekey/keymaps/community_module/keymap.c
};

