#!/usr/bin/env bash
# Shared paths and helpers for the BLACK SOULS community launcher.
set -euo pipefail

BS_SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export APPDIR="${APPDIR:-$(CDPATH= cd -- "$BS_SCRIPT_DIR/../../.." && pwd)}"
BS_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/black-souls"
BS_ENGINE="$BS_DATA_HOME/BlackSouls-Community.AppImage"
BS_BIN_HOME="${XDG_BIN_HOME:-$HOME/.local/bin}"
BS_DESKTOP_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
BS_ICON_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/256x256/apps"

bs_die() {
    echo "black-souls: $*" >&2
    exit 1
}

bs_game_dir() {
    case "$1" in
        1) folder='Black Souls I' ;;
        2) folder='Black Souls II + 3 DLC' ;;
        *) bs_die "unknown game number: $1" ;;
    esac
    if [ -f "$APPDIR/$folder/Game.ini" ]; then
        printf '%s\n' "$APPDIR/$folder"
    else
        printf '%s\n' "$BS_DATA_HOME/$folder"
    fi
}

bs_game_folder() {
    case "$1" in
        1) printf '%s\n' 'Black Souls I' ;;
        2) printf '%s\n' 'Black Souls II + 3 DLC' ;;
        *) bs_die "unknown game number: $1" ;;
    esac
}

bs_game_title() {
    case "$1" in
        1) printf '%s\n' 'BLACK SOULS I' ;;
        2) printf '%s\n' 'BLACK SOULS II + 3 DLC' ;;
        *) bs_die "unknown game number: $1" ;;
    esac
}

bs_installed() {
    if [ -f "$APPDIR/Black Souls I/Game.ini" ] || [ -f "$APPDIR/Black Souls II + 3 DLC/Game.ini" ]; then
        return 0
    fi
    [ -f "$BS_DATA_HOME/source" ] && [ -x "$BS_ENGINE" ]
}
