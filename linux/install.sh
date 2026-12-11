#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=common.sh
source "$SCRIPT_DIR/common.sh"

# A complete AppImage already contains the games. In this mode installation
# means copying the AppImage to a stable path and creating desktop entries.
if [ -f "$APPDIR/Black Souls I/Game.ini" ] || [ -f "$APPDIR/Black Souls II + 3 DLC/Game.ini" ]; then
    if [ -f "$APPDIR/Black Souls I/Game.ini" ]; then
        bundled_number=1
        BS_ENGINE="$BS_DATA_HOME/Black-Souls-I-Complete.AppImage"
    else
        bundled_number=2
        BS_ENGINE="$BS_DATA_HOME/Black-Souls-II-Complete.AppImage"
    fi
    if [ -n "${APPIMAGE:-}" ]; then
        current_engine="$(readlink -f -- "$APPIMAGE")"
    elif [ -n "${BLACK_SOULS_APPIMAGE:-}" ]; then
        current_engine="$(readlink -f -- "$BLACK_SOULS_APPIMAGE")"
    elif [ -x "$BS_ENGINE" ]; then
        current_engine="$BS_ENGINE"
    else
        bs_die 'run the installer from AppImage (or set BLACK_SOULS_APPIMAGE)'
    fi
    mkdir -p "$BS_DATA_HOME" "$BS_BIN_HOME" "$BS_DESKTOP_HOME" "$BS_ICON_HOME"
    if [ "$current_engine" != "$BS_ENGINE" ]; then
        cp --reflink=auto "$current_engine" "$BS_ENGINE"
    fi
    chmod +x "$BS_ENGINE"
    printf '%s\n' "bundled-$bundled_number" > "$BS_DATA_HOME/source"
    for number in "$bundled_number"; do
        [ -f "$APPDIR/$(bs_game_folder "$number")/Game.ini" ] || continue
        cp "$APPDIR/usr/share/black-souls/black-souls-$number.png" "$BS_ICON_HOME/black-souls-$number.png"
        title="$(bs_game_title "$number")"
        cat > "$BS_DESKTOP_HOME/black-souls-$number.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$title (Complete)
Comment=Complete native BLACK SOULS AppImage with community PC controls
Exec="$BS_ENGINE" run $number
Icon=black-souls-$number
Terminal=false
Categories=Game;RolePlaying;
Keywords=RPG;BLACK SOULS;mkxp-z;
EOF
        cat > "$BS_BIN_HOME/black-souls-$number" <<EOF
#!/bin/sh
exec "$BS_ENGINE" run $number "\$@"
EOF
        chmod +x "$BS_BIN_HOME/black-souls-$number"
    done
    ln -sfn "$BS_ENGINE" "$BS_BIN_HOME/black-souls"
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "$BS_DESKTOP_HOME" >/dev/null 2>&1 || true
    fi
    echo "Installed the complete AppImage launcher: $BS_ENGINE"
    echo 'Source game folders are not needed. Saves stay in ~/.local/share/black-souls-*/saves.'
    exit 0
fi

[ "$#" -eq 1 ] || bs_die 'usage: install.sh "/path/to/Black Souls"'
[ -d "$1" ] || bs_die "source folder not found: $1"
SOURCE="$(CDPATH= cd -- "$1" && pwd)"

if [ -d "$SOURCE/mkxp-z/RTP/RPGVXAce" ]; then
    RTP="$SOURCE/mkxp-z/RTP"
elif [ -d "$SOURCE/RTP/RPGVXAce" ]; then
    RTP="$SOURCE/RTP"
else
    bs_die 'RTP RPGVXAce not found (expected mkxp-z/RTP/RPGVXAce or RTP/RPGVXAce)'
fi

found=0
for number in 1 2; do
    name="$(bs_game_folder "$number")"
    if [ -f "$SOURCE/$name/Game.ini" ] && [ -f "$SOURCE/$name/Data/Scripts.rvdata2" ]; then
        found=$((found + 1))
    fi
done
[ "$found" -gt 0 ] || bs_die 'no BLACK SOULS game with Game.ini and Data/Scripts.rvdata2 was found'

mkdir -p "$BS_DATA_HOME/mkxp-z" "$BS_BIN_HOME" "$BS_DESKTOP_HOME" "$BS_ICON_HOME"
printf '%s\n' "$SOURCE" > "$BS_DATA_HOME/source"

# Only the runtime is generated. The source game folders remain untouched.
ln -sfn "$RTP" "$BS_DATA_HOME/mkxp-z/RTP"
if [ -d "$SOURCE/mkxp-z/patches" ]; then
    ln -sfn "$SOURCE/mkxp-z/patches" "$BS_DATA_HOME/mkxp-z/patches"
fi
cp "$APPDIR/usr/share/black-souls/controls_layer.rb" "$BS_DATA_HOME/mkxp-z/controls_layer.rb"
cp "$APPDIR/usr/share/black-souls/save_dir.rb" "$BS_DATA_HOME/mkxp-z/save_dir.rb"

for number in 1 2; do
    name="$(bs_game_folder "$number")"
    title="$(bs_game_title "$number")"
    src="$SOURCE/$name"
    [ -f "$src/Game.ini" ] || continue
    [ -f "$src/Data/Scripts.rvdata2" ] || continue
    dst="$BS_DATA_HOME/$name"
    rm -rf "$dst"
    mkdir -p "$dst"
    for part in Audio Bonus Data Graphics Movies System 'Дополнительно'; do
        [ ! -e "$src/$part" ] || ln -s "$src/$part" "$dst/$part"
    done
    for file in Game.ini Hints.txt read_me.txt; do
        [ ! -f "$src/$file" ] || ln -s "$src/$file" "$dst/$file"
    done
    if [ "$number" -eq 2 ] && [ -d "$BS_DATA_HOME/mkxp-z/patches/Black Souls II" ]; then
        patch_line='    "patches": ["../mkxp-z/patches/Black Souls II"],'
    else
        patch_line=''
    fi
    cat > "$dst/mkxp.json" <<EOF
{
    "rgssVersion": 3,
    "allowSymlinks": true,
    "RTP": ["../mkxp-z/RTP/RPGVXAce"],
$patch_line
    "fontSub": ["UmePlus Gothic>VL Gothic"],
    "anyAltToggleFS": true,
    "postloadScript": [
        "../mkxp-z/save_dir.rb",
        "../mkxp-z/controls_layer.rb"
    ]
}
EOF

    cp "$APPDIR/usr/share/black-souls/black-souls-$number.png" "$BS_ICON_HOME/black-souls-$number.png"
    cat > "$BS_DESKTOP_HOME/black-souls-$number.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=$title (Community)
Comment=Native BLACK SOULS via mkxp-z with the community controls layer
Exec="$BS_ENGINE" run $number
Icon=black-souls-$number
Terminal=false
Categories=Game;RolePlaying;
Keywords=RPG;BLACK SOULS;mkxp-z;
EOF
    cat > "$BS_BIN_HOME/black-souls-$number" <<EOF
#!/bin/sh
exec "$BS_ENGINE" run $number "\$@"
EOF
    chmod +x "$BS_BIN_HOME/black-souls-$number"
done

if [ -n "${APPIMAGE:-}" ]; then
    current_engine="$(readlink -f -- "$APPIMAGE")"
elif [ -n "${BLACK_SOULS_APPIMAGE:-}" ]; then
    current_engine="$(readlink -f -- "$BLACK_SOULS_APPIMAGE")"
elif [ -x "$BS_ENGINE" ]; then
    current_engine="$BS_ENGINE"
else
    bs_die 'run the installer from AppImage (or set BLACK_SOULS_APPIMAGE)'
fi
if [ "$current_engine" != "$BS_ENGINE" ]; then
    cp --reflink=auto "$current_engine" "$BS_ENGINE"
fi
chmod +x "$BS_ENGINE"
ln -sfn "$BS_ENGINE" "$BS_BIN_HOME/black-souls"

if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$BS_DESKTOP_HOME" >/dev/null 2>&1 || true
fi

echo "Installed $found game(s) without modifying $SOURCE"
echo "Launcher: $BS_BIN_HOME/black-souls"
echo 'Saves: ~/.local/share/black-souls-1/saves and ~/.local/share/black-souls-2/saves'
