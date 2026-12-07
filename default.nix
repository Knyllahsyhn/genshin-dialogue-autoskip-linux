# Genshin Dialogue Autoskip - Nix Package
{ python3Packages, stdenv, lib, libx11, libxext, gtk3, cairo, gobject-introspection, libnotify, pipewire, gst_all_1 }:

let
  gst = gst_all_1;
  gstPlugins = [ gst.gstreamer gst.gst-plugins-base gst.gst-plugins-good gst.gst-plugins-bad ];

  # GI_TYPELIB_PATH must point at the *out* output (lib/girepository-1.0),
  # not the bin output. lib.makeLibraryPath uses the out output.
  giTypelib = lib.concatStringsSep ":"
    (map (p: "${lib.makeLibraryPath [ p ]}/girepository-1.0")
      [ gst.gstreamer gst.gst-plugins-base gobject-introspection ]);

  gstPluginDir = lib.concatStringsSep ":"
    (map (p: "${lib.makeLibraryPath [ p ]}/gstreamer-1.0")
      [ gst.gstreamer gst.gst-plugins-base gst.gst-plugins-good gst.gst-plugins-bad pipewire ]);

  ldLib = lib.makeLibraryPath
    [ libx11 libxext gtk3 cairo gobject-introspection pipewire
      gst.gstreamer gst.gst-plugins-base gst.gst-plugins-good gst.gst-plugins-bad ];
in
python3Packages.buildPythonApplication {
  pname = "genshin-autoskip";
  version = "0.1.0";

  src = ./.;
  format = "pyproject";

  nativeBuildInputs = with python3Packages; [
    hatchling
    pytestCheckHook
  ];

  doCheck = true; # Tests are pure unit tests with mocks

  propagatedBuildInputs = with python3Packages; [
    python-xlib
    evdev
    pillow
    rich
    pygobject3
    libnotify
  ];

  buildInputs = [
    libx11
    libxext
    gtk3
    cairo
    gobject-introspection
    libnotify
    pipewire
    gst.gstreamer
    gst.gst-plugins-base
    gst.gst-plugins-good
    gst.gst-plugins-bad
  ];

  postInstall = ''
  # Avoid infinite self-exec: buildPythonApplication already wrapped the entry
  # point at $out/bin/genshin-autoskip. Move it aside and wrap the hidden copy.
  hidden="$out/bin/.genshin-autoskip-real"
  mv "$out/bin/genshin-autoskip" "$hidden"
  makeWrapper "$hidden" "$out/bin/genshin-autoskip" \
    --set GI_TYPELIB_PATH "${giTypelib}" \
    --set GST_PLUGIN_PATH "${gstPluginDir}" \
    --prefix LD_LIBRARY_PATH : "${ldLib}"
  chmod +x "$out/bin/genshin-autoskip"
  '';

  meta = with lib; {
    description = "Dialogue auto-skipper for Genshin Impact on Linux (Wine, XWayland or native Wayland)";
    homepage = "https://github.com/Knyllahsyhn/genshin-dialogue-autoskip-linux";
    changelog = "https://github.com/Knyllahsyhn/genshin-dialogue-autoskip-linux/releases";
    license = licenses.mit;
    platforms = platforms.linux;
    mainProgram = "genshin-autoskip";
  };
}