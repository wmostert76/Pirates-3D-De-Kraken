#!/usr/bin/env bash
# Build the portable data pack. No download of export templates is necessary.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
mkdir -p release
touch release/.gdignore
godot --headless --import
godot --headless -s tests/regression.gd
godot --headless --export-pack Linux "$PWD/release/Pirates3D.pck"
cp -p start-nvidia.sh release/start-nvidia.sh
cp ui/OFL.txt release/OFL.txt
cp LEESMIJ.txt release/LEESMIJ.txt
(cd release && godot --headless --main-pack "$PWD/Pirates3D.pck" --quit-after 8)
# Bundle only the runtime data and instructions. The editor sources stay here.
tar --owner=0 --group=0 --numeric-owner -C release -czf release/Pirates-3D-Data.tar.gz Pirates3D.pck start-nvidia.sh LEESMIJ.txt OFL.txt
