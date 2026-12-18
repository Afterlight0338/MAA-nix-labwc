#!/usr/bin/env bash
# click.sh X Y : click at absolute X,Y (desktop pixels) inside the hidden labwc desktop
cd "$(dirname "$0")" || exit 1; read -r WL _ < labwc/sockets
WAYLAND_DISPLAY=$WL nix-shell -p wlrctl --run "wlrctl pointer move -9000 -9000; wlrctl pointer move $1 $2; sleep 0.2; wlrctl pointer click left" 2> >(grep -v "evaluation warning" >&2)
