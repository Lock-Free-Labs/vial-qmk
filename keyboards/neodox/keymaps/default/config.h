/*
<<<<<<<< HEAD:keyboards/neodox/keymaps/default/config.h
Copyright 2023 Pastitas
========
Copyright 2024 zlabkeeb (zlabkeeb@gmail.com)
>>>>>>>> 0.30.0:keyboards/zlabkeeb/vrynboard/config.h

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 2 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program.  If not, see <http://www.gnu.org/licenses/>.
*/
#pragma once

<<<<<<<< HEAD:keyboards/neodox/keymaps/default/config.h
/* Use I2C or Serial, not both */
#define USE_SERIAL
// #define USE_I2C

/* Select hand configuration */
#define MASTER_LEFT
// #define MASTER_RIGHT
// #define EE_HANDS

#undef RGBLED_NUM
#define RGBLIGHT_ANIMATIONS
#define RGBLED_NUM 14
#define RGBLIGHT_HUE_STEP 8
#define RGBLIGHT_SAT_STEP 8
#define RGBLIGHT_VAL_STEP 8
========
#define OLED_TIMEOUT 180000
#define I2C1_SDA_PIN GP26
#define I2C1_SCL_PIN GP27
#define I2C_DRIVER I2CD1
#define DYNAMIC_KEYMAP_MACRO_COUNT 30
#define WEAR_LEVELING_BACKING_SIZE 16384
>>>>>>>> 0.30.0:keyboards/zlabkeeb/vrynboard/config.h
