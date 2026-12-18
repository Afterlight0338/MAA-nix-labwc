#!/usr/bin/env bash
# Run Arknights (Proton, same prefix as the Steam shortcut) inside the hidden labwc desktop.
# Never run while a Steam-launched session on that prefix is up (a 2nd wineserver breaks the prefix).
cd "$(dirname "$0")" || exit 1
. ./maa.conf
pgrep -f "$(basename "$PROTON")/files/.*/wineserver" >/dev/null && { echo "a Proton session is already running"; exit 1; }
[ -f labwc/sockets ] || { echo "start ./nest.sh first"; exit 1; }
read -r WL XD < labwc/sockets
# Wine clips the cursor for a fullscreen game and then follows only raw relative motion, so the
# wlroots virtual pointer (absolute motion) never reaches the game. Turn the grab off in this prefix.
REG="$AK_PREFIX/pfx/user.reg"
if ! grep -q '^"GrabPointer"="N"' "$REG"; then
  if grep -q '^\[Software\\\\Wine\\\\X11 Driver\]' "$REG"; then
    sed -i '/^\[Software\\\\Wine\\\\X11 Driver\]/{n;s/$/\n"GrabPointer"="N"\n"GrabFullscreen"="N"/}' "$REG"
  else
    printf '\n[Software\\\\Wine\\\\X11 Driver] 0\n"GrabPointer"="N"\n"GrabFullscreen"="N"\n' >> "$REG"
  fi
fi
export WAYLAND_DISPLAY=$WL DISPLAY=$XD GAMEID=umu-0 WINEPREFIX="$AK_PREFIX/pfx" STEAM_COMPAT_DATA_PATH="$AK_PREFIX" \
       PROTONPATH="$PROTON" PROTON_ENABLE_WAYLAND=0 \
       WINEDLLOVERRIDES="winepulse.drv=d;winealsa.drv=d"  # no sound in the hidden desktop
cd "$(dirname "$AK_EXE")" || exit 1
exec nix-shell -p umu-launcher --run "umu-run '$AK_EXE'" 2> >(grep -v "evaluation warning" >&2)
