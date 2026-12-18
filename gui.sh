#!/usr/bin/env bash
# Hidden labwc desktop + Arknights, then the MAA GUI (MaaUnified) on your own desktop.
# First time: gui/build.sh, ./gui.sh once and close it, gui/configure.sh, ./gui.sh again.
cd "$(dirname "$0")" || exit 1
[ -f gui/out/MAAUnified.dll ] || { echo "no GUI build, run gui/build.sh"; exit 1; }
./up.sh || exit 1
exec gui/run-gui.sh
