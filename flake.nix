{
  description = "Dialogue auto-skipper for Genshin Impact on Linux";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
        };

        # The package's python (3.14 in nixpkgs-unstable), matching the build
        python = pkgs.python3Packages.python;

        gst = [
          pkgs.gst_all_1.gstreamer
          pkgs.gst_all_1.gst-plugins-base
          pkgs.gst_all_1.gst-plugins-good
          pkgs.gst_all_1.gst-plugins-bad
        ];

        gstPluginPath = pkgs.lib.concatStringsSep ":"
          (map (p: "${pkgs.lib.makeLibraryPath [ p ]}/gstreamer-1.0")
            (gst ++ [ pkgs.pipewire ]));

        giTypelibPath = pkgs.lib.concatStringsSep ":"
          (map (p: "${pkgs.lib.makeLibraryPath [ p ]}/girepository-1.0")
            (gst ++ [ pkgs.gobject-introspection ]));

        ldLibPath = pkgs.lib.makeLibraryPath
          (gst ++ [ pkgs.pipewire pkgs.gobject-introspection
                    pkgs.libx11 pkgs.libxext pkgs.gtk3 pkgs.cairo ]);
      in
      {
        packages = {
          default = pkgs.genshin-autoskip;
          genshin-autoskip = pkgs.genshin-autoskip;
        };

        devShells.default = pkgs.mkShell {
          name = "genshin-autoskip-dev";

          # Same python as the package build (3.14), so `import evdev` works
          packages = [
            python
            pkgs.uv
            pkgs.python3Packages.pytest
            pkgs.genshin-autoskip
          ];

          shellHook = ''
            # Runtime environment for the native Wayland portal capture backend
            export GI_TYPELIB_PATH="${giTypelibPath}"
            export GST_PLUGIN_PATH="${gstPluginPath}"
            export LD_LIBRARY_PATH="${ldLibPath}"
            export PATH="$PWD:$PATH"
            echo "Genshin Autoskip dev environment ready!"
            echo ""
            echo "Available commands:"
            echo "  genshin-autoskip          - Run the auto-skipper (wrapped, has its own env)"
            echo "  uv run pytest              - Run tests"
            echo "  uv run genshin-autoskip --dry-run  - Test without key presses"
          '';
        };
      }
    ) // {
      overlays.default = final: prev: {
        genshin-autoskip = final.callPackage ./. { };
      };
    };
}