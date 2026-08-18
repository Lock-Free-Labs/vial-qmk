VIA_ENABLE          = yes
VIAL_ENABLE         = yes
# SERIAL_DRIVER takes no value here, and it must not.
#
# An AVR build holds the bitbang driver alone, and
# builddefs/common_features.mk:678 already picks it. An RP2040 build takes the
# vendor driver from its own converter, which sets it with ?= and thus wins
# nothing back from a value here.
#
# A value of "vendor" here reaches the AVR build too. The AVR build then asks
# for serial_protocol.c and serial_vendor.c, and both files live under
# platforms/chibios. The archive step then fails on a missing object file.
RGBLIGHT_ENABLE     = no
RGB_MATRIX_ENABLE   = yes # Can't have RGBLIGHT and RGB_MATRIX at the same time.
OLED_ENABLE         = yes
OLED_DRIVER         = ssd1306
EXTRAKEY_ENABLE     = yes
VIALRGB_ENABLE      = yes
DYNAMIC_MACRO_ENABLE = yes
