{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.custom.hyprland) scaled;
  tui = config.custom.hyprland.tuiCommands;
  palette = import ../../theme/palette.nix;
  c = palette.mocha;
  px = n: "${toString (scaled n)}px";

  # GTK only applies prefers-color-scheme to gtk.css, not to the stylesheets
  # Walker and swaync load, so darkman swaps between a Mocha and a Latte copy
  # (see the darkman scripts below). The CSS is written against Mocha; varsify
  # turns each Mocha hex into a variable that themeRoot fills per flavour.
  names = builtins.attrNames c;
  themeRoot = f: ":root {\n" + lib.concatMapStrings (n: "  --${n}: #${f.${n}};\n") names + "}\n";
  varsify = builtins.replaceStrings (map (n: "#${c.${n}}") names) (map (n: "var(--${n})") names);
  flavours = [
    "mocha"
    "latte"
  ];

  # Shaped like the Hyprland windows: 2px mauve border, 10px corners,
  # translucent so Hyprland's blur shows through.
  walkerCss = varsify ''
    * {
      all: unset;
      font-family: "FiraCode Nerd Font";
      font-size: ${px 14};
    }

    scrollbar {
      opacity: 0;
    }

    .normal-icons {
      -gtk-icon-size: ${px 18};
    }
    .large-icons {
      -gtk-icon-size: ${px 32};
    }

    .box-wrapper {
      background: alpha(#${c.base}, 0.9);
      border: 2px solid #${c.mauve};
      border-radius: 10px;
      padding: ${px 16};
      box-shadow: 0 12px 32px rgba(0, 0, 0, 0.45);
    }

    .input {
      background: #${c.mantle};
      color: #${c.text};
      caret-color: #${c.mauve};
      border-radius: 8px;
      padding: ${px 10} ${px 14};
      margin-bottom: ${px 10};
    }
    .input placeholder {
      color: #${c.overlay1};
    }
    .input selection {
      background: #${c.surface1};
    }

    .list {
      color: #${c.text};
    }
    .item-box {
      border-radius: 8px;
      padding: ${px 8} ${px 12};
    }
    .item-box > * {
      margin-right: ${px 4};
    }
    child:selected .item-box,
    row:selected .item-box {
      background: #${c.surface0};
      box-shadow: inset 3px 0 0 #${c.mauve};
    }
    .item-subtext {
      font-size: ${px 12};
      color: #${c.subtext0};
    }
    .item-image-text {
      font-size: ${px 28};
    }

    .placeholder,
    .elephant-hint,
    .preview-box {
      color: #${c.subtext0};
    }
    .preview {
      border: 1px solid #${c.surface1};
      border-radius: 8px;
      color: #${c.text};
    }

    .calc .item-text {
      font-size: ${px 22};
      color: #${c.mauve};
    }

    .keybinds {
      padding-top: ${px 10};
      border-top: 1px solid #${c.surface0};
      font-size: ${px 12};
      color: #${c.subtext0};
    }
    .keybind-bind {
      opacity: 0.5;
    }
    .keybind-label {
      padding: 1px 4px;
      border-radius: 4px;
      border: 1px solid #${c.surface1};
    }

    popover {
      background: #${c.mantle};
      border: 1px solid #${c.surface1};
      border-radius: 10px;
      padding: ${px 8};
    }

    .error {
      padding: ${px 10};
      border-radius: 8px;
      background: #${c.red};
      color: #${c.crust};
    }
  '';

  swayncCss =
    varsify (builtins.readFile "${config.catppuccin.sources.swaync}/mocha.css")
    + varsify ''

      * {
        font-family: "FiraCode Nerd Font";
        font-size: ${px 13};
      }

      /* Border on the inner box, where the urgency class lives. */
      .notification-background {
        margin: 4px 8px;
        border-radius: 10px;
        background: alpha(#${c.base}, 0.88);
        box-shadow: none;
      }
      .notification-background .notification {
        border-radius: 10px;
        box-shadow: inset 0 0 0 2px #${c.mauve};
      }
      .notification-background .notification.low {
        box-shadow: inset 0 0 0 2px #${c.surface1};
      }
      .notification-background .notification.critical {
        box-shadow: inset 0 0 0 2px #${c.red};
      }
      .notification-content .summary {
        font-weight: bold;
      }
      .notification-content .time {
        font-size: ${px 11};
      }
      .notification-background .close-button,
      .notification .notification-action {
        transition: background-color 150ms ease-out, color 150ms ease-out, box-shadow 150ms ease-out;
      }
      .notification-background .close-button {
        border-radius: 999px;
        color: #${c.text};
        background-color: #${c.surface1};
      }
      .notification-background .close-button:hover {
        color: #${c.crust};
        background-color: #${c.red};
      }
      .notification .notification-action:hover {
        background-color: #${c.surface1};
        box-shadow: inset 0 0 0 1px #${c.mauve};
      }

      .control-center {
        border-radius: 10px;
        background-color: alpha(#${c.base}, 0.92);
        box-shadow: inset 0 0 0 2px #${c.mauve};
      }
      .control-center .notification-background {
        background: #${c.mantle};
      }
      .control-center .notification-background .notification,
      .control-center .notification-background .notification.low {
        box-shadow: inset 0 0 0 1px #${c.surface1};
      }
      .control-center .notification-background .notification.critical {
        box-shadow: inset 0 0 0 2px #${c.red};
      }
      .control-center .widget-title > label {
        font-size: ${px 18};
        font-weight: bold;
      }
      .widget-dnd > switch:checked {
        background: #${c.mauve};
      }
      .widget-mpris-player {
        border-radius: 10px;
      }

      .widget-buttons-grid {
        padding: ${px 6} 0;
      }
      .widget-buttons-grid > flowbox > flowboxchild > button {
        margin: ${px 4};
        padding: ${px 10} 0;
        border-radius: 8px;
        background: #${c.surface0};
        color: #${c.text};
      }
      .widget-buttons-grid > flowbox > flowboxchild > button label {
        font-size: ${px 20};
      }
      .widget-buttons-grid > flowbox > flowboxchild > button:hover {
        background: #${c.surface1};
      }
      .widget-buttons-grid > flowbox > flowboxchild > button.active {
        background: #${c.mauve};
        color: #${c.crust};
      }

      .widget-volume,
      .widget-slider {
        padding: ${px 4} 0;
      }
      .widget-volume label,
      .widget-slider label {
        color: #${c.mauve};
        font-size: ${px 18};
        padding: 0 ${px 8};
      }
      .widget-volume trough highlight,
      .widget-slider trough highlight {
        background: #${c.mauve};
      }
      trough slider {
        background-color: #${c.mauve};
      }
    '';

  wpctl = "${pkgs.wireplumber}/bin/wpctl";
  swayncClient = "${pkgs.swaynotificationcenter}/bin/swaync-client";
  # Close the centre, then start the app detached so it outlives the click.
  closeAnd = cmd: "${swayncClient} -cp; ${pkgs.util-linux}/bin/setsid --fork ${cmd}";
  # Hibernate needs a swap device big enough for RAM; say so if it fails.
  hibernate = pkgs.writeShellScript "swaync-hibernate" ''
    if ! out=$(${pkgs.systemd}/bin/systemctl hibernate 2>&1); then
      ${pkgs.libnotify}/bin/notify-send -a System "Hibernate failed" "$out"
    fi
  '';

  # Hot corner: rest the pointer in the bottom-right corner for 200ms to
  # toggle the notification centre. waygaps maps a 6px layer surface there.
  # The patch fixes two waygaps bugs that Hyprland 0.57 turns into protocol
  # errors: a shm pool sized 4x its memfd, and destroying a buffer twice.
  waygaps = inputs.waygaps.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (o: {
    patches = (o.patches or [ ]) ++ [ ./waygaps-hyprland.patch ];
  });
  # hot-dwell enter|leave <name> [command...]. waygaps runs enter and leave
  # in separate shells; leave kills the pending timer.
  hotDwell = pkgs.writeShellScript "hot-dwell" ''
    pidfile="$XDG_RUNTIME_DIR/hot-dwell-$2.pid"
    case "$1" in
      enter)
        shift 2
        ${pkgs.coreutils}/bin/sleep 0.2 &
        echo $! > "$pidfile"
        wait $! && exec "$@"
        ;;
      leave)
        [ -f "$pidfile" ] && kill "$(cat "$pidfile")" 2>/dev/null
        rm -f "$pidfile"
        ;;
    esac
  '';
  hotZone = name: command: [
    [ "enter" "${hotDwell} enter ${name} ${command}" ]
    [ "leave" "${hotDwell} leave ${name}" ]
  ];
  overviewMargin = config.custom.hyprland.overviewEdgeMargin;
  hyprctl = "${pkgs.hyprland}/bin/hyprctl";
  waygapsConfig = (pkgs.formats.toml { }).generate "waygaps.toml" (
    {
      notifications = {
        anchor = "bottom-right";
        size = 6;
        commands = hotZone "notifications" "${swayncClient} -t -sw";
      };
    }
    // lib.optionalAttrs (overviewMargin != null) {
      overview = {
        anchor = "top";
        size = 6;
        start-margin = overviewMargin;
        end-margin = overviewMargin;
        commands = hotZone "overview" "${hyprctl} eval 'overview_toggle()'";
      };
    }
  );

  cfgDir = config.xdg.configHome;
  # The previous generation managed themes/catppuccin as a real directory;
  # an empty leftover would make ln put the link inside it.
  dropOldThemeDir = "[ -d ${cfgDir}/walker/themes/catppuccin ] && [ ! -L ${cfgDir}/walker/themes/catppuccin ] && rmdir ${cfgDir}/walker/themes/catppuccin || true";
  # Walker only restarts when the flavour changed; at login it is usually
  # already right, and a restart delays the launcher by seconds.
  switchTo = flavour: ''
    ${dropOldThemeDir}
    [ "$(readlink ${cfgDir}/walker/themes/catppuccin)" = ${cfgDir}/walker/themes/catppuccin-${flavour} ] || changed=1
    ln -sfn ${cfgDir}/walker/themes/catppuccin-${flavour} ${cfgDir}/walker/themes/catppuccin
    ln -sfn ${cfgDir}/swaync/style-${flavour}.css ${cfgDir}/swaync/style.css
    ${pkgs.swaynotificationcenter}/bin/swaync-client --reload-css || true
    [ -z "''${changed:-}" ] || ${pkgs.systemd}/bin/systemctl --user try-restart walker.service || true
  '';
in
{
  # Launcher (SUPER+space) and the dmenu for the screenshot picker. Walker is
  # the UI; elephant is the backend that indexes apps, clipboard, files, etc.
  # Prefixes: = calc, : clipboard, / files, $ windows, . symbols, @ web.
  services.elephant.enable = true;
  services.walker = {
    enable = true;
    systemd.enable = true;
    settings = {
      close_when_open = true;
      click_to_close = true;
      selection_wrap = true;
      hide_quick_activation = true;
      placeholders.default = {
        input = "Search";
        list = "No results";
      };
      providers = {
        default = [
          "desktopapplications"
          "calc"
          "websearch"
        ];
        empty = [ "desktopapplications" ];
        max_results = 50;
      };
      # A symlink darkman points at catppuccin-mocha or catppuccin-latte.
      theme = "catppuccin";
    };
  };

  # Notifications and the notification centre (SUPER+N). Styled by swayncCss;
  # style.css is a symlink darkman points at the Mocha or Latte copy.
  services.swaync = {
    enable = true;
    settings = {
      # Bottom-right, next to the hot corner that opens the centre.
      positionX = "right";
      positionY = "bottom";
      control-center-positionX = "right";
      control-center-positionY = "bottom";
      layer = "overlay";
      control-center-layer = "overlay";
      layer-shell = true;
      cssPriority = "user";
      notification-window-width = scaled 380;
      notification-icon-size = scaled 48;
      notification-body-image-height = scaled 120;
      notification-body-image-width = scaled 240;
      control-center-width = scaled 440;
      control-center-margin-top = 8;
      control-center-margin-bottom = 8;
      control-center-margin-right = 8;
      # fit-to-screen stretches the centre to full height. A fixed height
      # clips the buttons: swaync sizes the inner box to it, before padding.
      # -1 fits the content, anchored at the bottom.
      fit-to-screen = false;
      control-center-height = -1;
      timeout = 6;
      timeout-low = 4;
      timeout-critical = 0;
      transition-time = 200;
      hide-on-clear = true;
      hide-on-action = true;
      image-visibility = "when-available";
      widgets = [
        "title"
        "notifications"
        "dnd"
        "mpris"
        "volume"
        "slider#mic"
        "buttons-grid"
      ];
      widget-config = {
        # Grow with the list instead of scrolling inside a fixed slot.
        notifications.vexpand = false;
        title = {
          text = "Notifications";
          clear-all-button = true;
          button-text = "Clear all";
        };
        dnd.text = "Do not disturb";
        mpris = {
          image-size = scaled 64;
          autohide = true;
        };
        volume.label = "󰕾";
        "slider#mic" = {
          label = "󰍬";
          cmd_getter = "${wpctl} get-volume @DEFAULT_AUDIO_SOURCE@ | ${pkgs.gawk}/bin/awk '{print int($2*100)}'";
          cmd_setter = "${wpctl} set-volume @DEFAULT_AUDIO_SOURCE@ $value%";
        };
        buttons-grid = {
          buttons-per-row = 7;
          actions = [
            {
              label = "󰑐";
              command = "${pkgs.wpaperd}/bin/wpaperctl next";
            }
            {
              label = "󰸉";
              command = closeAnd config.custom.hyprland.wallpaperPickCommand;
            }
            {
              label = "󰂯";
              command = closeAnd tui.bluetui;
            }
            {
              label = "󰖩";
              command = closeAnd tui.impala;
            }
            {
              label = "󰕾";
              command = closeAnd tui.wiremix;
            }
            {
              label = "󰌾";
              command = closeAnd "${pkgs.systemd}/bin/loginctl lock-session";
            }
            {
              label = "󰤄";
              command = closeAnd (toString hibernate);
            }
          ];
        };
      };
    };
  };

  # swayosd: the on-screen volume/brightness/caps-lock popup. Noctalia drew this
  # before; without it the XF86 keys still work but give no feedback, which reads
  # as "the keys are dead". swayosd-client does the change *and* the popup, so the
  # binds in default.nix call it instead of wpctl/brightnessctl directly.
  services.swayosd = {
    enable = true;
    topMargin = 0.85;
    stylePath = pkgs.writeText "swayosd-style.css" ''
      window#osd {
        padding: 12px 20px;
        border-radius: 12px;
        border: 1px solid #${c.surface1};
        background: alpha(#${c.base}, 0.94);
      }

      window#osd #container { margin: 12px; }

      window#osd image,
      window#osd label { color: #${c.text}; }

      window#osd progressbar:disabled { opacity: 0.5; }

      window#osd trough {
        min-height: 6px;
        border-radius: 6px;
        background: #${c.surface0};
      }

      window#osd progress {
        min-height: 6px;
        border-radius: 6px;
        background: #${c.mauve};
      }
    '';
  };

  services.hyprpolkitagent.enable = true;

  systemd.user.services.hotcorner = {
    Unit = {
      Description = "Hot corners";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Install.WantedBy = [ "graphical-session.target" ];
    Service = {
      ExecStart = "${waygaps}/bin/waygaps -c ${waygapsConfig}";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };

  xdg.configFile = lib.mergeAttrsList (
    map (f: {
      "walker/themes/catppuccin-${f}/style.css".text = themeRoot palette.${f} + walkerCss;
      "swaync/style-${f}.css".text = themeRoot palette.${f} + swayncCss;
    }) flavours
  );

  services.darkman = {
    darkModeScripts.launcher-notifications = switchTo "mocha";
    lightModeScripts.launcher-notifications = switchTo "latte";
  };

  # darkman sets these on start; this covers the first login before it does.
  home.activation.catppuccinLinks = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    ${dropOldThemeDir}
    [ -e ${cfgDir}/walker/themes/catppuccin ] || run ln -sfn ${cfgDir}/walker/themes/catppuccin-mocha ${cfgDir}/walker/themes/catppuccin
    [ -e ${cfgDir}/swaync/style.css ] || run ln -sfn ${cfgDir}/swaync/style-mocha.css ${cfgDir}/swaync/style.css
  '';
}
