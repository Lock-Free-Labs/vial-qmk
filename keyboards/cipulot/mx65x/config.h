<<<<<<<< HEAD:keyboards/cipulot/ok_1/config.h
/* Copyright 2024 Cipulot
========
/* Copyright 2025 Cipulot
>>>>>>>> 0.30.0:keyboards/cipulot/mx65x/config.h
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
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

// PWM driver with direct memory access (DMA) support
<<<<<<<< HEAD:keyboards/cipulot/ok_1/config.h
#define WS2812_PWM_COMPLEMENTARY_OUTPUT
#define WS2812_PWM_DRIVER PWMD1
#define WS2812_PWM_CHANNEL 1
========
#define WS2812_PWM_DRIVER PWMD1
#define WS2812_PWM_CHANNEL 2
>>>>>>>> 0.30.0:keyboards/cipulot/mx65x/config.h
#define WS2812_PWM_PAL_MODE 2
#define WS2812_DMA_STREAM STM32_DMA1_STREAM5
#define WS2812_DMA_CHANNEL 6
