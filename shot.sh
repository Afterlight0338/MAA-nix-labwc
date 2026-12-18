#!/usr/bin/env bash
# shot.sh OUT.png [scale] : screenshot the hidden labwc desktop
cd "$(dirname "$0")" || exit 1; read -r WL _ < labwc/sockets
WAYLAND_DISPLAY=$WL nix-shell -p grim --run "grim -s ${2:-0.5} '$1'" 2> >(grep -v "evaluation warning" >&2)
