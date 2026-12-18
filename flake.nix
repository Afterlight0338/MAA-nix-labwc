{
  description = "MaaCore (MAA PR #19455, MaaFw controller) built from source, plus MaaFramework control units";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      lib = pkgs.lib;

      rev = "d04172333a9d6c2fe0a89576eb8eae4874f37a12";

      # src/MaaUtils submodule, pinned to what `git submodule status` says for that rev
      maaUtils = pkgs.fetchFromGitHub {
        owner = "MaaXYZ"; repo = "MaaUtils";
        rev = "f093a19d07db89f2a03bf0ec50c2061a49758783";
        hash = "sha256-zu8KDAo+VuJ2O6UIAAjgn6PIEV2uQwfXWVDpzw/Oj54=";
      };

      maa-core = pkgs.maa-assistant-arknights.overrideAttrs (old: {
        pname = "maa-core";
        version = "6.0.0-maafw-${builtins.substring 0 7 rev}";
        src = pkgs.fetchFromGitHub {
          owner = "litwak913"; repo = "MaaAssistantArknights"; inherit rev;
          hash = "sha256-rvQzfyNi0jy1gcHvtjtO3+2AUrN9lkHlu/1nkuVCdOU=";
        };
        patches = (old.patches or [ ]) ++ [ ./patches/0001-pc-hover-before-press.patch ];
        # newer nixpkgs already ships use-system-dependencies.patch; just swap in the MaaUtils rev this PR pins
        postUnpack = ''
          mkdir -p "$sourceRoot/src/MaaUtils"
          cp -r --no-preserve=mode ${maaUtils}/. "$sourceRoot/src/MaaUtils/"
        '';
        cmakeFlags = (lib.filter (f: !(lib.hasInfix "INSTALL_FLATTEN" f || lib.hasInfix "WITH_RPATH_LIBRARY" f)) old.cmakeFlags)
          ++ [ (lib.cmakeBool "INSTALL_FLATTEN" true) (lib.cmakeBool "WITH_RPATH_LIBRARY" false) ];
        nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.patchelf ];
        # WITH_RPATH_LIBRARY wants to bundle libc++ (clang/MaaDeps only), so add the flat-dir rpath by hand
        postFixup = "patchelf --add-rpath '$ORIGIN' $out/libMaaCore.so";
        postInstall = "";  # flat layout: libMaaCore.so, Python/, resource/ side by side like app/
      });

      # MaaFramework v6.0.0 prebuilt control units. They are built against libc++ and MAA's libMaaUtils/OpenCV-world,
      # so ship those private copies (MaaUtils renamed so it cannot collide with the libstdc++ libMaaUtils of maa-core).
      maafw-control-units = pkgs.stdenv.mkDerivation {
        pname = "maafw-control-units";
        version = "6.0.0";
        src = pkgs.fetchurl {
          url = "https://github.com/MaaXYZ/MaaFramework/releases/download/v6.0.0/MAA-linux-x86_64-v6.0.0.zip";
          hash = "sha256-HTkBVqKwmFAwz6zMzo0sGLXei8MK1ZymAo3JZubMsGY=";
        };
        nativeBuildInputs = [ pkgs.unzip pkgs.autoPatchelfHook pkgs.patchelf ];
        buildInputs = [ pkgs.stdenv.cc.cc.lib pkgs.pipewire pkgs.libei pkgs.wayland pkgs.libxkbcommon pkgs.dbus ];
        sourceRoot = ".";
        dontConfigure = true; dontBuild = true;
        installPhase = ''
          mkdir -p $out
          cd bin
          cp -a $(ls libMaa*ControlUnit.so | grep -v "KWin\|IOS") libc++.so.1 libc++abi.so.1 libunwind.so.1 libopencv_world4.so.412 $out/
          cp -a libMaaUtils.so $out/libMaaUtilsFw.so
          chmod u+w $out/*
          patchelf --set-soname libMaaUtilsFw.so $out/libMaaUtilsFw.so
          for f in $out/libMaa*ControlUnit.so; do patchelf --replace-needed libMaaUtils.so libMaaUtilsFw.so $f; done
          patchelf --replace-needed libMaaUtils.so libMaaUtilsFw.so $out/libMaaUtilsFw.so 2>/dev/null || true
          addAutoPatchelfSearchPath $out
        '';
      };

      maa-app = pkgs.runCommand "maa-app" { } ''
        mkdir -p $out
        for d in ${maa-core} ${maafw-control-units}; do cp -rL --no-preserve=mode $d/. $out/; done  # copies, not symlinks, so $ORIGIN rpaths resolve
      '';
    in {
      packages.${system} = {
        inherit maa-core maafw-control-units;
        default = maa-app;
      };
      devShells.${system} = {
        default = import ./shell.nix { inherit pkgs; };
        gui = import ./gui/shell.nix { inherit pkgs; };
      };
    };
}
