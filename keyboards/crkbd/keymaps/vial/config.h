/*
Copyright 2019 @foostan
Copyright 2020 Drashna Jaelre <@drashna>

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

// This keymap runs on an RP2040 Corne, and `./build-my-keyboard.sh crkbd left`
// builds it. A stock ATmega32U4 Pro Micro holds 28672 bytes, and this keymap
// takes 48094 bytes, so that board cannot run it.
//
// `promicro_rp2040` named this converter before, and QMK deprecated that name.
// It maps to `sparkfun_pm2040` now, which is a different board from this one.
//
//* qmk flash -kb crkbd/rev1 -km vial -e CONVERT_TO=rp2040_ce -bl uf2-split-left
//* qmk flash -kb crkbd/rev1 -km vial -e CONVERT_TO=rp2040_ce -bl uf2-split-right

#pragma once

#define VIAL_KEYBOARD_UID {0x3B, 0x6B, 0xA0, 0x29, 0x80, 0x56, 0xED, 0xD1}
#define VIAL_UNLOCK_COMBO_ROWS {0, 0}
#define VIAL_UNLOCK_COMBO_COLS {0, 1}

#undef DYNAMIC_KEYMAP_LAYER_COUNT
#define DYNAMIC_KEYMAP_LAYER_COUNT 6
#define TAPPING_TERM 180

// The ATmega32U4 holds 1024 bytes of EEPROM, and the Vial blocks fill it. Six
// layers take 576 bytes, and QMK settings, tap dance, combos, and key overrides
// take 280 more. The alternate repeat key adds a table of 48 bytes after those,
// and that table leaves the dynamic macros with 79 bytes. QMK asks for 100
// bytes there, and it stops the build with a static assertion below that floor.
//
// NO_ALT_REPEAT_KEY removes the table and keeps the plain repeat key. It also
// returns every Vial block to the address that it held before the
// update-qmk-2025 merge, so the settings in the EEPROM of the board stay valid.
//
// An RP2040 build emulates a larger EEPROM and holds the table with room to
// spare, so the guard keeps the alternate repeat key on that build.
#ifdef __AVR__
#    define NO_ALT_REPEAT_KEY
#endif

//#define USE_MATRIX_I2C
#ifdef KEYBOARD_crkbd_rev1_legacy
#    undef USE_I2C
#    define USE_SERIAL
#endif

/* Select hand configuration */

//#define MASTER_LEFT
// #define MASTER_RIGHT
// #define EE_HANDS
#define EE_HANDS
#define DOUBLE_TAP_SHIFT_TURNS_ON_CAPS_WORD

// The rp2040_ce converter adds -DUSB_VBUS_PIN=19U, and
// platforms/chibios/chibios_config.h then leaves SPLIT_USB_DETECT off. Without
// that macro, quantum/split_common/split_util.c reads GPIO 19 one time to find
// the master half. This owner does not know the wiring of GPIO 19 on this
// board. A floating pin gives a half that never becomes the master. This
// define keeps the poll of usb_connected_state(), which every build before this
// converter used.
#ifndef SPLIT_USB_DETECT
#    define SPLIT_USB_DETECT
#endif

// keyboards/crkbd/info.json sets "max_brightness": 120, and QMK writes that
// value into the generated info_config.h. That header comes before this file,
// so a plain #define here is a redefinition, and -Werror stops the build.
#undef RGB_MATRIX_MAXIMUM_BRIGHTNESS
#define RGB_MATRIX_MAXIMUM_BRIGHTNESS 175

#ifdef RGB_MATRIX_ENABLE
#    define RGB_MATRIX_LED_COUNT 54
#    define RGB_MATRIX_SPLIT \
        { 27, 27 }
#    define SPLIT_TRANSPORT_MIRROR

#   define ENABLE_RGB_MATRIX_ALPHAS_MODS
#   define ENABLE_RGB_MATRIX_GRADIENT_UP_DOWN
#   define ENABLE_RGB_MATRIX_GRADIENT_LEFT_RIGHT
#   define ENABLE_RGB_MATRIX_BREATHING
#   define ENABLE_RGB_MATRIX_BAND_SAT
#   define ENABLE_RGB_MATRIX_BAND_VAL
#   define ENABLE_RGB_MATRIX_BAND_SPIRAL_SAT
#   define ENABLE_RGB_MATRIX_BAND_SPIRAL_VAL
#   define ENABLE_RGB_MATRIX_CYCLE_ALL
#   define ENABLE_RGB_MATRIX_RAINBOW_MOVING_CHEVRON
#   define ENABLE_RGB_MATRIX_CYCLE_SPIRAL
#   define ENABLE_RGB_MATRIX_RAINDROPS
#   define ENABLE_RGB_MATRIX_HUE_BREATHING
#   define ENABLE_RGB_MATRIX_PIXEL_FRACTAL
#   define ENABLE_RGB_MATRIX_TYPING_HEATMAP
#   define ENABLE_RGB_MATRIX_SOLID_REACTIVE_SIMPLE
#   define ENABLE_RGB_MATRIX_SOLID_REACTIVE
#   define ENABLE_RGB_MATRIX_SOLID_REACTIVE_MULTINEXUS
#   define ENABLE_RGB_MATRIX_SPLASH
#   define ENABLE_RGB_MATRIX_SOLID_SPLASH
#   define RGB_MATRIX_RAINBOW_PINWHEELS
#   define RGB_MATRIX_FLOWER_BLOOMING
#   define RGB_MATRIX_SOLID_REACTIVE_NEXUS
#define ENABLE_RGB_MATRIX_CYCLE_OUT_IN
#define ENABLE_RGB_MATRIX_CYCLE_OUT_IN_DUAL
#define ENABLE_RGB_MATRIX_DUAL_BEACON
#define ENABLE_RGB_MATRIX_RAINBOW_BEACON
#define ENABLE_RGB_MATRIX_JELLYBEAN_RAINDROPS
#define ENABLE_RGB_MATRIX_HUE_PENDULUM
#define ENABLE_RGB_MATRIX_HUE_WAVE
#define ENABLE_RGB_MATRIX_PIXEL_FRACTAL
#define ENABLE_RGB_MATRIX_PIXEL_FLOW
#define ENABLE_RGB_MATRIX_PIXEL_RAIN
#define ENABLE_RGB_MATRIX_STARLIGHT
#define ENABLE_RGB_MATRIX_STARLIGHT_DUAL_HUE
#define ENABLE_RGB_MATRIX_STARLIGHT_DUAL_SAT
#define ENABLE_RGB_MATRIX_RIVERFLOW


#endif

//#define USE_SERIAL_PD2


#define OLED_FONT_H "keyboards/crkbd/lib/glcdfont.c"
