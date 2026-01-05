<<<<<<<< HEAD:keyboards/keycult/keycult60/keycult60.c
/* Copyright 2025 Yiancar-Designs
========
/* Copyright 2024 Brian H (@Trojan_Pinata)
>>>>>>>> 0.30.0:keyboards/trojan_pinata/model_b/rev0/rev0.h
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
#include "quantum.h"

<<<<<<<< HEAD:keyboards/keycult/keycult60/keycult60.c
void led_init_ports(void) {
    // Set our LED pins as open drain outputs
    gpio_set_pin_output_open_drain(LED_CAPS_LOCK_PIN);
}
========
void oled_render_boot(bool bootloader);
>>>>>>>> 0.30.0:keyboards/trojan_pinata/model_b/rev0/rev0.h
