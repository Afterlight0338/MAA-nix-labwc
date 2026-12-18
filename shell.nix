# Runtime env for the MaaCore build in app/ (prebuilt MaaDeps libs + MaaFramework control units)
{ pkgs ? import <nixpkgs> {} }:
pkgs.mkShell {
  packages = with pkgs; [ python3 ];
  LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath (with pkgs; [ stdenv.cc.cc.lib wayland libxkbcommon libei pipewire libGL vulkan-loader ]);
}
