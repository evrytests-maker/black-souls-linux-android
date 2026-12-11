#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

if [ "${1:-}" = '--purge' ]; then
    rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/black-souls-1"
    rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/black-souls-2"
    echo 'Save directories removed.'
else
    echo 'Save directories are kept.'
fi

rm -rf "$BS_DATA_HOME/Black Souls I" "$BS_DATA_HOME/Black Souls II + 3 DLC"
rm -rf "$BS_DATA_HOME/mkxp-z"
rm -f "$BS_DATA_HOME/source" "$BS_ENGINE"
rm -f "$BS_DATA_HOME/Black-Souls-I-Complete.AppImage"
rm -f "$BS_DATA_HOME/Black-Souls-II-Complete.AppImage"
for number in 1 2; do
    rm -f "$BS_DESKTOP_HOME/black-souls-$number.desktop"
    rm -f "$BS_ICON_HOME/black-souls-$number.png"
    rm -f "$BS_BIN_HOME/black-souls-$number"
done
rm -f "$BS_BIN_HOME/black-souls"
rmdir "$BS_DATA_HOME" 2>/dev/null || true
if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$BS_DESKTOP_HOME" >/dev/null 2>&1 || true
fi
echo 'BLACK SOULS launcher and runtime removed. Source game folders were not changed.'
