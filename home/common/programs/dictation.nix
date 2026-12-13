{
  config,
  lib,
  pkgs,
  ...
}:
# Global speech-to-text, like Handy / Hammerspoon on macOS: one key does both
# hold-to-talk and press-to-toggle, transcribes locally with whisper.cpp, types
# the text into the focused window and copies it to the clipboard.
#
# Why not hyprwhspr (checked 2026-12): its Nix package is beta, whisper is
# CPU-only there (pywhispercpp), it drags in torch (4.8 GiB closure), and the
# model download and config.json are manual steps the service refuses to start
# without. This is the same idea in ~100 declarative lines: the model is a
# fetchurl, whisper-server keeps it loaded in a user service, and a small
# script records with pw-record and types with wtype (virtual-keyboard
# protocol, so no uinput group or ydotoold).
#
# One key, two behaviours (`dictate press` / `dictate release`):
#   - hold: recording runs while the key is down, transcribes on release.
#   - tap (released within 0.35s): recording keeps going; the next press stops
#     and transcribes.
let
  cfg = config.custom.dictation;

  # Models from ggerganov/whisper.cpp on Hugging Face.
  models = {
    "small-q5_1" = {
      file = "ggml-small-q5_1.bin";
      hash = "sha256-roXkqTXXpWe9EC/lWvwWu1lb22GOEbL8dZG8CBIEEbs=";
    };
    "large-v3-turbo-q8_0" = {
      file = "ggml-large-v3-turbo-q8_0.bin";
      hash = "sha256-MX62nBFnPJ3h4fDUWbJTmZgE7HGsTCPBfs9fviTiWaE=";
    };
  };

  modelFile = pkgs.fetchurl {
    url = "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/${models.${cfg.model}.file}";
    inherit (models.${cfg.model}) hash;
  };

  whisper = pkgs.whisper-cpp.override {
    cudaSupport = cfg.acceleration == "cuda";
    vulkanSupport = cfg.acceleration == "vulkan";
  };

  url = "http://127.0.0.1:${toString cfg.port}/inference";

  dictate = pkgs.writeShellApplication {
    name = "dictate";
    runtimeInputs = [
      pkgs.bc
      pkgs.coreutils
      pkgs.curl
      pkgs.libnotify
      pkgs.pipewire
      pkgs.wl-clipboard
      pkgs.wtype
    ];
    text = ''
      dir="''${XDG_RUNTIME_DIR:-/tmp}/dictate"
      mkdir -p "$dir"
      pidfile="$dir/pid"
      wav="$dir/rec.wav"

      notify() {
        notify-send -t 1500 -a dictate \
          -h string:x-canonical-private-synthetic:dictate "Dictation" "$1" || true
      }

      recording() {
        [ -s "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null
      }

      start() {
        rm -f "$wav"
        pw-record --rate 16000 --channels 1 --format s16 "$wav" &
        echo $! > "$pidfile"
        date +%s.%N > "$dir/started"
        touch "$dir/holding"
        notify "Recording"
      }

      stop() {
        pid="$(cat "$pidfile")"
        rm -f "$pidfile"
        # SIGINT lets pw-record finalise the WAV header.
        kill -INT "$pid" 2>/dev/null || true
        while kill -0 "$pid" 2>/dev/null; do sleep 0.02; done
        notify "Transcribing"

        text="$(curl -sS --max-time 120 "${url}" \
          -F file=@"$wav" -F response_format=text -F temperature=0.0 \
          -F language=${cfg.language} || true)"
        # Single line, no surrounding space; whisper marks silence in brackets.
        text="$(printf '%s' "$text" | tr '\n' ' ' | sed -E 's/^ +| +$//g; s/  +/ /g')"
        case "$text" in
          "" | "[BLANK_AUDIO]" | "(silence)")
            notify "Nothing heard"
            exit 0
            ;;
        esac

        printf '%s' "$text" | wl-copy
        # Let the shortcut's modifiers come up before typing.
        sleep 0.15
        wtype -- "$text"
      }

      case "''${1:-}" in
        press)
          if recording; then
            touch "$dir/skip-release"
            stop
          else
            rm -f "$dir/skip-release"
            start
          fi
          ;;
        release)
          # The release bind fires for every "d" key-up (ignore_mods), so only
          # the release that follows a recording-starting press counts.
          if [ -e "$dir/skip-release" ]; then
            rm -f "$dir/skip-release"
          elif [ -e "$dir/holding" ] && recording; then
            rm -f "$dir/holding"
            held="$(echo "$(date +%s.%N) - $(cat "$dir/started")" | bc)"
            # A quick tap switches to toggle mode: keep recording.
            if [ "$(echo "$held >= 0.35" | bc)" = 1 ]; then stop; fi
          fi
          ;;
        toggle)
          if recording; then stop; else start; fi
          ;;
        *)
          echo "usage: dictate press|release|toggle" >&2
          exit 2
          ;;
      esac
    '';
  };
in
{
  options.custom.dictation = {
    enable = lib.mkEnableOption "global local speech-to-text on Hyprland";

    model = lib.mkOption {
      type = lib.types.enum (builtins.attrNames models);
      default = "small-q5_1";
      description = "whisper.cpp ggml model. small is multilingual and fine on CPU; large-v3-turbo wants a GPU.";
    };

    acceleration = lib.mkOption {
      type = lib.types.enum [
        "cpu"
        "cuda"
        "vulkan"
      ];
      default = "cpu";
      description = "whisper.cpp backend. cuda and vulkan are not on cache.nixos.org.";
    };

    language = lib.mkOption {
      type = lib.types.str;
      default = "auto";
      description = "Spoken language code (en, pt, ...) or auto to detect per recording.";
    };

    key = lib.mkOption {
      type = lib.types.str;
      default = "SUPER + D";
      description = "Hyprland key for the hold-or-tap shortcut.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 8178;
      description = "Loopback port of the whisper-server user service.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ dictate ];

    systemd.user.services.whisper-server = {
      Unit = {
        Description = "whisper.cpp server for dictation";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = lib.concatStringsSep " " [
          "${whisper}/bin/whisper-server"
          "--host 127.0.0.1"
          "--port ${toString cfg.port}"
          "--model ${modelFile}"
          "--language ${cfg.language}"
          "--threads 4"
        ];
        Restart = "on-failure";
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    wayland.windowManager.hyprland.extraConfig = ''
      -- dictation: hold to talk, tap to toggle (home/common/programs/dictation.nix)
      hl.bind("${cfg.key}", hl.dsp.exec_cmd("${dictate}/bin/dictate press"))
      hl.bind("${cfg.key}", hl.dsp.exec_cmd("${dictate}/bin/dictate release"), { release = true, ignore_mods = true, transparent = true })
    '';
  };
}
