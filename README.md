# Genshin Dialogue Autoskip (Linux)

Dialogue auto-skipper for Genshin Impact running under Wine, either through
XWayland or as a native Wayland client (Proton Wayland driver). Works with
Steam/HoYoPlay and Lutris setups.
Linux port of [1hubert/genshin-dialogue-autoskip](https://github.com/1hubert/genshin-dialogue-autoskip).

## How it works
- Periodically reads the **top-left area of the Genshin window** with `Xlib` (X11 / XWayland) or the **PipeWire portal** (native Wayland) and pixel-diffs it against a known reference patch.
- When the **playing icon** appears (dialogue / choice UI), it presses a key to skip.
- Uses **human-like random timings** between presses and periodic short breaks to mimic a player.
- Uses **`/dev/uinput`** to inject keystrokes (no X11 required — works in Wayland).

## Requirements
- Linux + **Wine**, **Heroic**, **Lutris**, or **ProtonUp-Qt** running Genshin (or native).
- Genshin window **maximized or fullscreen** is easiest (the top-left anchor must be visible).
- **X11 / XWayland**: X11 access. **Native Wayland**: `pipewire`/`wireplumber` running.

## Install

### Nix (Flakes)
> **Community-maintained** — tested by contributors; not maintained by the project.
> Tested on **NixOS with niri** (Wayland compositor).

Use a Nix flake-based approach.

**Option A: Nix profile (recommended)**
```bash
# Install the package into your Nix profile
nix profile add .#genshin-autoskip

# Run directly (uses the installed profile)
genshin-autoskip --dry-run
```

**Option B: nix build / nix run (no profile)**
```bash
# Build the package (creates a `result` symlink)
nix build .#genshin-autoskip

# Run directly from the built store
nix run .#genshin-autoskip -- --dry-run
```

**Option C: Development shell**
```bash
# Enter a dev shell with all dependencies (X11, GStreamer, PipeWire, Python, etc.)
nix develop
```

The flake provides:
- **`packages.default`**: the `genshin-autoskip` Python application
- **`devShells.default`**: a development shell with all runtime dependencies (X11 libraries, GStreamer + PipeWire for Wayland portal capture, Python, testing tools)

### Manual / other distros

```bash
# 1) Install system packages (Debian/Ubuntu example)
#    - X11 for window capture (XWayland or X11 sessions), GStreamer + PipeWire for native Wayland
sudo apt install python3 python3-pip python3-gi libnotify-bin pipewire wireplumber

# 2) Install the Python dependencies
pip install python-xlib evdev pillow rich PyGObject

# 3) Run from this directory
python -m genshin_autoskip.main --dry-run
```

For **native Wayland**, the portal capture uses GStreamer + PipeWire. The Nix flake bundles all
necessary runtime libraries, so no manual setup is required. For manual installs, make sure
`pipewire` and `wireplumber` are running and the Python GStreamer bindings (`gi`/`Gst`) are available.

## Setup

### 1) Read `/dev/input` (hotkey + device discovery)
```bash
sudo usermod -aG input $USER      # log in again (or re-open terminal)
```

### 2) Write to `/dev/uinput` (key injection)

Add a udev rule so you don't need root:
```bash
sudo tee /etc/udev/rules.d/99-uinput.rules <<'EOF'
KERNEL=="uinput", MODE="0660", GROUP="input"
EOF
```

With **NixOS**, add to your system configuration instead:
```nix
hardware.uinput.enable = true;   # loads the uinput module
services.udev.packages = [
  (pkgs.udev.pkgs.udevMinimal.override { extraUdevRules = ''
    KERNEL=="uinput", MODE="0660", GROUP="input"
  ''; })
];
```

**Note:** On NixOS, `hardware.uinput.enable` assigns `/dev/uinput` to group `uinput` by default.
You'll need to be in **both** the `input` and `uinput` groups:
```bash
sudo usermod -aG input,uinput $USER   # log in again
```

Reload and apply:
```bash
sudo udevadm control --reload && sudo udevadm trigger
```

### 3) Desktop notifications (optional)
```bash
# notify-send must be available (Debian: libnotify-bin)
```

## Usage

```bash
python -m genshin_autoskip.main        # full run (injects keys via uinput)
python -m genshin_autoskip.main --dry-run   # detection only — logs what it WOULD press
```

Keys (global, works even when the game has focus):
| Key | Action |
|-----|--------|
| **F8** | Start / resume auto-skip |
| **F9** | Pause |
| **F12** | Quit |

**Workflow:** start Genshin, open a terminal, launch this, press **F8**, then switch to the game.

> Genshin's menu dialog: "Press F12 to exit" is a hint that a modifier key is being captured. F12 is used here for quit; it also happens to dismiss some in-game UI, which is a side effect, not intentional.

### Configuration

Copy the config file and edit values:
```bash
cp -n ~/.config/genshin-autoskip/config.env.example ~/.config/genshin-autoskip/config.env
```

| Key | Env | Default | Meaning |
|-----|-----|---------|---------|
| `NOTIFICATIONS` | `GENSHIN_AUTOSKIP_NOTIFICATIONS` | `true` | Desktop notifications on start/pause |
| `AUTO_CONFIRM` | `GENSHIN_AUTOSKIP_AUTO_CONFIRM` | `true` | Also auto-confirm choice menus when a choice panel is detected |
| `PLAYING_ICON_COLOR` | `GENSHIN_AUTOSKIP_PLAYING_ICON_COLOR` | `236 229 216` | RGB of the small "playing" icon (white-ish) |
| `COLOR_TOLERANCE` | `GENSHIN_AUTOSKIP_COLOR_TOLERANCE` | `10` | Per-channel tolerance |
| `PATCH_RADIUS` | `GENSHIN_AUTOSKIP_PATCH_RADIUS` | `3` | Patch size for detection |
| `MATCH_FRACTION` | `GENSHIN_AUTOSKIP_MATCH_FRACTION` | `0.34` | Fraction of patch pixels that must match |
| `CHECKPOINT_TOP_LEFT` | `GENSHIN_AUTOSKIP_CHECKPOINT_TOP_LEFT` | `156 72` | Top-left corner of the reference patch |
| `CHECKPOINT_BOTTOM_RIGHT` | `GENSHIN_AUTOSKIP_CHECKPOINT_BOTTOM_RIGHT` | `204 104` | Bottom-right corner |

### Wayland

- **XWayland / Wine**: works the same as X11 — `Xlib` sees the window.
- **Native Wayland**: the portal (PipeWire) backend captures the screen. The first time, Genshin will trigger a system "screen sharing" dialog (or the portal is requested automatically after a short countdown); choose to share the **full screen** (or the Genshin window).

### ProtonUp-Qt / Wine prefix

If you run Genshin inside a Wine prefix via ProtonUp-Qt or Heroic:
- The **top-left patch** coordinates are for a maximized Genshin window (typical 1080p+). If you use a different resolution or windowed mode, the defaults may not match — recompute them (see `docs/recording.md` if present in your checkout).
- Hotkeys F8/F9/F12 must be captured **by the terminal process** (uinput), not by the Wine app — this tool uses a global uinput listener, so it works regardless of focus.

## Testing
```bash
uv run pytest   # or: python -m pytest tests/
```

## Troubleshooting
- **`No keyboard readable under /dev/input`** → add yourself to the `input` group and log out/in.
- **`/dev/uinput not writable`** → install the udev rule above (or run with `sudo`, not recommended).
- **`Window not found`** → make Genshin visible and **maximized**; ensure the terminal isn't covering the top-left patch. For Wayland, grant screen-sharing access in the portal.
- **Wine / Proton** → if detection is flaky, run with a **maximized** window and check `PLAYING_ICON_COLOR` against the actual icon in-game.

## Limitations
- Assumes the **top-left "playing" icon** (a small white/cream triangle/circle) at the default coordinates. If you change window size or resolution, re-tune `CHECKPOINT_TOP_LEFT` / `CHECKPOINT_BOTTOM_RIGHT`.
- Chooser panels: a second reference may be needed; the default also matches a "confirm" click on the choice screen — test carefully.
- Not affiliated with or endorsed by **miHoYo / HoYoverse / Genshin Impact**. Use at your own risk (ToS).

## License
MIT — see `LICENSE`.