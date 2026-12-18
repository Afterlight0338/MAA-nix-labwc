#!/usr/bin/env bash
# One command: hidden labwc desktop -> Arknights inside it -> MAA daily tasks (tasks.json).
# Extra args are task names to run only those, e.g. ./run.sh Infrast Award
cd "$(dirname "$0")" || exit 1
[ -f app/libMaaCore.so ] || { echo "no MaaCore build in app/, run ./build.sh"; exit 1; }
RUN=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}
mkdir -p logs
# scaled -pc templates for the EN PC client (tools/gen_overrides.py), rebuilt when the table or the build changes
if [ ! -f overrides/resource/tasks/pc-overrides.json ] || [ overrides.json -nt overrides/resource/tasks/pc-overrides.json ] || [ app/libMaaCore.so -nt overrides/resource/tasks/pc-overrides.json ]; then
  nix-shell -p "python3.withPackages(p: [p.opencv4])" --run "python3 -I tools/gen_overrides.py app overrides.json overrides" 2>&1 | grep -v "evaluation warning\|libpng warning" | cut -c1-120
fi
if [ ! -S "$RUN/wayland-maa" ]; then
  rm -f labwc/sockets; setsid ./nest.sh > logs/nest.log 2>&1 < /dev/null &
  for _ in $(seq 1 60); do [ -s labwc/sockets ] && [ -S "$RUN/wayland-maa" ] && break; sleep 1; done
fi
if ! pgrep -f 'Arknights.exe' > /dev/null; then
  setsid ./game.sh > logs/game.log 2>&1 < /dev/null &
  echo "waiting for Arknights to start..."
  sleep 60   # StartUp copes with the title/loading screens, it only needs a window to look at
fi
exec nix-shell shell.nix --run "python3 -I run.py $*" 2> >(grep -v "evaluation warning" >&2)
