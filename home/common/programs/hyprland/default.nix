{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.custom.hyprland;

  osd =
    "${pkgs.swayosd}/bin/swayosd-client"
    + lib.optionalString (cfg.osdOutput != null) " --monitor ${cfg.osdOutput}";

  c = (import ../../theme/palette.nix).mocha;

  # xdph runs this instead of hyprland-share-picker (screencopy:custom_picker_binary).
  # The contract is just "print [SELECTION] to stdout"; a leading "r" grants a
  # restore token. Printing it immediately means the dialog never renders.
  #
  # Why bypass the picker at all: Slack opens a burst of screencast sessions per
  # share and only asks for persist_mode=1, so the leading sessions race ahead of
  # their restore token and re-prompt. allow_token_by_default alone still left
  # ~3 dialogs per share.
  #
  # Escape hatch: `touch ~/.config/hypr/share-picker-manual` to get the real
  # picker back when you need a window or region instead of a whole screen.
  #
  # Deliberately NOT the focused monitor: at the moment you hit "share screen"
  # the focus is on the Slack/Chrome window, which is generally not the screen
  # you actually want to show. Auto-picking it would silently share the wrong
  # display. shareOutput is pinned per-host instead.
  sharePicker = pkgs.writeShellScriptBin "xdph-auto-picker" ''
    realPicker="${pkgs.xdg-desktop-portal-hyprland}/bin/hyprland-share-picker"

    if [ -e "$HOME/.config/hypr/share-picker-manual" ]; then
      exec "$realPicker" "$@"
    fi

    want=${lib.escapeShellArg (toString cfg.shareOutput)}

    # Only auto-select if that output is actually connected right now; otherwise
    # fall back to the picker rather than sharing something unexpected.
    if ${pkgs.hyprland}/bin/hyprctl monitors -j 2>/dev/null \
      | ${pkgs.jq}/bin/jq -e --arg o "$want" 'any(.[]; .name == $o)' >/dev/null 2>&1; then
      printf '[SELECTION]r/screen:%s\n' "$want"
    else
      exec "$realPicker" "$@"
    fi
  '';

  # Floating webcam preview for the "corner-cam" recording trick: run `webcam`,
  # then capture the whole screen with kooha/wf-recorder — the preview is in the
  # recording. v4l2 only (won't work with the laptop's IPU6 cam). Optional device
  # arg, e.g. `webcam /dev/video2`.
  screenshot = pkgs.writeShellApplication {
    name = "screenshot";
    runtimeInputs = with pkgs; [
      walker
      gawk
      slurp
      grim
      jq
      wl-clipboard
      libnotify
      satty
      coreutils
      pkgs.hyprland
    ];
    text = builtins.readFile ./screenshot.sh;
  };

  webcam = pkgs.writeShellScriptBin "webcam" ''
    dev="''${1:-/dev/video0}"
    exec ${pkgs.mpv}/bin/mpv \
      --profile=low-latency --untimed \
      --no-osc --no-input-default-bindings \
      --title=webcam-overlay --border=no --ontop \
      "av://v4l2:$dev"
  '';

  # `hyprctl dispatch dpms off` is DEAD on 0.55+: hyprctl now compiles its args
  # into a Lua call, so it evaluates `hl.dispatch(dpms off)` and dies with
  # "')' expected near 'off'". Silent — the caller sees exit 0 semantics from a
  # shell pipeline and the screens simply never blank.
  #
  # hl.dsp.dpms also takes a *table*. A bare string arg is not a table, so
  # tableToggleAction() falls through to TOGGLE and the `monitor` selector is
  # never read — `hl.dsp.dpms("off", "DP-1")` toggles every output instead.
  hyprDpms = pkgs.writeShellScriptBin "hypr-dpms" ''
    action="''${1:?usage: hypr-dpms on|off|toggle [monitor]}"
    monitor="''${2:-}"

    if [ -n "$monitor" ]; then
      lua=$(printf 'return hl.dispatch(hl.dsp.dpms({ action = "%s", monitor = "%s" }))' "$action" "$monitor")
    else
      lua=$(printf 'return hl.dispatch(hl.dsp.dpms({ action = "%s" }))' "$action")
    fi

    exec ${pkgs.hyprland}/bin/hyprctl eval "$lua"
  '';
in
{
  options.custom.hyprland = {
    dpmsCommand = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = "${hyprDpms}/bin/hypr-dpms";
      description = ''
        Absolute path to the `hypr-dpms on|off|toggle [monitor]` helper, for
        other modules that blank outputs (e.g. the Sunshine stream hooks).
      '';
    };
    overviewEdgeMargin = lib.mkOption {
      type = lib.types.nullOr lib.types.int;
      default = null;
      description = ''
        Pixels left free at each end of the top screen edge. The rest is a hot
        edge that toggles the overview after a 200ms rest. null disables it.
      '';
    };
    gdkScale = lib.mkOption {
      type = lib.types.ints.positive;
      default = 2;
      description = "GTK application scale factor for this host.";
    };
    cursorSize = lib.mkOption {
      type = lib.types.int;
      default = 24;
      description = "Cursor size for XCURSOR_SIZE and HYPRCURSOR_SIZE";
    };
    cursorPackage = lib.mkOption {
      type = lib.types.nullOr lib.types.package;
      default = null;
      description = ''
        Package providing cursorTheme.dark/light under share/icons. null uses
        the Catppuccin Mocha and Latte cursors.
      '';
    };
    cursorTheme = {
      dark = lib.mkOption {
        type = lib.types.str;
        default = "catppuccin-mocha-dark-cursors";
        description = "Cursor theme darkman selects in dark mode.";
      };
      light = lib.mkOption {
        type = lib.types.str;
        default = "catppuccin-latte-light-cursors";
        description = "Cursor theme darkman selects in light mode.";
      };
    };
    verticalOutputs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "DP-2" ];
      description = ''
        Outputs that get the portrait wallpaper set. Everything else gets the
        landscape one.
      '';
    };
    osdOutput = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "DP-1";
      description = "Output the swayosd popup is drawn on. null follows focus.";
    };
    shareOutput = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "HDMI-A-1";
      description = ''
        Output that screen-sharing auto-selects, bypassing the xdph picker
        entirely. null keeps the normal picker. Falls back to the picker if
        the named output isn't currently connected.
      '';
    };
  };

  imports = [
    ./cursor.nix
    ./shell.nix
    ./switching.nix
    ./text-scale.nix
    ./tools.nix
    ./tray.nix
    ./wallpapers.nix
  ];

  config = {
    home.packages = with pkgs; [
      hyprcursor
      pamixer
      screenshot
      wl-clipboard
      playerctl
      hyprsunset
      libnotify
      cliphist
      wf-recorder
      slurp
      webcam
      hyprDpms
    ];

    home.sessionVariables = {
      ELECTRON_OZONE_PLATFORM_HINT = "auto";
      # WebKitGTK (Tauri apps) renders blank/crashes on the DMABUF path across
      # many GPU/driver combos; disable it on all hosts.
      WEBKIT_DISABLE_DMABUF_RENDERER = "1";
    };

    # xdph's share-picker is stateless: the "Allow a restore token" checkbox
    # starts unticked, so no app ever receives a token and every single share
    # re-prompts (journal showed 0 "Sent restore token" in 30 days, always
    # re-selecting the same output). This pre-ticks it, so OBS/Chrome/Slack get
    # a token on first share and skip the dialog thereafter.
    # Note: xdph.conf is still hyprlang — the 0.55 Lua switch only hit the
    # compositor config, not this separate binary.
    xdg.configFile."hypr/xdph.conf".text = ''
      screencopy {
          allow_token_by_default = true
      ${lib.optionalString (
        cfg.shareOutput != null
      ) "    custom_picker_binary = ${sharePicker}/bin/xdph-auto-picker"}
      }
    '';

    wayland.windowManager.hyprland = {
      enable = true;
      package = null;
      portalPackage = null;
      # Hyprland 0.55+ removed the hyprlang parser entirely — the config format
      # is now Lua only (see home/common/programs/hyprland — the whole config
      # below is raw Lua using the hl.* API). home-manager still emits its own
      # systemd-session start hook, so we don't duplicate that here.
      configType = "lua";
      plugins = [ ];
      extraConfig = ''
        local mod = "SUPER"

        -- look & feel / behaviour
        hl.config({
          -- Catppuccin Mocha, as 0xAARRGGBB
          general = {
            border_size = 2,
            gaps_in = 4,
            gaps_out = 8,
            snap = {
              enabled = true,
              border_overlap = true,
            },
            col = {
              active_border = { colors = { "0xff${c.mauve}", "0xff${c.blue}" }, angle = 45 },
              inactive_border = "0xcc${c.surface1}",
            },
          },

          input = {
            kb_options = "ctrl:nocaps",
            repeat_delay = 150,
            touchpad = {
              natural_scroll = true,
            },
            numlock_by_default = true,
          },

          cursor = {
            no_hardware_cursors = true,
            -- Auto-hide the pointer after 3s of no movement so a parked cursor
            -- doesn't sit on top of a game (visible in the stream too). It
            -- reappears the instant the mouse moves.
            inactive_timeout = 3,
          },

          misc = {
            disable_hyprland_logo = true,
            disable_splash_rendering = true,
            on_focus_under_fullscreen = 2,
          },

          ecosystem = {
            no_update_news = true,
          },

          xwayland = {
            force_zero_scaling = true,
          },

          decoration = {
            rounding = 10,
            blur = {
              enabled = true,
              popups = false,
            },
            shadow = {
              enabled = true,
              range = 16,
              render_power = 3,
              color = "0x99${c.crust}",
              color_inactive = "0x55${c.crust}",
            },
          },
        })

        -- animations: quick ease-out for movement, short linear exits, and
        -- workspaces that slide. speed is in deciseconds.
        hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
        hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1 } } })
        hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })
        hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
        hl.curve("easeOutExpo", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
        hl.curve("easeInQuart", { type = "bezier", points = { { 0.5, 0 }, { 0.75, 0 } } })
        hl.curve("smooth", { type = "bezier", points = { { 0.4, 0 }, { 0.2, 1 } } })

        hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
        hl.animation({ leaf = "border", enabled = true, speed = 5, bezier = "easeOutQuint" })
        hl.animation({ leaf = "windows", enabled = true, speed = 4.5, bezier = "easeOutQuint" })
        hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "popin 87%" })
        hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "linear", style = "popin 87%" })
        hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.7, bezier = "almostLinear" })
        hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5, bezier = "almostLinear" })
        hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "quick" })
        hl.animation({ leaf = "layers", enabled = true, speed = 3.8, bezier = "easeOutQuint" })
        -- Layers leave by fading while the slow ease-in barely moves them, so a
        -- "slide" layer fades out with a short drift towards its edge.
        hl.animation({ leaf = "layersIn", enabled = true, speed = 4.5, bezier = "easeOutExpo", style = "fade" })
        hl.animation({ leaf = "layersOut", enabled = true, speed = 5, bezier = "easeInQuart", style = "fade" })
        hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 2, bezier = "smooth" })
        hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 2.2, bezier = "smooth" })
        hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "easeOutQuint", style = "slide" })
        hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "easeOutQuint", style = "slidevert" })

        -- environment
        hl.env("GDK_SCALE", "${toString cfg.gdkScale}")
        hl.env("XCURSOR_SIZE", "${toString cfg.cursorSize}")
        hl.env("HYPRCURSOR_THEME", "${cfg.cursorTheme.dark}")
        hl.env("HYPRCURSOR_SIZE", "${toString cfg.cursorSize}")
        -- Route Qt6 apps (incl. the xdph screen-share picker) through qt6ct so
        -- the dark color scheme actually applies. Without this var the
        -- qt6ct.conf is never read.
        hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
        -- GTK3 apps only send GtkFileChooserNative through the portal (and so
        -- get the Nautilus chooser) when this is set; otherwise they draw the
        -- stock GTK3 dialog. GTK4 apps use the portal regardless.
        hl.env("GTK_USE_PORTAL", "1")

        -- autostart
        hl.on("hyprland.start", function()
          -- Import the Qt theme var too, so the dbus/systemd-activated
          -- xdg-desktop-portal-hyprland (and its share-picker) inherit it.
          -- The session vars overwrite Gaming Mode's after a switch: Steam
          -- started by Sunshine otherwise believes it runs under gamescope.
          hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY DISPLAY XDG_CURRENT_DESKTOP QT_QPA_PLATFORMTHEME DESKTOP_SESSION XDG_SESSION_DESKTOP XDG_SESSION_ID XDG_SESSION_PATH")
          hl.exec_cmd("hyprctl setcursor ${cfg.cursorTheme.dark} ${toString cfg.cursorSize}")
          hl.exec_cmd("hyprsunset")
          -- waybar (tray), wpaperd, swaync and the polkit agent are systemd user services
          -- bound to graphical-session.target; nothing to start here.
          -- kdeconnectd is only DBus-activated; nothing starts it at login,
          -- so clipboard sync stays dead until the indicator runs.
          hl.exec_cmd("kdeconnect-indicator")
        end)

        -- layer rules
        hl.layer_rule({ match = { namespace = "walker" }, blur = true, ignore_alpha = 0.5, animation = "popin 90%" })
        -- swaync slides each card in from the right and fades it out itself, so
        -- its popup layer only fades. A low ignore_alpha keeps the blur until
        -- the card is almost gone, instead of dropping it halfway.
        hl.layer_rule({ match = { namespace = "swaync-notification-window" }, blur = true, ignore_alpha = 0.1, animation = "fade" })
        hl.layer_rule({ match = { namespace = "swaync-control-center" }, blur = true, ignore_alpha = 0.1, animation = "slide right" })
        hl.layer_rule({ match = { namespace = "waybar" }, blur = true, ignore_alpha = 0.5 })

        -- workspace rules
        hl.workspace_rule({ workspace = "w[t1]", gaps_out = 0, gaps_in = 0 })   -- no gaps when only window
        hl.workspace_rule({ workspace = "w[tg1]", gaps_out = 0, gaps_in = 0 })
        hl.workspace_rule({ workspace = "f[1]", gaps_out = 0, gaps_in = 0 })
        hl.workspace_rule({ workspace = "special:terminal", persistent = false })

        local special_launchers = {
          ["special:terminal"] = "[float; size 1400 1000; center 1] kitty",
        }
        hl.on("workspace.created", function(ws)
          local cmd = special_launchers[ws.name]
          if cmd and ws.is_empty then hl.exec_cmd(cmd) end
        end)

        -- window rules
        hl.window_rule({ match = { class = "imv" }, float = true, size = "1920 1080", move = "(cursor_x-(window_w*0.5)) (cursor_y-(window_h*0.5))" })
        hl.window_rule({ match = { class = "mpv" }, float = true, size = "1920 1080", move = "(cursor_x-(window_w*0.5)) (cursor_y-(window_h*0.5))" })

        -- webcam overlay (`webcam` command) — small, pinned, bottom-right.
        -- Declared after the mpv class rule so its title match wins.
        hl.window_rule({
          match = { title = "webcam-overlay" },
          float = true,
          size = "360 240",
          move = "100%-380 100%-260",
          pin = true,
          no_initial_focus = true,
          border_size = 0,
        })

        hl.window_rule({ match = { class = [[org\.gnome\.Nautilus]] }, float = true, size = "1800 1200", move = "(cursor_x-(window_w*0.5)) (cursor_y-(window_h*0.5))" })
        -- nixpkgs wraps blueman with --inherit-argv0, so the class is
        -- blueman-manager, not the .blueman-manager-wrapped the old rule expected.
        hl.window_rule({ match = { class = [[.*[Bb]lueman.*]] }, float = true, size = "1200 800", move = "(cursor_x-(window_w*0.5)) (cursor_y-(window_h*0.5))" })
        hl.window_rule({ match = { class = "nm-connection-editor" }, float = true, size = "1200 800", move = "(cursor_x-(window_w*0.5)) (cursor_y-(window_h*0.5))" })
        hl.window_rule({ match = { class = [[org\.pulseaudio\.pavucontrol]] }, float = true, size = "1200 1200", move = "(cursor_x-(window_w*0.5)) (cursor_y-(window_h*0.5))" })

        -- wine / game installers (Inno Setup temp windows, e.g. Heroic/GOG).
        -- Their class is the random "setup_*.tmp" filename, so match by suffix.
        hl.window_rule({ match = { class = [[.*\.tmp]] }, float = true, center = true })

        -- metamask
        hl.window_rule({ match = { class = [[chrome-nkbihfbeogaeaoehlefnkodbefgpgknn-.*]] }, float = true })
        -- bitwarden, chrome
        hl.window_rule({ match = { class = [[chrome-nngceckbapebfimnlniiiahkandclblb-.*]] }, float = true })
        -- claude for chrome
        hl.window_rule({ match = { class = [[chrome-fcoeoabgfenejglbffodgkkbkcdhcgfn-.*]] }, float = true, move = "(cursor_x-(window_w*0.5)) (cursor_y-(window_h*0.5))" })

        -- no gaps when only window
        hl.window_rule({ match = { float = false, workspace = "w[t1]" }, border_size = 0, rounding = 0 })
        hl.window_rule({ match = { float = false, workspace = "w[tg1]" }, border_size = 0, rounding = 0 })
        hl.window_rule({ match = { float = false, workspace = "f[1]" }, border_size = 0, rounding = 0 })

        hl.window_rule({ match = { workspace = "special:terminal" }, center = true })

        -- keybinds
        hl.bind(mod .. " + N", hl.dsp.exec_cmd("${pkgs.swaynotificationcenter}/bin/swaync-client -t -sw"))
        hl.bind(mod .. " + B", hl.dsp.exec_cmd("tray-toggle"))
        hl.bind(mod .. " + T", hl.dsp.exec_cmd("kitty"))
        hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
        hl.bind(mod .. " + Q", hl.dsp.window.close())
        hl.bind(mod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
        hl.bind(mod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized" }))

        -- lock (routes through logind -> hypridle lock_cmd -> hyprlock)
        hl.bind(mod .. " + CTRL + L", hl.dsp.exec_cmd("loginctl lock-session"))
        -- lid close locks even when logind does not suspend (docked, or a
        -- delay before suspend), not only via before_sleep_cmd
        hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd("loginctl lock-session"), { locked = true })

        hl.bind(mod .. " + space", hl.dsp.exec_cmd("${pkgs.walker}/bin/walker"))

        -- printscreen: menu for region / screen / window, then delay
        hl.bind("Print", hl.dsp.exec_cmd("screenshot"))
        -- shift+printscreen: region straight into satty for annotating
        hl.bind("SHIFT + Print", hl.dsp.exec_cmd("screenshot annotate"))

        -- move focus with mod + hjkl
        hl.bind(mod .. " + H", hl.dsp.focus({ direction = "left" }))
        hl.bind(mod .. " + J", hl.dsp.focus({ direction = "down" }))
        hl.bind(mod .. " + K", hl.dsp.focus({ direction = "up" }))
        hl.bind(mod .. " + L", hl.dsp.focus({ direction = "right" }))

        -- switch / move-to workspaces 1-6
        for i = 1, 6 do
          hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))
          hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
        end

        -- move active window inside workspace
        hl.bind(mod .. " + SHIFT + H", hl.dsp.window.move({ direction = "left" }))
        hl.bind(mod .. " + SHIFT + J", hl.dsp.window.move({ direction = "down" }))
        hl.bind(mod .. " + SHIFT + K", hl.dsp.window.move({ direction = "up" }))
        hl.bind(mod .. " + SHIFT + L", hl.dsp.window.move({ direction = "right" }))

        -- scroll through workspaces with mod + scroll
        hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
        hl.bind(mod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

        -- special workspaces (toggle + recenter in one handler)
        hl.bind(mod .. " + X", function()
          hl.dispatch(hl.dsp.workspace.toggle_special("terminal"))
          hl.dispatch(hl.dsp.window.center())
        end)

        -- volume / brightness / media (locked so they work on the lock screen;
        -- volume and brightness repeat on hold). Everything goes through
        -- swayosd-client, which applies the change and draws the OSD popup;
        -- store paths because Hyprland execs these with the login PATH, which
        -- doesn't pick up profile changes made after the session started.
        hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("${osd} --output-volume raise"), { locked = true, repeating = true })
        hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("${osd} --output-volume lower"), { locked = true, repeating = true })
        hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("${osd} --brightness raise"), { locked = true, repeating = true })
        hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("${osd} --brightness lower"), { locked = true, repeating = true })

        hl.bind("XF86AudioMute", hl.dsp.exec_cmd("${osd} --output-volume mute-toggle"), { locked = true })
        hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("${osd} --input-volume mute-toggle"), { locked = true })
        hl.bind("XF86AudioNext", hl.dsp.exec_cmd("${osd} --playerctl next"), { locked = true })
        hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("${osd} --playerctl prev"), { locked = true })
        hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("${osd} --playerctl play-pause"), { locked = true })

        -- move/resize windows with mod + LMB/RMB drag
        hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
        hl.bind(mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
      '';
    };

    # libadwaita's own corner radius is larger than Hyprland's rounding, which
    # leaves a transparent wedge inside the border; let Hyprland do both.
    gtk.gtk4.extraCss = ''
      window.csd,
      window.csd > .titlebar,
      window.csd > headerbar {
        border-radius: 0;
      }
      window.csd {
        box-shadow: none;
      }
    '';

    services.hyprpaper.enable = false;

    # hyprlock: the lock screen, Catppuccin Mocha over a blurred desktop. hypridle below drives it (idle + before-sleep), and
    # $mod CTRL+L locks manually.
    programs.hyprlock = {
      enable = true;
      settings = {
        general = {
          hide_cursor = true;
          grace = 0;
          ignore_empty_input = true;
        };

        # Blurred, darkened snapshot of the desktop; color shows if capture fails.
        background = [
          {
            monitor = "";
            path = "screenshot";
            blur_passes = 3;
            blur_size = 8;
            brightness = 0.6;
            color = "rgb(${c.base})";
          }
        ];

        label = [
          {
            monitor = "";
            text = "$TIME";
            color = "rgb(${c.text})";
            font_size = 92;
            font_family = "monospace";
            position = "0, 110";
            halign = "center";
            valign = "center";
          }
          {
            monitor = "";
            text = ''cmd[update:60000] date +"%A, %d %B"'';
            color = "rgb(${c.subtext0})";
            font_size = 20;
            font_family = "monospace";
            position = "0, 30";
            halign = "center";
            valign = "center";
          }
        ];

        input-field = [
          {
            monitor = "";
            size = "320, 56";
            outline_thickness = 2;
            dots_size = 0.26;
            dots_spacing = 0.3;
            dots_center = true;
            outer_color = "rgb(${c.mauve})";
            inner_color = "rgb(${c.surface0})";
            font_color = "rgb(${c.text})";
            check_color = "rgb(${c.blue})";
            fail_color = "rgb(${c.red})";
            fail_text = "<i>wrong</i>";
            placeholder_text = "<i>password</i>";
            fade_on_empty = false;
            position = "0, -50";
            halign = "center";
            valign = "center";
          }
        ];
      };
    };

    services.hypridle = {
      enable = true;
      settings = {
        general = {
          after_sleep_cmd = "${hyprDpms}/bin/hypr-dpms on";
          before_sleep_cmd = "loginctl lock-session";
          # Must be true on this streaming box. GameMode (via Sunshine/Moonlight)
          # raises a dbus ScreenSaver inhibitor; if one arrives *after* the dpms-off
          # timeout has fired, hypridle's onResumed() sees inhibit_locks > 0 and
          # silently skips the on-resume `dpms on` — leaving every display (and the
          # Moonlight stream) stuck black until a hard power-cycle. Ignoring dbus
          # inhibits keeps the lock count at 0 so resume always turns displays back on.
          ignore_dbus_inhibit = true;
          # guard against launching a second hyprlock over an existing one
          lock_cmd = "pidof hyprlock || hyprlock";
        };
        listener = [
          {
            timeout = 900;
            on-timeout = "loginctl lock-session";
          }
          {
            timeout = 1200;
            on-timeout = "${hyprDpms}/bin/hypr-dpms off";
            on-resume = "${hyprDpms}/bin/hypr-dpms on";
          }
        ];
      };
    };
  };
}
