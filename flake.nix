{
  description = "Semantra with ai made nix flake";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      inherit (pkgs) lib;
      semantra = pkgs.stdenv.mkDerivation (finalAttrs: {
        pname = "semantra";
        version = "0.3.0";

        src = pkgs.fetchurl {
          url = "https://github.com/freedmand/semantra/releases/download/v${finalAttrs.version}/Semantra-Linux-amd64.deb";
          hash = "sha256-fr59WKFEl8MMmiF04f5b7TG69dfz3/FDSEEwD2peUfc=";
        };

        nativeBuildInputs = with pkgs; [
          autoPatchelfHook
          dpkg
          wrapGAppsHook3
        ];

        buildInputs = with pkgs; [
          cairo
          dbus
          gdk-pixbuf
          glib
          gsettings-desktop-schemas
          gtk3
          libsoup_3
          stdenv.cc.cc.lib
          webkitgtk_4_1
        ];

        unpackPhase = ''
          runHook preUnpack
          dpkg-deb --extract "$src" .
          runHook postUnpack
        '';

        dontBuild = true;
        dontStrip = true;

        installPhase = ''
          runHook preInstall
          mkdir -p "$out/bin" "$out/libexec"
          mv usr/bin/Semantra "$out/bin/"
          mv usr/bin/ffmpeg "$out/libexec/"
          mv usr/lib usr/share "$out/"
          ln -s Semantra "$out/bin/semantra"
          runHook postInstall
        '';

        preFixup = ''
          gappsWrapperArgs+=(
            --set-default SEMANTRA_FFMPEG "$out/libexec/ffmpeg"
            --set-default SEMANTRA_ORT_EP cpu
            --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ pkgs.vulkan-loader ]}"
            --prefix PATH : "${lib.makeBinPath [ pkgs.xdg-utils ]}"
          )
        '';

        meta = {
          description = "Local semantic search for documents and media";
          homepage = "https://github.com/freedmand/semantra";
          mainProgram = "semantra";
          platforms = [ system ];
        };
      });
    in {
      packages.${system} = {
        inherit semantra;
        default = semantra;
      };
    };
}
