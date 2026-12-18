# MAA-nix-labwc

Run [MaaAssistantArknights](https://github.com/MaaAssistantArknights/MaaAssistantArknights) (MAA) against the
**Arknights PC client** (Global/EN, Yostar) natively on Linux/NixOS. The game runs through Proton in its own hidden
headless [labwc](https://labwc.github.io/) desktop, so your screen, mouse and keyboard stay free while MAA plays.

Unofficial. Not affiliated with or endorsed by the MAA team, Hypergryph or Yostar. This repo ships scripts,
patches and generated-data tooling only. MAA itself is built from source.

## How it works

| piece | what |
|---|---|
| MaaCore | built from MAA PR [#19455](https://github.com/MaaAssistantArknights/MaaAssistantArknights/pull/19455) (MaaFw controller with MaaFramework's Linux control unit: wlroots screencopy + virtual pointer), plus `patches/` |
| desktop | `nest.sh`: headless labwc at 1920x1080 (16:9, never resized while running) |
| game | `game.sh`: `Arknights.exe` via `umu-run` + GE-Proton in your Steam shortcut's prefix, sound off |
| EN PC templates | `tools/gen_overrides.py`: the PC client draws most UI at 0.9x of MAA's (mobile-captured) EN templates; this builds a resource layer of scaled `-pc` templates and re-declared tasks (`overrides.json` holds the scales + a few hand task tweaks) |
| headless | `run.py` (MAA's Python binding) runs `tasks.json` |
| GUI | `gui/`: MaaUnified (MAA's Avalonia GUI) + a "MaaFw (Linux PC / labwc)" connect preset |

### Patches

- `patches/0001-pc-hover-before-press.patch`: on PC targets, move the pointer and wait 150 ms before pressing.
  Unity reads the cursor once per frame; a press sent with the move lands where the pointer was.
- `patches/0002-pc-template-alias.patch`: a matched `X-pc.png` is reported as `X.png` (code that keys on template
  names, like the infrast smileys, keeps working), and infrast skill icons fall back to their `-pc` copies.
- `gui/0001-maafw-linux.patch`: MaaUnified connect preset `MaaFwLinux`, loads the client pack from the right
  folder, and loads extra resource layers from `MAA_EXTRA_RESOURCE`.

### Wine pointer grab

A fullscreen Wine game clips the cursor, and Wine then only follows raw relative motion. The wlroots virtual
pointer sends absolute motion, so every click would be ignored. `game.sh` sets `GrabPointer=N` and
`GrabFullscreen=N` in the prefix (`user.reg`) before starting the game.

## Needs

- Nix (NixOS, or nix on another distro). Everything else comes from `nix-shell`.
- Arknights (Global) installed through the Yostar launcher, run once from a Steam non-Steam shortcut with
  GE-Proton, logged in.
- In game: home **theme = Daytime** (MAA's home templates are for it).

## Setup

```sh
./build.sh                       # MaaCore (PR #19455 + patches) -> app/, MaaFramework v6 control units, -pc layer
cp maa.conf.example maa.conf     # set AK_PREFIX (steamapps/compatdata/<shortcut id>) and PROTON
```

Use a concrete GE-Proton folder (e.g. `GE-Proton11-16-x86_64`), not the `Proton-GE Latest` alias: that one asks
for a runtime umu resolves to the arm64 Steam runtime.

Game updates: the client only updates through the Yostar launcher. Run the Steam shortcut once after a patch
(or start `Arknights_EN_Gamelauncher.exe` inside the hidden desktop and click Update with `click.sh`).

## Use

```sh
./run.sh                 # hidden desktop -> Arknights -> every task in tasks.json, headless
./run.sh Fight Award     # only these tasks
./gui.sh                 # same desktop + game, then the MAA GUI on your desktop
./stop.sh                # stop the game and the hidden desktop
./shot.sh out.png [0.5]  # screenshot the hidden desktop
./click.sh X Y           # click inside it (1920x1080 pixels)
```

GUI first time: `gui/build.sh`, start `./gui.sh` once and close it, `gui/configure.sh` (English UI, MaaFw Linux
preset, YostarEN, no game launch over adb), then `./gui.sh`.

## Tuning the template scales

`tools/fit.py app SCREEN.png TASK...` measures at which scale the game draws a task's templates on a 1280x720
screenshot (`grim -s 0.6667` of the 1080p desktop) and prints the `overrides.json` line to add.

## Status (2026-12-18, EN client 38.7.61)

| task | state |
|---|---|
| StartUp | works |
| Fight | works (last stage, series runs, sanity to 0); drop recognition fails (no penguin reports) |
| Recruit | works |
| Infrast | collects products, clues, drones; **shift swapping does not work** (skill icons score < 0.85) |
| Mall | works |
| Award | works (mail "Collect All" via OCR) |

## Nix

`flake.nix` (experimental): `nix build .#maa-core` builds MaaCore from source with nixpkgs deps,
`.#maafw-control-units` the MaaFramework v6 units, `.#default` a flat app dir. It mixes libc++ (control units)
and libstdc++ (core) and has not been run against the game yet, so `build.sh` stays the default.
`nix develop` / `nix develop .#gui` give the runtime and GUI build shells.

## License

AGPL-3.0, same as MAA.
