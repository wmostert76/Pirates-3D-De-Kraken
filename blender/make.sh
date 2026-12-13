#!/usr/bin/env bash
# Regeneration replaces the matching .blend and models/*.glb files.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
if (($# == 0)); then set -- ships kraken islands props; fi
for name in "$@"; do
    case "$name" in
        ships|kraken|islands|props) ;;
        *) echo "Kies ships, kraken, islands of props." >&2; exit 2 ;;
    esac
    blender --background --factory-startup --threads 4 --python-exit-code 1 --python "$name.py"
done
