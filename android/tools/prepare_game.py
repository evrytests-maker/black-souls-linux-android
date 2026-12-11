#!/usr/bin/env python3
"""Stage one local BLACK SOULS game as an offline Android asset bundle.

The bundle directory is deliberately gitignored. Game/RTP redistribution
rights stay with their owners; users supply their own legally obtained files.
"""

import argparse
import hashlib
import json
import os
from pathlib import Path
import shutil


def link_or_copy(source: Path, destination: Path) -> None:
    destination.parent.mkdir(parents=True, exist_ok=True)
    # Never copy over an existing hardlink: that would overwrite the original.
    if destination.exists():
        destination.unlink()
    try:
        os.link(source, destination)
    except OSError:
        shutil.copy2(source, destination)


def stage_tree(source: Path, destination: Path) -> None:
    if not source.is_dir():
        raise SystemExit(f"Directory not found: {source}")
    for path in sorted(source.rglob("*")):
        if path.is_file() and not path.is_symlink():
            link_or_copy(path, destination / path.relative_to(source))


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def main() -> None:
    root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--number", type=int, choices=(1, 2), default=1,
                        help="BLACK SOULS part (controls package id and save directory)")
    parser.add_argument("--game", type=Path, required=True,
                        help="Folder containing Game.ini, Data, Graphics and Audio")
    parser.add_argument("--rtp", type=Path, required=True,
                        help="RPGVXAce RTP folder")
    parser.add_argument("--patch", type=Path,
                        help="Optional patch folder overlaid on the staged game (BS2 movie fix)")
    parser.add_argument("--icon", type=Path,
                        help="Optional 256x256 PNG used as the app icon")
    args = parser.parse_args()

    number = args.number
    roman = "I" if number == 1 else "II"
    game = args.game.expanduser().resolve()
    rtp = args.rtp.expanduser().resolve()
    for name in ("Game.ini", "Data/Scripts.rvdata2"):
        if not (game / name).is_file():
            raise SystemExit(f"Not a BLACK SOULS game folder: missing {game / name}")

    assets = root / "app" / "src" / "main" / "assets"
    bundle = assets / "bundle"
    staged_game = bundle / "game"
    staged_rtp = bundle / "rtp"
    for generated in (staged_game, staged_rtp):
        if generated.exists():
            shutil.rmtree(generated)
    bundle.mkdir(parents=True, exist_ok=True)
    # Markers describe the previous bundle and must never become its inputs.
    for marker in (bundle / "version", bundle / "size"):
        marker.unlink(missing_ok=True)

    for name in ("Data", "Graphics", "Audio", "Movies"):
        if (game / name).is_dir():
            stage_tree(game / name, staged_game / name)
    if args.patch:
        stage_tree(args.patch.expanduser().resolve(), staged_game)
    link_or_copy(game / "Game.ini", staged_game / "Game.ini")
    stage_tree(rtp, staged_rtp)

    shared = root.parent / "shared"
    if not shared.is_dir():
        shared = root / "android"
    for name in ("controls_layer.rb", "save_dir.rb"):
        link_or_copy(shared / name, staged_game / "android" / name)

    config = {
        "rgssVersion": 3,
        "RTP": ["../rtp"],
        "fontSub": ["UmePlus Gothic>VL Gothic"],
        "anyAltToggleFS": False,
        "fullscreen": True,
        "dataPathOrg": "BlackSoulsCommunity",
        "dataPathApp": f"BlackSouls{number}",
        "postloadScript": ["android/save_dir.rb", "android/controls_layer.rb"],
    }
    (staged_game / "mkxp.json").write_text(
        json.dumps(config, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    (root / "game.properties").write_text(
        f"number={number}\nid=black-souls-{number}\ntitle=BLACK SOULS {roman}\n",
        encoding="utf-8",
    )

    build = root / "build"
    build.mkdir(exist_ok=True)
    files = sorted(p for p in bundle.rglob("*") if p.is_file())
    total = sum(p.stat().st_size for p in files)
    manifest_lines = []
    bundle_digest = hashlib.sha256()
    for path in files:
        relative = path.relative_to(bundle).as_posix()
        digest = sha256(path)
        manifest_lines.append(f"{digest}  {relative}\n")
        bundle_digest.update(relative.encode("utf-8") + b"\0" + digest.encode("ascii") + b"\n")
    manifest = build / f"bs{number}-input-manifest.sha256"
    manifest.write_text("".join(manifest_lines), encoding="utf-8")
    version = bundle_digest.hexdigest()
    (bundle / "version").write_text(version + "\n", encoding="ascii")
    (bundle / "size").write_text(str(total) + "\n", encoding="ascii")

    if args.icon:
        icon = args.icon.expanduser().resolve()
        if not icon.is_file():
            raise SystemExit(f"Icon not found: {icon}")
        for target in sorted((root / "app" / "src" / "main" / "res").glob("mipmap-*")):
            if not target.is_dir():
                continue
            for name in ("ic_launcher.png", "ic_launcher_foreground.png"):
                if (target / name).exists():
                    shutil.copy2(icon, target / name)

    print(f"Staged BLACK SOULS {roman}: {len(files)} files, {total} bytes")
    print(f"Bundle version: {version}")
    print(f"Input manifest: {manifest}")
    print("Game/RTP assets are local build inputs and must not be committed to Git.")


if __name__ == "__main__":
    main()
