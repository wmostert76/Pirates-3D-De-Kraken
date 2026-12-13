#!/usr/bin/env bash
set -euo pipefail

map=$(dirname "$(realpath "$0")")

# Na een NixOS-wissel kan de geladen kernelmodule nog bij het opgestarte
# systeem horen. Kies alleen voor dit venster de bijbehorende bibliotheken.
versie=$(< /sys/module/nvidia/version)
driver=/run/opengl-driver
if [[ ! -r "$driver/lib/libGLX_nvidia.so.$versie" ]]; then
    smi=$(realpath /run/booted-system/sw/bin/nvidia-smi)
    while IFS= read -r pakket; do
        if [[ "$pakket" == *-nvidia-x11-"$versie" ]]; then
            driver=$pakket
            break
        fi
    done < <(nix-store -q --references "${smi%/bin/nvidia-smi}")
fi
if [[ ! -r "$driver/lib/libGLX_nvidia.so.$versie" ]]; then
    echo "De bibliotheken voor NVIDIA $versie zijn niet beschikbaar." >&2
    exit 1
fi
export LD_LIBRARY_PATH="$driver/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export __EGL_VENDOR_LIBRARY_FILENAMES="$driver/share/glvnd/egl_vendor.d/10_nvidia.json"
export VK_DRIVER_FILES="$driver/share/vulkan/icd.d/nvidia_icd.json"

cd "$map"
opts=(--rendering-method forward_plus --rendering-driver vulkan)
# KDE uses Wayland here. Keep the ability to request X11 for recordings.
if [[ $# -eq 0 ]]; then
    opts+=(--maximized)
    if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
        opts+=(--display-driver wayland)
    fi
fi
if [[ -f "$map/project.godot" ]]; then
    if [[ ! -d "$map/.godot/imported" ]]; then
        godot --headless --path "$map" --import
    fi
    exec nvidia-offload godot --path "$map" "${opts[@]}" "$@"
else
    exec nvidia-offload godot --main-pack "$map/Pirates3D.pck" "${opts[@]}" "$@"
fi
