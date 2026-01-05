/*
<<<<<<<< HEAD:keyboards/aeternus/omnibus/config.h
Copyright 2021 KnoblesseOblige
========
Copyright 2025 Tyson.Keebs
>>>>>>>> 0.30.0:keyboards/trnthsn/s6xtyfs/mcuconf.h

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

#pragma once

<<<<<<<< HEAD:keyboards/aeternus/omnibus/config.h
#define RGBLIGHT_LED_COUNT 22

#define LOCKING_SUPPORT_ENABLE
#define LOCKING_RESYNC_ENABLE
========
#include_next <mcuconf.h>

#undef STM32_SPI_USE_SPI2
#define STM32_SPI_USE_SPI2 TRUE
>>>>>>>> 0.30.0:keyboards/trnthsn/s6xtyfs/mcuconf.h
