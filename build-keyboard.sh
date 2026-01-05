#!/usr/bin/env bash
# Build script for QMK keyboards with proper toolchain PATH
# Usage: ./build-keyboard <keyboard> [keymap]
# Example: ./build-keyboard geigeigeist/totem vial

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Add QMK toolchains to PATH
export PATH="/opt/homebrew/opt/arm-none-eabi-gcc@8/bin:/opt/homebrew/opt/arm-none-eabi-binutils/bin:/opt/homebrew/opt/avr-gcc@8/bin:$PATH"

if [ -z "$1" ]; then
    echo "Usage: $0 <keyboard> [keymap]"
    echo "Example: $0 geigeigeist/totem vial"
    echo "         $0 crkbd/rev1 vial"
    exit 1
fi

KEYBOARD="$1"
KEYMAP="${2:-vial}"

cd "$SCRIPT_DIR"
make "${KEYBOARD}:${KEYMAP}"
