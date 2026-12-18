#!/usr/bin/env bash
# Stop the hidden desktop (and Arknights inside it).
cd "$(dirname "$0")" || exit 1
RUN=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
pkill -f "Arknights.exe"; pkill -f "labwc -C $PWD/labwc" && echo "stopped"
rm -f "$RUN/wayland-maa" labwc/sockets
