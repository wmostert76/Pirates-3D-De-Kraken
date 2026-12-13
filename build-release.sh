#!/usr/bin/env bash
# Vereist Godot 4.7.2 met de bijbehorende exporttemplates en Python 3.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
out="$PWD/release"
mkdir -p "$out"
touch "$out/.gdignore"
stage=$(mktemp -d "$out/build.XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
base="Pirates-3D"
godot --headless --import
godot --headless -s tests/regression.gd
for platform in Linux Windows; do
    dest="$stage/$platform/$base"
    mkdir -p "$dest"
    exe=Pirates3D
    if [[ "$platform" == Windows ]]; then exe=Pirates3D.exe; fi
    godot --headless --export-release "$platform" "$dest/$exe"
    test -s "$dest/$exe"
    test -s "$dest/Pirates3D.pck"
    cp LEESMIJ.txt ui/OFL.txt packaging/GODOT-*.txt "$dest/"
    if [[ "$platform" == Linux ]]; then
        cp -p packaging/Start-Pirates.sh "$dest/"
        chmod +x "$dest/$exe"
        tar --owner=0 --group=0 --numeric-owner -C "$stage/Linux" -czf "$stage/$base-Linux-x86_64.tar.gz" "$base"
    else
        python3 -m zipfile -c "$stage/$base-Windows-x86_64.zip" "$dest"
    fi
done
(cd "$stage"; sha256sum "$base-Linux-x86_64.tar.gz" "$base-Windows-x86_64.zip" > SHA256SUMS.txt)
mv "$stage"/*.tar.gz "$stage"/*.zip "$stage"/SHA256SUMS.txt "$out/"
cat "$out/SHA256SUMS.txt"
