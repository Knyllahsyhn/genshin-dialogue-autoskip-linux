# Genshin Dialogue Autoskip (Linux)

Dialogue auto-skipper for Genshin Impact running under Wine, either through
XWayland or as a native Wayland client (Proton Wayland driver). Works with
Steam/HoYoPlay and Lutris setups.
Linux port of [1hubert/genshin-dialogue-autoskip](https://github.com/1hubert/genshin-dialogue-autoskip).

Reads checkpoint pixels from the Genshin window (X11 directly, or a PipeWire
stream through the ScreenCast portal under native Wayland) and presses
the interaction key (F) through a virtual uinput keyboard. When answer
options appear, the first option is confirmed automatically (can be turned
off, see Configuration). UI uses user-friendly rich terminal output.

## Requirements

### System Requirements

 - OS: Linux (tested on CachyOS w/ 7.3.6-3 kernel)
 - Display: Genshin running through XWayland, or natively on Wayland with
   xdg-desktop-portal (tested with KDE Plasma) and the GStreamer PipeWire
   plugin (`gst-plugin-pipewire`)
 - Privileges: user in `input` group

### Software Requirements

 - Python 3.11+
 - uv package manager
 - For building PyGObject: `gobject-introspection` and `cairo` (system packages)
 - Genshin Impact installed via Steam/Lutris (wine) and running


## Native Wayland (portal capture)

Under XWayland the window is read directly. If the game runs with the Wine
Wayland driver (Lutris: Graphics = wayland, or `PROTON_ENABLE_WAYLAND=1`),
X11 cannot see it. The skipper detects the game process in Wayland mode and
requests a screencast through the portal. A game started less than 10 s ago
gets the rest of that grace period first, so its window exists; the panel
shows a countdown meanwhile.

 - On first use the desktop shows a screen sharing dialog. Pick the Genshin
   window there. The dialog may open behind a fullscreen game (Alt+Tab).
 - The portal's restore token is stored in
   `~/.local/state/genshin-autoskip/portal-restore-token`; later sessions
   reuse it without a dialog. Delete the file to choose again.
 - The skipper registers with the portal as `io.github.knyllahsyhn.GenshinAutoskip`
   and writes a hidden desktop entry to
   `~/.local/share/applications/io.github.knyllahsyhn.GenshinAutoskip.desktop`,
   so the dialog names "Genshin Auto-Skip" as the requesting app.
 - Cancelling the dialog disables portal capture until the next start (the
   panel says so).
 - The stream is capped at 20 frames/s to keep the compositor's copy cost low.

## One-time setup (permissions)

```bash
# 1. Add your user to the input group (read hotkeys)
sudo usermod -aG input $USER

# 2. udev rule for /dev/uinput (create the virtual keyboard)
sudo tee /etc/udev/rules.d/99-uinput.rules <<'EOF'
KERNEL=="uinput", GROUP="input", MODE="0660", OPTIONS+="static_node=uinput"
EOF

# 3. Load the uinput module (now and on every boot)
sudo modprobe uinput
echo uinput | sudo tee /etc/modules-load.d/uinput.conf

# 4. Reload the rules
sudo udevadm control --reload-rules && sudo udevadm trigger

# 5. Log in again so the group membership takes effect!
```

## Installation

### NixOS / Nix (Flakes)

Add to your `flake.nix`:

```nix
{
  inputs.genshin-autoskip.url = "github:j-a-sunny/genshin-dialogue-autoskip-linux";
  outputs = { self, nixpkgs, genshin-autoskip, ... }: {
    # System-wide (NixOS configuration.nix)
    nixosConfigurations.yourhost = nixpkgs.lib.nixosSystem {
      modules = [
        ({ pkgs, ... }: {
          environment.systemPackages = [ genshin-autoskip.packages.x86_64-linux.default ];
          # Required for uinput access
          hardware.uinput.enable = true;
          users.users.youruser.extraGroups = [ "input" ];
        })
        genshin-autoskip.nixosModules.default
      ];
    };
    
    # Or with home-manager
    homeConfigurations.youruser = home-manager.lib.homeManagerConfiguration {
      modules = [
        ({ pkgs, ... }: {
          home.packages = [ genshin-autoskip.packages.x86_64-linux.default ];
        })
        genshin-autoskip.homeManagerModules.default
      ];
    };
  };
}
```

Or install imperatively:

```bash
# With nix profile (user)
nix profile install github:j-a-sunny/genshin-dialogue-autoskip-linux

# With nix-shell (temporary)
nix-shell -p genshin-autoskip --run "genshin-autoskip"

# Build locally from this repo
nix build .#genshin-autoskip
./result/bin/genshin-autoskip
```

### Development Shell

```bash
# Enter dev environment with all dependencies
nix develop

# Or with direnv (add to .envrc)
# use flake
```

### uv (pip-based, original method)

```bash
uv sync
```

## Configuration (optional)

All tunables live in a `.env` file next to the project root:

```bash
cp .env.example .env
```

| Key | Default | Meaning |
| --- | --- | --- |
| `NOTIFICATIONS` | `true` | Desktop notifications on start/pause/quit |
| `AUTO_CONFIRM` | `true` | Auto-confirm the first answer option; `false` waits for you |
| `PLAYING_ICON_COLOR` | `236,229,216` | RGB of the dialogue autoplay icon |
| `COLOR_TOLERANCE` | `10` | Allowed per-channel color deviation |
| `PATCH_RADIUS` | `3` | Half-size of the pixel box sampled per checkpoint (3 → 7x7) |
| `MATCH_FRACTION` | `0.34` | Fraction of the box that must match for a checkpoint to trigger |
| `TOGGLE_SOUND` | `""` (empty) | Path to a sound file to play on toggle (F8/F9). Played via `paplay`/`pw-play`/`play`. Set to empty to disable. |
| `TOGGLE_BELL` | `false` | Ring terminal bell on toggle (F8/F9). |
| `CHECKPOINT_*` | see `.env.example` | Checkpoint coordinates in 1080p reference space |

Every key is optional. Environment variables with the same names override
the file. Invalid values abort startup with a message naming the key.

## Usage

1. Start Genshin (windowed/borderless/fullscreen, 16:9 only for now).
2. **First run - calibration** (once, and again after Genshin updates that
   change the UI):
   - Bring the game into a dialogue scene (talk to an NPC).
   - `uv run python -m genshin_autoskip.calibrate`
   - Check the output: `playing_icon` must show `[OK]` while the dialogue
     is running. `calibration.png` marks the checkpoints with red circles.
   - Repeat with answer options visible: one of the `dialogue_icon_*`
     checkpoints must show `[OK]`.
   - If the colors are off, adjust `PLAYING_ICON_COLOR` / `CHECKPOINT_*`
     in your `.env` file (see Configuration above).
3. **Test run without key presses:**
   `uv run genshin-autoskip --dry-run` → press F8, start a dialogue,
   the terminal must log "Would now: …".
4. **Live:** `uv run genshin-autoskip`
   - `F8` start, `F9` pause, `F12` quit.

## Notes

- Pixel bots formally violate the HoYoverse ToS - use at your own risk.
  The tool only reads screen pixels and sends key presses; it never touches
  game memory or game files.
- Roughly every 30 s there is a 4% chance of a "human-like break" (3-8 s) -
  intentional, not a bug.
- The tool only presses keys while the dialogue autoplay icon is visible;
  loading screens are guarded by a checkpoint pixel.

## TODO
- Support for ultrawide resolutions. 

## Development

```bash
uv run pytest          # unit tests (run without the game/X/uinput)
```

## Contributing

Bug reports and pull requests are welcome.

- **Open an issue first** for new features or larger changes, so the scope is
  clear before you start. Small fixes can go straight to a pull request.
- **One topic per pull request.** Please send unrelated changes separately.
- **Describe the change:** what it does, why, and how you tested it (desktop,
  X11 or Wayland, with or without the game).
- **Add tests** for changed behavior and run `uv run pytest`.
- **Open a draft while you are still working**, and mark it ready once it is
  complete and tested. Please avoid pushing new features during review.
- **AI-assisted changes are fine** if you have read, understood and tested them
  yourself.
- **Packaging** for distributions I don't use is maintained by the community.
  Links must point to this repository, and build output must not be committed.
- **Commit messages** follow [Conventional Commits](https://www.conventionalcommits.org),
  for example `fix(window): handle missing typelibs`.

## License
This project is licensed under the terms specified in the [LICENSE](LICENSE) file.
