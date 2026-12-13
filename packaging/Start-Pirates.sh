#!/usr/bin/env bash
# Start de meegeleverde speler vanuit de map met het uitgepakte spel.
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
if [[ ! -x ./Pirates3D || ! -r ./Pirates3D.pck ]]; then
    echo "Pak de volledige download uit. Laat Pirates3D en Pirates3D.pck bij elkaar." >&2
    exit 1
fi
launcher=()
if [[ -f /etc/NIXOS ]]; then
    if command -v nvidia-offload >/dev/null && [[ -r /sys/module/nvidia/version ]]; then
        launcher+=(nvidia-offload)
    fi
    if command -v steam-run >/dev/null; then
        launcher+=(steam-run)
    fi
fi
if [[ $# -eq 0 ]]; then
    set -- --maximized
    if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then set -- "$@" --display-driver wayland; fi
fi
exec "${launcher[@]}" "$PWD/Pirates3D" "$@"
