# Genshin Dialogue Autoskip - NixOS Support
{ python3Packages, stdenv, lib, libx11, libxext, gtk3, cairo, gobject-introspection, pipewire, gst_all_1 }:

python3Packages.buildPythonApplication {
  pname = "genshin-autoskip";
  version = "0.1.0";
  
  src = ./.;
  
  format = "pyproject";
  
  nativeBuildInputs = with python3Packages; [
    hatchling
  ];
  
  doCheck = true; # Tests are pure unit tests with mocks
  
  propagatedBuildInputs = with python3Packages; [
    python-xlib
    evdev
    pillow
    rich
    pygobject3
  ];
  
  buildInputs = [
    libx11
    libxext
    gtk3
    cairo
    gobject-introspection
    pipewire
    gst_all_1.gstreamer
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
  ];
  
  meta = with lib; {
    description = "Dialogue auto-skipper for Genshin Impact on Linux (Wine, XWayland or native Wayland)";
    homepage = "https://github.com/j-a-sunny/genshin-dialogue-autoskip-linux";
    changelog = "https://github.com/j-a-sunny/genshin-dialogue-autoskip-linux/releases";
    license = licenses.mit;
    platforms = platforms.linux;
    maintainers = [];
    mainProgram = "genshin-autoskip";
  };
}
