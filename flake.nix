{
  description = "Semantra with ai made nix flake";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      inherit (pkgs) lib;
      gstPluginPath = lib.makeSearchPathOutput "lib" "lib/gstreamer-1.0" (with pkgs.gst_all_1; [
        gstreamer
        gst-plugins-base
        gst-plugins-good
        gst-plugins-bad
        gst-libav
        pkgs.cargo-tauri.gst-plugin
      ]);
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
            --prefix GST_PLUGIN_SYSTEM_PATH_1_0 : "${gstPluginPath}"
            --prefix LD_LIBRARY_PATH : "${lib.makeLibraryPath [ pkgs.vulkan-loader ]}"
            --prefix PATH : "${lib.makeBinPath [ pkgs.xdg-utils ]}"
            --set-default WEBKIT_GST_DISABLE_GL_SINK 1
            --set-default WEBKIT_GST_DMABUF_SINK_DISABLED 1
            --prefix WEBKIT_GST_ALLOWED_URI_PROTOCOLS : asset
            # WebKit's dmabuf renderer breaks KWin's explicit sync (wp_linux_drm_syncobj):
            # "Error 71 (Protocol error) dispatching to Wayland display" right after the
            # window is mapped. Falls back to the shared-memory path, which works.
            --set-default WEBKIT_DISABLE_DMABUF_RENDERER 1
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
