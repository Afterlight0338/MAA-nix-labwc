#!/usr/bin/env bash
# Launch MaaUnified with ~/MAA-nix-labwc/app as the MaaCore dir (symlinked into out/).
# Connect config "MaaFw (Linux PC / labwc)"; set address to N/A. Socket: $MAA_WLR_SOCKET or $XDG_RUNTIME_DIR/wayland-maa.
set -e
G="$(cd "$(dirname "$0")" && pwd)"; APP="$HOME/MAA-nix-labwc/app"
for f in "$APP"/*; do
  n="$(basename "$f")"; [ "$n" = Python ] && continue
  [ -e "$G/out/$n" ] || ln -s "$f" "$G/out/$n"
done
cd "$G/out"
export MAA_EXTRA_RESOURCE="${MAA_EXTRA_RESOURCE:-$HOME/MAA-nix-labwc/overrides}"   # EN PC -pc templates (tools/gen_overrides.py)
exec nix-shell "$G/shell.nix" --run "exec dotnet MAAUnified.dll"
