#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

usage() {
    cat <<'EOF'
Usage: Black-Souls-Community.AppImage [command]

  install [SOURCE]  Register game files and install menu entries (no copying)
  run 1|2          Run BLACK SOULS I or II directly
  menu             Install if needed, then show the game chooser (default)
  doctor           Check the engine and installed runtime
  version          Show build and source information
  uninstall        Remove launcher/runtime, keep saves
  help             Show this help

SOURCE must contain "Black Souls I" and/or "Black Souls II + 3 DLC",
plus mkxp-z/RTP/RPGVXAce (or RTP/RPGVXAce).
EOF
}

pick_source() {
    if command -v zenity >/dev/null 2>&1 && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
        zenity --file-selection --directory \
            --title='Выберите папку Black Souls с играми и RTP' || return 1
    else
        bs_die 'pass the source folder explicitly: install "/path/to/Black Souls"'
    fi
}

run_game() {
    local number="$1"
    shift || true
    local game
    game="$(bs_game_dir "$number")"
    [ -f "$game/Game.ini" ] || bs_die "game is not installed: $game (run install first)"
    [ -x "$APPDIR/usr/bin/mkxp-z" ] || bs_die "engine not found inside AppImage"

    export BS_SAVE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/black-souls-$number/saves"
    mkdir -p "$BS_SAVE_DIR"
    export RUBYLIB="$APPDIR/usr/share/black-souls/stdlib"
    export ANGLE_DEFAULT_PLATFORM="${ANGLE_DEFAULT_PLATFORM:-gl}"
    export SRCDIR="$game"
    cd "$game"
    exec "$APPDIR/usr/bin/mkxp-z" "$@"
}

doctor() {
    echo "APPDIR: $APPDIR"
    echo "Runtime: $BS_DATA_HOME"
    if [ -f "$APPDIR/usr/share/black-souls/BUILD_INFO" ]; then
        cat "$APPDIR/usr/share/black-souls/BUILD_INFO"
    fi
    [ -x "$APPDIR/usr/bin/mkxp-z" ] || bs_die 'engine binary is missing'
    if ldd "$APPDIR/usr/bin/mkxp-z" 2>&1 | grep -q 'not found'; then
        ldd "$APPDIR/usr/bin/mkxp-z" >&2
        bs_die 'engine has unresolved shared-library dependencies'
    fi
    echo 'Engine dependencies: OK'
    local number game
    for number in 1 2; do
        game="$(bs_game_dir "$number")"
        if [ -f "$game/Game.ini" ]; then
            [ -f "$game/Data/Scripts.rvdata2" ] || bs_die "missing scripts in $game"
            [ -f "$game/mkxp.json" ] || bs_die "missing config in $game"
            if [ ! -f "$BS_DATA_HOME/mkxp-z/controls_layer.rb" ] && [ ! -f "$APPDIR/mkxp-z/controls_layer.rb" ]; then
                bs_die 'controls layer is missing'
            fi
            echo "$(bs_game_title "$number"): OK"
        fi
    done
}

number=''
case "${1:-menu}" in
    install)
        source_path="${2:-}"
        if [ -z "$source_path" ] && [ ! -f "$APPDIR/Black Souls I/Game.ini" ] \
            && [ ! -f "$APPDIR/Black Souls II + 3 DLC/Game.ini" ]; then
            source_path="$(pick_source)" || exit 1
        fi
        exec "$APPDIR/usr/share/black-souls/install.sh" "$source_path"
        ;;
    run)
        number="${2:-}"
        shift 2 || bs_die 'usage: run 1|2'
        run_game "$number" "$@"
        ;;
    menu)
        if ! bs_installed; then
            source_path="$(pick_source)" || exit 1
            "$APPDIR/usr/share/black-souls/install.sh" "$source_path"
        fi
        titles=()
        numbers=()
        for number in 1 2; do
            if [ -f "$(bs_game_dir "$number")/Game.ini" ]; then
                titles+=("$(bs_game_title "$number")")
                numbers+=("$number")
            fi
        done
        [ "${#titles[@]}" -gt 0 ] || bs_die 'no installed games found'
        if [ "${#titles[@]}" -eq 1 ]; then
            run_game "${numbers[0]}"
        elif command -v zenity >/dev/null 2>&1 && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
            choice="$(zenity --list --title='BLACK SOULS' --text='Выберите игру' \
                --column='Игра' "${titles[@]}")" || exit 0
            for i in "${!titles[@]}"; do
                if [ "${titles[$i]}" = "$choice" ]; then
                    run_game "${numbers[$i]}"
                fi
            done
        else
            select choice in "${titles[@]}"; do
                [ -n "$choice" ] || continue
                for i in "${!titles[@]}"; do
                    if [ "${titles[$i]}" = "$choice" ]; then
                        run_game "${numbers[$i]}"
                    fi
                done
            done
        fi
        ;;
    doctor)
        doctor
        ;;
    version)
        cat "$APPDIR/usr/share/black-souls/BUILD_INFO"
        ;;
    uninstall)
        exec "$APPDIR/usr/share/black-souls/uninstall.sh" "${2:-}"
        ;;
    help|--help|-h)
        usage
        ;;
    *)
        usage >&2
        bs_die "unknown command: $1"
        ;;
esac
