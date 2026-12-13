{
  config,
  lib,
  ...
}:
# Config for hyprwhspr (global local speech-to-text), whose service and package
# come from hosts/common/features/hyprwhspr.nix. The service refuses to start
# without ~/.config/hyprwhspr/config.json, so it is declared here.
#
# `auto` recording mode: hold the key to talk and release to stop, or tap it to
# start and tap again to stop. Cohere Transcribe 2.0 Nano on CPU: the Nix
# package has no GPU backend for it, so every host uses the same model.
#
# One-time per host: `hyprwhspr model download` (~0.9 GB), then
# `systemctl --user restart hyprwhspr`. Log out and in once so the `input`
# group applies.
let
  cfg = config.custom.dictation;
in
{
  options.custom.dictation = {
    enable = lib.mkEnableOption "hyprwhspr dictation config";

    shortcut = lib.mkOption {
      type = lib.types.str;
      default = "SUPER+D";
      description = "hyprwhspr shortcut: hold to talk, tap to toggle.";
    };

    language = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Spoken language code (en, pt, ...), or null to detect. Detection is weaker on clips under four seconds.";
    };
  };

  config = lib.mkIf cfg.enable {
    xdg.configFile."hyprwhspr/config.json".text = builtins.toJSON (
      {
        primary_shortcut = cfg.shortcut;
        recording_mode = "auto";
        transcription_backend = "cohere-transcribe";
        cohere_transcribe_model = "2.0-nano";
        cohere_transcribe_device = "cpu";
      }
      // lib.optionalAttrs (cfg.language != null) { language = cfg.language; }
    );
  };
}
