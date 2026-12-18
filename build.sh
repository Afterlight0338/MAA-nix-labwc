#!/usr/bin/env bash
# Build MaaCore with the Linux (wlroots) MaaFw controller from MAA PR #19455 into app/.
# Uses MAA's own prebuilt toolchain + deps (MaaDeps), so nothing but cmake/ninja/python comes from nixpkgs.
#   ./build.sh            clone/update the PR branch and build
#   REF=<branch> REPO=<url> ./build.sh   build something else (e.g. upstream dev-v2 once the PR is merged)
set -e
cd "$(dirname "$0")"
REPO=${REPO:-https://github.com/litwak913/MaaAssistantArknights.git}
REF=${REF:-maafw-controller}
MAAFW_TAG=${MAAFW_TAG:-}   # empty = the MaaFramework control units MAA pins
mkdir -p src
if [ -d src/maa/.git ]; then git -C src/maa fetch --depth 50 origin "$REF" && git -C src/maa checkout -q FETCH_HEAD
else git clone --depth 50 -b "$REF" "$REPO" src/maa; fi
git -C src/maa submodule update --init --depth 1 src/MaaUtils
git -C src/maa checkout -q -- . && for p in patches/*.patch; do git -C src/maa apply "/home/afterlight/MAA-nix-labwc/"; done
cd src/maa
nix-shell -p python3 cmake ninja --run "
  set -e
  [ -d src/MaaUtils/MaaDeps/vcpkg/installed/maa-x64-linux ] || python3 tools/maadeps-download.py
  python3 tools/maafw-control-unit-download.py --output-dir ../cu ${MAAFW_TAG:+--tag $MAAFW_TAG}
  # CMAKE_PREFIX_PATH=/ : nixpkgs cmake drops / from the system prefixes, so the MaaDeps find-root never re-roots
  cmake --preset linux-x64 -DCMAKE_PREFIX_PATH=/ -DINSTALL_RESOURCE=ON -DINSTALL_PYTHON=ON
  cmake --build build --config RelWithDebInfo -j\$(nproc)
  cmake --install build --config RelWithDebInfo --prefix ../../app
" 2> >(grep -v "evaluation warning" >&2)
rm -f ../../app/libMaa*ControlUnit.so; cp ../cu/libMaa*ControlUnit.so ../../app/
nix-shell -p "python3.withPackages(p: [p.opencv4])" --run "python3 -I ../../tools/gen_overrides.py ../../app ../../overrides.json ../../overrides" 2> >(grep -v "evaluation warning\\|libpng warning" >&2) | cut -c1-120
echo "built: $(git rev-parse --short HEAD) -> app/"
