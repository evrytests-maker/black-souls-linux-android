#!/usr/bin/env bash
set -euo pipefail
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
# shellcheck source=../versions.env
source "$ROOT/versions.env"

: "${MKXP_Z_BINARY:?Set MKXP_Z_BINARY to the mkxp-z x86_64 executable}"
: "${MKXP_Z_STDLIB:?Set MKXP_Z_STDLIB to the mkxp-z stdlib directory}"
[ -x "$MKXP_Z_BINARY" ] || { echo "Not executable: $MKXP_Z_BINARY" >&2; exit 1; }
[ -d "$MKXP_Z_STDLIB" ] || { echo "Stdlib not found: $MKXP_Z_STDLIB" >&2; exit 1; }

WORK="$ROOT/build"
APPDIR="$WORK/AppDir"
DIST="$ROOT/dist"
TOOL="${APPIMAGETOOL:-$ROOT/.cache/appimagetool-x86_64.AppImage}"
RUNTIME="${APPIMAGE_RUNTIME:-$ROOT/.cache/runtime-x86_64}"
INCLUDE_GAME="${INCLUDE_GAME:-0}"
GAME="${GAME:-1}"
PAYLOAD_ROOT="${PAYLOAD_ROOT:-$ROOT/payload}"
VERSION="${VERSION:-$PORT_VERSION}"
if [ "$INCLUDE_GAME" = '1' ]; then
    case "$GAME" in
        1) GAME_LABEL='I' ;;
        2) GAME_LABEL='II' ;;
        *) echo 'GAME must be 1 or 2 for a complete AppImage' >&2; exit 1 ;;
    esac
    OUTPUT="${APPIMAGE_OUTPUT:-$DIST/Black-Souls-$GAME_LABEL-Complete-$VERSION-x86_64.AppImage}"
else
    OUTPUT="${APPIMAGE_OUTPUT:-$DIST/Black-Souls-Community-$VERSION-x86_64.AppImage}"
fi
mkdir -p "$ROOT/.cache" "$DIST"

if [ ! -x "$TOOL" ]; then
    echo 'Downloading the pinned appimagetool asset…'
    curl -fL --retry 5 --retry-delay 3 -H 'Accept: application/octet-stream' \
        "$APPIMAGETOOL_URL" -o "$TOOL"
    chmod +x "$TOOL"
fi
printf '%s  %s\n' "$APPIMAGETOOL_SHA256" "$TOOL" | sha256sum -c -
if [ ! -f "$RUNTIME" ]; then
    echo 'Downloading the pinned AppImage runtime…'
    curl -fL --retry 5 --retry-delay 3 -H 'Accept: application/octet-stream' \
        "$APPIMAGE_RUNTIME_URL" -o "$RUNTIME"
fi
printf '%s  %s\n' "$APPIMAGE_RUNTIME_SHA256" "$RUNTIME" | sha256sum -c -

rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/share/black-souls" \
    "$APPDIR/usr/share/metainfo" "$APPDIR/usr/share/applications" "$WORK"
cp "$MKXP_Z_BINARY" "$APPDIR/usr/bin/mkxp-z"
cp -a "$MKXP_Z_STDLIB" "$APPDIR/usr/share/black-souls/stdlib"

# Keep mkxp-z's optional preload wrappers next to the executable, as upstream.
if [ -n "${MKXP_Z_SCRIPTS:-}" ] && [ -d "$MKXP_Z_SCRIPTS" ]; then
    cp -a "$MKXP_Z_SCRIPTS" "$APPDIR/usr/bin/scripts"
fi

for script in AppRun common.sh launcher.sh install.sh uninstall.sh; do
    cp "$ROOT/linux/$script" "$APPDIR/usr/share/black-souls/$script"
    chmod +x "$APPDIR/usr/share/black-souls/$script"
done
cp "$APPDIR/usr/share/black-souls/AppRun" "$APPDIR/AppRun"
chmod +x "$APPDIR/AppRun"
cp "$ROOT/shared/controls_layer.rb" "$APPDIR/usr/share/black-souls/controls_layer.rb"
cp "$ROOT/shared/save_dir.rb" "$APPDIR/usr/share/black-souls/save_dir.rb"
cp "$ROOT/linux/black-souls-1.png" "$APPDIR/black-souls-1.png"
cp "$ROOT/linux/black-souls-2.png" "$APPDIR/usr/share/black-souls/black-souls-2.png"
cp "$ROOT/linux/black-souls-1.png" "$APPDIR/usr/share/black-souls/black-souls-1.png"
cp "$ROOT/linux/MKXP-Z-LICENSE.txt" "$APPDIR/usr/share/black-souls/MKXP-Z-LICENSE.txt"
cp "$ROOT/LICENSE" "$APPDIR/usr/share/black-souls/LICENSE"

cat > "$APPDIR/com.community.blacksouls.launcher.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=BLACK SOULS Community Launcher
Comment=Native mkxp-z launcher and installer with community PC controls
Exec=black-souls
Icon=black-souls-1
Terminal=false
Categories=Game;RolePlaying;
EOF
cp "$APPDIR/com.community.blacksouls.launcher.desktop" \
    "$APPDIR/usr/share/applications/com.community.blacksouls.launcher.desktop"

cat > "$APPDIR/usr/share/metainfo/com.community.blacksouls.launcher.appdata.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<component type="desktop-application">
  <id>com.community.blacksouls.launcher</id>
  <name>BLACK SOULS Community Launcher</name>
  <summary>Native mkxp-z launcher and installer with community PC controls</summary>
  <metadata_license>CC0-1.0</metadata_license>
  <project_license>GPL-3.0-or-later</project_license>
  <launchable type="desktop-id">com.community.blacksouls.launcher.desktop</launchable>
  <url type="homepage">https://github.com/evrytests-maker/black-souls-linux-android</url>
  <developer id="com.community.blacksouls"><name>BLACK SOULS community contributors</name></developer>
  <content_rating type="oars-1.1"/>
  <description><p>Installs and runs a user-provided BLACK SOULS copy. No game or RTP assets are included.</p></description>
</component>
EOF

if [ "$INCLUDE_GAME" = '1' ]; then
    [ -d "$PAYLOAD_ROOT" ] || { echo "Payload not found: $PAYLOAD_ROOT" >&2; exit 1; }
    if [ -d "$PAYLOAD_ROOT/mkxp-z/RTP/RPGVXAce" ]; then
        RTP_SOURCE="$PAYLOAD_ROOT/mkxp-z/RTP/RPGVXAce"
    elif [ -d "$PAYLOAD_ROOT/RTP/RPGVXAce" ]; then
        RTP_SOURCE="$PAYLOAD_ROOT/RTP/RPGVXAce"
    else
        echo 'RPGVXAce RTP is missing from the payload' >&2
        exit 1
    fi
    mkdir -p "$APPDIR/mkxp-z/RTP"
    cp -aL --reflink=auto "$RTP_SOURCE" "$APPDIR/mkxp-z/RTP/RPGVXAce"
    cp "$ROOT/shared/controls_layer.rb" "$APPDIR/mkxp-z/controls_layer.rb"
    cp "$ROOT/shared/save_dir.rb" "$APPDIR/mkxp-z/save_dir.rb"
    if [ -d "$PAYLOAD_ROOT/mkxp-z/patches" ]; then
        cp -aL --reflink=auto "$PAYLOAD_ROOT/mkxp-z/patches" "$APPDIR/mkxp-z/patches"
    fi

    staged_games=0
    for number in "$GAME"; do
        if [ "$number" -eq 1 ]; then
            name='Black Souls I'
        else
            name='Black Souls II + 3 DLC'
        fi
        src="$PAYLOAD_ROOT/$name"
        [ -f "$src/Game.ini" ] || continue
        [ -f "$src/Data/Scripts.rvdata2" ] || { echo "Missing scripts: $src" >&2; exit 1; }
        staged_games=$((staged_games + 1))
        dst="$APPDIR/$name"
        mkdir -p "$dst"
        for part in Audio Bonus Data Graphics Movies 'Дополнительно'; do
            [ ! -e "$src/$part" ] || cp -aL --reflink=auto "$src/$part" "$dst/$part"
        done
        cp "$src/Game.ini" "$dst/Game.ini"
        for file in Hints.txt read_me.txt; do
            [ ! -f "$src/$file" ] || cp "$src/$file" "$dst/$file"
        done
        if [ "$number" -eq 2 ] && [ -d "$APPDIR/mkxp-z/patches/Black Souls II" ]; then
            patch_line='    "patches": ["../mkxp-z/patches/Black Souls II"],'
        else
            patch_line=''
        fi
        cat > "$dst/mkxp.json" <<EOF
{
    "rgssVersion": 3,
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
    done
    [ "$staged_games" -gt 0 ] || { echo "No BLACK SOULS games found in $PAYLOAD_ROOT" >&2; exit 1; }
    (
        cd "$APPDIR"
        find "$name" mkxp-z -type f -print0 | sort -z | xargs -0 sha256sum
    ) > "$OUTPUT.payload.sha256"
    PAYLOAD_MANIFEST_SHA="$(sha256sum "$OUTPUT.payload.sha256" | cut -d' ' -f1)"
    GAME_ASSETS='yes (local user-supplied build)'
else
    GAME_ASSETS='no'
    PAYLOAD_MANIFEST_SHA='not applicable'
fi

ENGINE_SHA="$(sha256sum "$APPDIR/usr/bin/mkxp-z" | cut -d' ' -f1)"
cat > "$APPDIR/usr/share/black-souls/BUILD_INFO" <<EOF
Port version: $VERSION
mkxp-z version: $MKXP_Z_VERSION
mkxp-z commit: $MKXP_Z_COMMIT
mkxp-z source: $MKXP_Z_REPOSITORY
Engine SHA-256: $ENGINE_SHA
appimagetool SHA-256: $APPIMAGETOOL_SHA256
AppImage runtime SHA-256: $APPIMAGE_RUNTIME_SHA256
Game/RTP assets included: $GAME_ASSETS
Game number (complete package): ${GAME:-installer}
Payload manifest SHA-256: $PAYLOAD_MANIFEST_SHA
EOF

# The public installer must not contain game data. Full local builds opt in
# explicitly with INCLUDE_GAME=1 and a user-provided PAYLOAD_ROOT.
if [ "$INCLUDE_GAME" != '1' ] && find "$APPDIR" -type f \( -name '*.rvdata2' -o -name '*.rvdata' -o -name '*.rxdata' -o -name '*.rgss3a' \) | grep -q .; then
    echo 'Refusing to package RPG Maker game data in the public AppImage' >&2
    exit 1
fi

export ARCH=x86_64
export VERSION
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$MKXP_Z_SOURCE_DATE_EPOCH}"
export APPIMAGE_EXTRACT_AND_RUN=1
"$TOOL" --runtime-file "$RUNTIME" "$APPDIR" "$OUTPUT"
chmod +x "$OUTPUT"
sha256sum "$OUTPUT" > "$OUTPUT.sha256"
mkdir -p "$DIST"
cp "$APPDIR/usr/share/black-souls/BUILD_INFO" "$DIST/BUILD_INFO"
cp "$APPDIR/usr/share/black-souls/BUILD_INFO" "$OUTPUT.build.info"
(
    cd "$DIST"
    find . -maxdepth 1 -type f \( -name '*.AppImage' -o -name '*.payload.sha256' \) \
        -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS
)
echo "Built: $OUTPUT"
