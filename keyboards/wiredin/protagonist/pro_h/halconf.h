<<<<<<<< HEAD:keyboards/kmac_happy/kmac_happy.c
/* Copyright 2024 nlnjnj
========
/* Copyright 2024 Gondolindrim <gondolindrim@acheronproject.com>
>>>>>>>> 0.30.0:keyboards/wiredin/protagonist/pro_h/halconf.h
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
<<<<<<<< HEAD:keyboards/kmac_happy/kmac_happy.c
#include "quantum.h"

/* LED pin configuration
 * Caps Lock: Low B1
 */
void led_init_ports(void) {
    DDRB |= (1<<1); // OUT
}
========

#pragma once

#define HAL_USE_PWM TRUE
#define HAL_USE_PAL TRUE

#include_next <halconf.h>
>>>>>>>> 0.30.0:keyboards/wiredin/protagonist/pro_h/halconf.h
