#!/usr/bin/env bash
set -euo pipefail
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"

for script in linux/AppRun linux/common.sh linux/launcher.sh linux/install.sh \
    linux/uninstall.sh linux/build-appimage.sh tools/check-repository.sh; do
    bash -n "$script"
done
python3 -m py_compile android/tools/prepare_game.py
./tools/check-repository.sh
