#!/usr/bin/env bash
# Build MaaUnified (MAA's Avalonia GUI) with the MaaFw Linux connect preset (0001-maafw-linux.patch) into out/.
#   REF=<commit|branch> ./build.sh
set -e
cd "$(dirname "$0")"
REF=${REF:-1b64fb2}
[ -d MaaUnified/.git ] || git clone https://github.com/MaaAssistantArknights/MaaUnified.git MaaUnified
git -C MaaUnified fetch -q origin && git -C MaaUnified checkout -q -- . && git -C MaaUnified checkout -q "$REF"
git -C MaaUnified apply "$PWD/0001-maafw-linux.patch"
cd MaaUnified
nix-shell ../shell.nix --run "dotnet publish App/MAAUnified.App.csproj -c Release -r linux-x64 --self-contained false -o ../out" \
  2> >(grep -v "evaluation warning" >&2) | grep -E " error |-> .*out/"
