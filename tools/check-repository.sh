#!/usr/bin/env bash
set -euo pipefail
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$ROOT"

if find payload -type f ! -name 'README.md' -print -quit | grep -q .; then
    echo 'payload/ contains local files; they must stay out of Git' >&2
fi
if git ls-files | grep -E '\.(rvdata2|rvdata|rxdata|rgss3a|apk|obb|jks|keystore)$' \
    | grep -v '^android/app/mkxpz-debug.jks$' | grep -q .; then
    echo 'Forbidden binary/game/signing files are tracked by Git' >&2
    exit 1
fi
if git ls-files | grep -E '(^|/)(bundle|build|dist|\.gradle)/' | grep -q .; then
    echo 'Generated build directories are tracked by Git' >&2
    exit 1
fi
if git ls-files | grep -E '^payload/.+' | grep -qv '^payload/README.md$'; then
    echo 'Only payload/README.md may be tracked in payload/' >&2
    exit 1
fi
echo 'Repository content checks: OK'
