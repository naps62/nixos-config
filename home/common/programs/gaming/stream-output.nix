{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
# Stream a virtual Hyprland output instead of a physical screen.
#
# Games live on one dedicated workspace. When a Moonlight client connects,
# Sunshine's prep command creates a headless output at the client's resolution
# and moves that workspace onto it, so the stream shows the game while the
# physical screens keep the rest of the desktop. When the client leaves, the
# output is removed and Hyprland moves the workspace back to a real screen.
#
# Sunshine side: hosts/common/features/gaming/sunshine.nix passes
# `output_name=<output>` and runs `sunshine-stream do|undo` as its
# global_prep_cmd (custom.sunshine.hyprlandArgs).
let
  cfg = config.custom.gaming.streamOutput;
  lockCfg = config.custom.gaming;
  hyprCfg = config.custom.hyprland;
  lockBin = "${config.home.profileDirectory}/bin/sunshine-session-lock";


  sunshine-stream = pkgs.writeShellApplication {
    name = "sunshine-stream";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.findutils
      pkgs.jq
      pkgs.dconf
      inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland
    ];
    text = ''
      export XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
      # The user manager can hold a stale signature from an earlier Hyprland
      # (or none, after a gamescope session); use the live instance.
      if ! hyprctl monitors -j 2>/dev/null | jq -e . >/dev/null 2>&1; then
        sig=$(find "$XDG_RUNTIME_DIR/hypr" -mindepth 1 -maxdepth 1 -type d -printf '%T@ %f\n' 2>/dev/null \
          | sort -rn | head -1 | cut -d' ' -f2)
        export HYPRLAND_INSTANCE_SIGNATURE="$sig"
      fi

      out=${lib.escapeShellArg cfg.name}
      ws=${lib.escapeShellArg cfg.workspace}

      # Never fatal: a failed prep command makes Sunshine refuse the launch,
      # while without the output it still streams the first real screen.
      hl_eval() { hyprctl eval "$1" || true; }
      has_output() { hyprctl monitors -j | jq -e --arg o "$out" 'any(.[]; .name == $o)' >/dev/null; }
      # One cursor is shared by local and Moonlight input, and the stream
      # output sits apart from the real screens, so moving the mouse cannot
      # cross between them: warp it over with the workspace.
      warp_to() {
        local xy
        xy=$(hyprctl monitors -j | jq -r --arg o "$1" \
          '.[] | select(.name == $o) | "\(.x + (.width / .scale / 2 | floor)) \(.y + (.height / .scale / 2 | floor))"') || true
        [ -n "$xy" ] || return 0
        hl_eval "hl.dispatch(hl.dsp.cursor.move({ x = ''${xy% *}, y = ''${xy#* } }))"
      }
      # The cursor size suits the 4K monitor and is drawn into the stream, so
      # it looks huge on a smaller client. It is global: scale it for the
      # stream while one is attached, and restore it after.
      set_cursor() {
        local theme
        theme=$(dconf read /org/gnome/desktop/interface/cursor-theme 2>/dev/null | tr -d "'") || true
        [ -n "$theme" ] || return 0
        hyprctl setcursor "$theme" "$1" >/dev/null || true
      }
      stream_cursor() {
        local h
        h=$(hyprctl monitors -j | jq -r --arg o "$out" '.[] | select(.name == $o) | .height') || true
        [ -n "$h" ] || return 0
        local size=$(( ${toString hyprCfg.cursorSize} * h / ${toString cfg.nativeHeight} ))
        [ "$size" -ge 24 ] || size=24
        set_cursor "$size"
      }
      has_workspace() { hyprctl workspaces -j | jq -e --arg w "''${ws#name:}" 'any(.[]; .name == $w)' >/dev/null; }

      # Controller-only clients: Hyprland ignores Sunshine's virtual keyboard
      # and mouse, and the stream never takes focus or the cursor, so the
      # remote player uses a gamepad while the desk keeps keyboard and mouse.
      pad_mode="$XDG_RUNTIME_DIR/sunshine-stream-pad"
      set_virtual_input() {
        local dev
        for dev in ${lib.escapeShellArgs cfg.virtualInputDevices}; do
          hl_eval "hl.device({ name = \"$dev\", enabled = $1 })"
        done
      }
      is_pad_client() {
        local c pats=(${lib.escapeShellArgs cfg.controllerOnlyClients})
        shopt -s nocasematch
        for c in ''${pats[@]+"''${pats[@]}"}; do
          # shellcheck disable=SC2053 # $c is a glob on purpose
          if [[ "''${SUNSHINE_CLIENT_NAME:-}" == $c ]]; then return 0; fi
        done
        return 1
      }
      active_ws() { hyprctl activeworkspace -j | jq -r .name; }

      # Moves the game workspace to $1, then either follows it with focus and
      # cursor or, for a controller-only client, leaves local focus alone.
      place() {
        local target=$1 before
        before=$(active_ws) || true
        if has_workspace; then
          hl_eval "hl.dispatch(hl.dsp.workspace.move({ workspace = \"$ws\", monitor = \"$target\" }))"
        elif [ "$target" != "$out" ]; then
          return 0
        fi
        if [ -e "$pad_mode" ]; then
          if [ -n "$before" ] && [ "$before" != "''${ws#name:}" ]; then
            hl_eval "hl.dispatch(hl.dsp.focus({ workspace = \"$before\" }))"
          fi
          return 0
        fi
        hl_eval "hl.dispatch(hl.dsp.focus({ workspace = \"$ws\" }))"
        warp_to "$target"
        if [ "$target" = "$out" ]; then stream_cursor; else set_cursor ${toString hyprCfg.cursorSize}; fi
      }

      case "''${1:-}" in
        do)
          ${lib.optionalString lockCfg.sunshineSessionLock "${lockBin} unlock || true"}

          w="''${SUNSHINE_CLIENT_WIDTH:-${toString cfg.fallbackWidth}}"
          h="''${SUNSHINE_CLIENT_HEIGHT:-${toString cfg.fallbackHeight}}"
          fps="''${SUNSHINE_CLIENT_FPS:-60}"

          if is_pad_client; then
            touch "$pad_mode"
            set_virtual_input false
          else
            rm -f "$pad_mode"
            set_virtual_input true
          fi

          # Far from the real screens, so the local cursor cannot wander onto it.
          hl_eval "hl.monitor({ output = \"$out\", mode = \"''${w}x''${h}@''${fps}\", position = \"${cfg.position}\", scale = 1 })"
          has_output || hyprctl output create headless "$out" || true
          for _ in $(seq 50); do has_output && break; sleep 0.1; done

          # Without a game yet, the workspace is created on the stream output
          # (workspace rule) when Big Picture or a game opens there.
          place "$out"
          ;;

        undo)
          # Removing the output hands its workspaces to a real screen; the game
          # keeps running there.
          if has_output; then hyprctl output remove "$out" || true; fi
          set_cursor ${toString hyprCfg.cursorSize}
          set_virtual_input true
          rm -f "$pad_mode"
          ${lib.optionalString lockCfg.sunshineSessionLock "${lockBin} lock || true"}
          ;;

        attach)
          # Moonlight's Disconnect keeps the app running, so undo does not run
          # and the output stays: Sunshine would capture DP-1 on resume if it
          # were gone. Only the workspace follows the client.
          has_output || exit 0
          place "$out"
          ;;

        detach)
          place "$(hyprctl monitors -j | jq -r --arg o "$out" '[.[] | select(.name != $o)][0].name')"
          ;;

        *)
          echo "usage: sunshine-stream do|undo|attach|detach" >&2
          exit 64
          ;;
      esac
    '';
  };

  # Lua string literal for the workspace selector.
  ws = ''"${cfg.workspace}"'';
in
{
  options.custom.gaming.streamOutput = {
    enable = lib.mkEnableOption ''
      streaming a dedicated game workspace on a virtual Hyprland output, created
      per Moonlight connection
    '';

    name = lib.mkOption {
      type = lib.types.str;
      default = "STREAM";
      description = "Name of the headless output, which Sunshine's output_name must match.";
    };

    workspace = lib.mkOption {
      type = lib.types.str;
      # Numbered, not named: named workspaces get negative ids and sort before 1.
      default = "10";
      description = "Workspace games open on, and that moves to the stream output.";
    };

    position = lib.mkOption {
      type = lib.types.str;
      default = "20000x0";
      description = "Layout position of the stream output. Keep it away from the real screens.";
    };

    controllerOnlyClients = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "*shield*" ];
      description = ''
        Case-insensitive globs over Moonlight client names (as Sunshine's web
        UI lists them) that play with a gamepad only. For these, Sunshine's
        virtual keyboard and mouse are ignored and the stream never takes
        local focus. "*" matches every client.
      '';
    };

    virtualInputDevices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "libvirtualhid-keyboard"
        "libvirtualhid-mouse"
        "libvirtualhid-touchscreen"
        "libvirtualhid-pen-tablet"
      ];
      description = "Hyprland names of Sunshine's virtual input devices; check with `hyprctl devices` while streaming.";
    };

    localOutput = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = hyprCfg.shareOutput;
      description = "Real screen that keeps notifications, so they never land on the stream.";
    };

    nativeHeight = lib.mkOption {
      type = lib.types.int;
      default = 2160;
      description = "Height the cursor size was chosen for; the stream cursor scales from it.";
    };

    fallbackWidth = lib.mkOption {
      type = lib.types.int;
      default = 1920;
      description = "Width when the client does not report one.";
    };

    fallbackHeight = lib.mkOption {
      type = lib.types.int;
      default = 1080;
      description = "See fallbackWidth.";
    };

    command = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = "${sunshine-stream}/bin/sunshine-stream";
      description = "Path to `sunshine-stream do|undo`, for Sunshine's global_prep_cmd.";
    };
  };

  config = lib.mkIf cfg.enable {
    # An unfocused game must keep reading the remote player's controller.
    # Covers SDL games; Steam Input already reads pads in the background.
    home.sessionVariables.SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS = "1";
    systemd.user.sessionVariables.SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS = "1";

    # Otherwise swaync follows focus, which sits on the stream while attached.
    services.swaync.settings = lib.mkIf (cfg.localOutput != null) {
      notification-window-preferred-output = cfg.localOutput;
      control-center-preferred-output = cfg.localOutput;
    };

    custom.hyprland.osdOutput = lib.mkIf (cfg.localOutput != null) cfg.localOutput;

    home.packages = [ sunshine-stream ];

    # Sunshine has hooks for app launch and quit only, not for a client
    # connecting or disconnecting, so follow its log for those.
    systemd.user.services.sunshine-stream-watch = {
      Unit = {
        Description = "Move the game workspace with Moonlight connections";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        ExecStart = lib.getExe (
          pkgs.writeShellApplication {
            name = "sunshine-stream-watch";
            runtimeInputs = [ pkgs.systemd ];
            text = ''
              journalctl --user -u sunshine.service -f -n 0 -o cat | while read -r line; do
                case "$line" in
                  *"CLIENT CONNECTED"*) ${sunshine-stream}/bin/sunshine-stream attach || true ;;
                  *"CLIENT DISCONNECTED"* | *"Ping Timeout"*) ${sunshine-stream}/bin/sunshine-stream detach || true ;;
                esac
              done
            '';
          }
        );
        Restart = "always";
        RestartSec = 5;
      };
      Install.WantedBy = [ "graphical-session.target" ];
    };

    wayland.windowManager.hyprland.extraConfig = ''
      hl.env("SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS", "1")

      -- Stream workspace: opens on the stream output while one exists,
      -- otherwise on the focused screen.
      hl.workspace_rule({ workspace = ${ws}, monitor = "${cfg.name}" })

      -- Steam/Proton titles run under XWayland with WM_CLASS steam_app_<appid>.
      -- Native games have their own class: find it with `hyprctl clients` and
      -- add a rule like these.
      -- render_unfocused: on NVIDIA a hidden Proton game stops getting frames
      -- and its GPU work hangs (Xid 109 CTX SWITCH TIMEOUT). The default 15fps
      -- for hidden windows still hung it, and nested gamescope is no shield.
      hl.config({ misc = { render_unfocused_fps = 60 } })
      hl.window_rule({ match = { class = "steam_app_.*" }, workspace = ${ws}, fullscreen = true, render_unfocused = true })
      hl.window_rule({ match = { class = "gamescope" }, render_unfocused = true })
      -- Big Picture shares the `steam` class with the normal client.
      hl.window_rule({ match = { title = "Steam.Big.Picture.Mode" }, workspace = ${ws}, fullscreen = true })
      hl.window_rule({ match = { class = "heroic" }, workspace = ${ws}, tile = true })
      -- Exact app_id, or the window flashes on the active workspace first.
      hl.window_rule({ match = { class = "com.libretro.RetroArch" }, workspace = "${cfg.workspace} silent", fullscreen = true })

      hl.bind("SUPER + 0", hl.dsp.focus({ workspace = ${ws} }))
      hl.bind("SUPER + SHIFT + 0", hl.dsp.window.move({ workspace = ${ws} }))
    '';
  };
}
