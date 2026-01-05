<<<<<<<< HEAD:keyboards/s_ol/0xc_pad/keymaps/vial/config.h
/* Copyright 2022 s-ol
========
/* Copyright 2024 Colin Lam (Ploopy Corporation)
 * Copyright 2020 Christopher Courtney, aka Drashna Jael're  (@drashna) <drashna@live.com>
 * Copyright 2019 Sunjun Kim
>>>>>>>> 0.30.0:keyboards/ploopyco/trackball/rev1_007/config.h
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

<<<<<<<< HEAD:keyboards/s_ol/0xc_pad/keymaps/vial/config.h
#define VIAL_KEYBOARD_UID {0x08, 0xA8, 0xBE, 0x56, 0x11, 0xFB, 0xA6, 0x10}
#define DYNAMIC_KEYMAP_LAYER_COUNT 8
#define VIAL_UNLOCK_COMBO_ROWS {3, 3, 3}
#define VIAL_UNLOCK_COMBO_COLS {1, 2, 3}
========
#define UNUSABLE_PINS \
    { GP1, GP3, GP4, GP6, GP8, GP10, GP11, GP14, GP16, GP18, GP20, GP22, GP24, GP25, GP27, GP29 }

/* PMW3360 Settings */
#define PMW33XX_LIFTOFF_DISTANCE 0x00
#define PMW33XX_CS_PIN GP5
#define SPI_SCK_PIN GP2
#define SPI_MISO_PIN GP0
#define SPI_MOSI_PIN GP7

#define ENCODER_A_PINS { GP26 }
#define ENCODER_B_PINS { GP28 }
>>>>>>>> 0.30.0:keyboards/ploopyco/trackball/rev1_007/config.h
