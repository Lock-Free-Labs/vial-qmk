/* Copyright 2025 @ Keychron (https://www.keychron.com)
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 2 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program.  If not, see <http://www.gnu.org/licenses/>.
 */

#pragma once

<<<<<<<< HEAD:keyboards/gmmk/gmmk2/p96/iso/keymaps/vial/config.h
#define VIAL_KEYBOARD_UID {0x6C, 0x21, 0xF2, 0xC5, 0x40, 0x85, 0xF7, 0x63}
#define VIAL_UNLOCK_COMBO_ROWS { 0, 13 }
#define VIAL_UNLOCK_COMBO_COLS { 0, 3 }
========
#define HAL_USE_I2C TRUE
>>>>>>>> 0.30.0:keyboards/keychron/c1_pro_v2/halconf.h

#include_next <halconf.h>
