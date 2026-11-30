{ config, lib, pkgs, ... }:

let
  cfg = config.services.genshin-autoskip;

  # Format a float to at most 3 decimal places, so the env var is a short,
  # stable string (lib.toString of a float can drift in length for e.g. 1/3).
  formatFloat = f: builtins.toString (builtins.floor (f * 1000 + 0.5) / 1000.0);
in
{
  options.services.genshin-autoskip = {
    enable = lib.mkEnableOption "genshin-autoskip (home-manager)";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.genshin-autoskip;
      description = "The genshin-autoskip package to use.";
    };

    notifications = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Desktop notifications on start/pause/quit";
    };

    autoConfirm = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Auto-confirm the first answer option; false waits for you";
    };

    playingIconColor = lib.mkOption {
      type = lib.types.str;
      default = "236,229,216";
      description = "RGB of the dialogue autoplay icon";
    };

    colorTolerance = lib.mkOption {
      type = lib.types.int;
      default = 10;
      description = "Allowed per-channel color deviation";
    };

    patchRadius = lib.mkOption {
      type = lib.types.int;
      default = 3;
      description = "Half-size of the pixel box sampled per checkpoint (3 → 7x7)";
    };

    matchFraction = lib.mkOption {
      type = lib.types.float;
      default = 0.34;
      description = "Fraction of the box that must match for a checkpoint to trigger";
    };

    toggleSound = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Path to a sound file to play on toggle (F8/F9). Supports any format playable by paplay/pw-play/play.";
    };

    toggleBell = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Ring terminal bell on toggle (F8/F9).";
    };

    checkpointPlayingIcon = lib.mkOption {
      type = lib.types.attrsOf lib.types.int;
      default = { x = 84; y = 46; };
      description = "Playing icon checkpoint coordinates";
    };

    checkpointDialogueIconLower = lib.mkOption {
      type = lib.types.attrsOf lib.types.int;
      default = { x = 1301; y = 808; };
      description = "Dialogue icon lower checkpoint coordinates";
    };

    checkpointDialogueIconHigher = lib.mkOption {
      type = lib.types.attrsOf lib.types.int;
      default = { x = 1301; y = 790; };
      description = "Dialogue icon higher checkpoint coordinates";
    };

    checkpointLoadingScreen = lib.mkOption {
      type = lib.types.attrsOf lib.types.int;
      default = { x = 1200; y = 700; };
      description = "Loading screen checkpoint coordinates";
    };
  };

  config = lib.mkIf cfg.enable {
    # Add to home-manager packages
    home.packages = [ cfg.package ];

    # Environment variables for the application
    home.sessionVariables = {
      NOTIFICATIONS = lib.toString cfg.notifications;
      AUTO_CONFIRM = lib.toString cfg.autoConfirm;
      PLAYING_ICON_COLOR = cfg.playingIconColor;
      COLOR_TOLERANCE = lib.toString cfg.colorTolerance;
      PATCH_RADIUS = lib.toString cfg.patchRadius;
      MATCH_FRACTION = formatFloat cfg.matchFraction;
      TOGGLE_SOUND = lib.optionalString (cfg.toggleSound != null) cfg.toggleSound;
      TOGGLE_BELL = lib.toString cfg.toggleBell;
      CHECKPOINT_PLAYING_ICON = "${lib.toString cfg.checkpointPlayingIcon.x},${lib.toString cfg.checkpointPlayingIcon.y}";
      CHECKPOINT_DIALOGUE_ICON_LOWER = "${lib.toString cfg.checkpointDialogueIconLower.x},${lib.toString cfg.checkpointDialogueIconLower.y}";
      CHECKPOINT_DIALOGUE_ICON_HIGHER = "${lib.toString cfg.checkpointDialogueIconHigher.x},${lib.toString cfg.checkpointDialogueIconHigher.y}";
      CHECKPOINT_LOADING_SCREEN = "${lib.toString cfg.checkpointLoadingScreen.x},${lib.toString cfg.checkpointLoadingScreen.y}";
    };

    # Optional: Create a user systemd service (for graphical sessions)
    systemd.user.services.genshin-autoskip = {
      description = "Genshin Impact Dialogue Auto-Skipper";
      after = [ "graphical-session.target" ];
      wants = [ "graphical-session.target" ];
      wantedBy = [ "default.target" ];
      enable = true;
      environment = {
        # Application config vars (copied from home.sessionVariables so the service sees them)
        NOTIFICATIONS = lib.toString cfg.notifications;
        AUTO_CONFIRM = lib.toString cfg.autoConfirm;
        PLAYING_ICON_COLOR = cfg.playingIconColor;
        COLOR_TOLERANCE = lib.toString cfg.colorTolerance;
        PATCH_RADIUS = lib.toString cfg.patchRadius;
        MATCH_FRACTION = formatFloat cfg.matchFraction;
        TOGGLE_SOUND = lib.optionalString (cfg.toggleSound != null) cfg.toggleSound;
        TOGGLE_BELL = lib.toString cfg.toggleBell;
        CHECKPOINT_PLAYING_ICON = "${lib.toString cfg.checkpointPlayingIcon.x},${lib.toString cfg.checkpointPlayingIcon.y}";
        CHECKPOINT_DIALOGUE_ICON_LOWER = "${lib.toString cfg.checkpointDialogueIconLower.x},${lib.toString cfg.checkpointDialogueIconLower.y}";
        CHECKPOINT_DIALOGUE_ICON_HIGHER = "${lib.toString cfg.checkpointDialogueIconHigher.x},${lib.toString cfg.checkpointDialogueIconHigher.y}";
        CHECKPOINT_LOADING_SCREEN = "${lib.toString cfg.checkpointLoadingScreen.x},${lib.toString cfg.checkpointLoadingScreen.y}";
        # Display / session environment
        # DISPLAY, WAYLAND_DISPLAY, XDG_RUNTIME_DIR are inherited from the graphical session
        # Python path for pygobject
        GI_TYPELIB_PATH = "${pkgs.gobject-introspection}/lib/girepository-1.0:${pkgs.gtk3}/lib/girepository-1.0:${pkgs.glib}/lib/girepository-1.0";
        GST_PLUGIN_PATH = "${pkgs.gst_all_1.gst-plugins-base}/lib/gstreamer-1.0:${pkgs.gst_all_1.gst-plugins-good}/lib/gstreamer-1.0:${pkgs.gst_all_1.gst-plugins-bad}/lib/gstreamer-1.0:${pkgs.gst_all_1.gst-plugins-ugly}/lib/gstreamer-1.0";
        LD_LIBRARY_PATH = "${pkgs.libx11}/lib:${pkgs.glib}/lib:${pkgs.gtk3}/lib:${pkgs.cairo}/lib:${pkgs.pipewire}/lib:${pkgs.gst_all_1.gstreamer}/lib:${pkgs.gst_all_1.gst-plugins-base}/lib";
      };
      serviceConfig = {
        ExecStart = "${cfg.package}/bin/genshin-autoskip";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };
  };
}