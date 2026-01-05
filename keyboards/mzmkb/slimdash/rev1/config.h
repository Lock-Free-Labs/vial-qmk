<<<<<<<< HEAD:keyboards/gmmk/pro/rev1/ansi/keymaps/vial/config.h
/* Copyright 2021 Gigahawk
 * Modified 2021 by usrfriendly for vial-qmk
========
/* Copyright 2025 mizma (@mizma)
>>>>>>>> 0.30.0:keyboards/mzmkb/slimdash/rev1/config.h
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

<<<<<<<< HEAD:keyboards/gmmk/pro/rev1/ansi/keymaps/vial/config.h
#define DRIVER_1_LED_TOTAL 66
#define DRIVER_2_LED_TOTAL 32

//enable RGB Matrix Effects for Vial
#define RGB_MATRIX_FRAMEBUFFER_EFFECTS
#define RGB_MATRIX_KEYPRESSES

//Vial Keyboard UID
#define VIAL_KEYBOARD_UID {0x03, 0x75, 0x3D, 0xEC, 0x97, 0xC2, 0xE9, 0x9A}
#define VIAL_UNLOCK_COMBO_ROWS { 1, 10 }
#define VIAL_UNLOCK_COMBO_COLS { 3, 4 }
========
// Make it easier to enter the bootloader
#define RP2040_BOOTLOADER_DOUBLE_TAP_RESET
#define RP2040_BOOTLOADER_DOUBLE_TAP_RESET_TIMEOUT 1000U

// UART1, communication between the two halves
#define SERIAL_USART_FULL_DUPLEX // Enable full duplex operation mode
#define SERIAL_USART_TX_PIN GP17 // USART TX pin
#define SERIAL_USART_RX_PIN GP18 // USART RX pin
#define SERIAL_PIO_USE_PIO1      // Use PIO1 as PIO0 is used for WS2812 driver

>>>>>>>> 0.30.0:keyboards/mzmkb/slimdash/rev1/config.h
