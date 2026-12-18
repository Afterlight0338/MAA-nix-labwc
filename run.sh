#!/usr/bin/env bash
# One command: hidden labwc desktop -> Arknights inside it -> MAA daily tasks (tasks.json), headless.
# Extra args are task names to run only those, e.g. ./run.sh Infrast Award
cd "$(dirname "$0")" || exit 1
./up.sh || exit 1
exec nix-shell shell.nix --run "python3 -I run.py $*" 2> >(grep -v "evaluation warning" >&2)
