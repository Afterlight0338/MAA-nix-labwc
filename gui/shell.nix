# Build + runtime env for MaaUnified (Avalonia) on NixOS
{ pkgs ? import <nixpkgs> {} }:
let libs = with pkgs; [ icu fontconfig freetype libGL libx11 libice libsm libxcursor libxrandr libxi
                        libxext libxtst libxt libxkbfile libxinerama libxkbcommon wayland zlib
                        stdenv.cc.cc.lib dbus libei pipewire vulkan-loader openssl ];
in pkgs.mkShell {
  packages = with pkgs; [ dotnet-sdk_10 ];
  LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath libs;
  DOTNET_ROOT = "${pkgs.dotnet-sdk_10}/share/dotnet";
  DOTNET_CLI_TELEMETRY_OPTOUT = "1";
  DOTNET_NOLOGO = "1";
}
