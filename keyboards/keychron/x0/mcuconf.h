<<<<<<<< HEAD:keyboards/cornia/mcuconf.h
/* Copyright 2024 Vaarai
========
/* Copyright 2020 QMK
>>>>>>>> 0.30.0:keyboards/keychron/x0/mcuconf.h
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

#include_next <mcuconf.h>

<<<<<<<< HEAD:keyboards/cornia/mcuconf.h
#undef RP_I2C_USE_I2C0
#define RP_I2C_USE_I2C0 FALSE

#undef RP_I2C_USE_I2C1
#define RP_I2C_USE_I2C1 TRUE
========
#undef STM32_PLLM_VALUE
#define STM32_PLLM_VALUE 8

#undef STM32_I2C_USE_I2C1
#define STM32_I2C_USE_I2C1 TRUE
>>>>>>>> 0.30.0:keyboards/keychron/x0/mcuconf.h
