#!/usr/bin/env bash
# Point MaaUnified's config (out/config/avalonia.json, written on its first start) at the hidden labwc
# desktop and the EN client: English UI, MaaFw Linux connect preset, YoStarEN, no game launch over adb.
#   ./configure.sh [--run-directly]   (run-directly: start the task queue as soon as the GUI opens)
set -e
cd "$(dirname "$0")"
C=out/config/avalonia.json
[ -f "$C" ] || { echo "start ./run-gui.sh once first, then close it"; exit 1; }
RD=false; [ "$1" = --run-directly ] && RD=true
cp "$C" "$C.bak"
nix-shell -p jq --run "jq --argjson rd $RD '
  .GlobalValues[\"GUI.Localization\"] = \"en-us\"
  | .GlobalValues[\"Announcement.DoNotShowAnnouncement\"] = \"True\"
  | .Profiles.Default.Values.ConnectConfig = \"MaaFwLinux\"
  | .Profiles.Default.Values.ConnectAddress = \"N/A\"
  | .Profiles.Default.Values.ClientType = \"YoStarEN\"
  | .Profiles.Default.Values[\"Start.RunDirectly\"] = \$rd
  | .Profiles.Default.TaskQueue |= map(
      (if (.Type == \"Roguelike\" or .Type == \"Reclamation\") then .IsEnabled = false else . end)
      | (if .Params.client_type then .Params.client_type = \"YoStarEN\" else . end)
      | (if .Params.server then .Params.server = \"US\" else . end)
      | (if .Type == \"StartUp\" then .Params.start_game_enabled = false else . end))
' $C.bak > $C" 2> >(grep -v "evaluation warning" >&2)
echo "configured $C (backup: $C.bak)"
