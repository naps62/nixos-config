{ config, pkgs, ... }:
let
  inherit (config.custom.hyprland) scaled;
  c = (import ../../theme/palette.nix).mocha;
  px = n: "${toString (scaled n)}px";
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
    };
    # Catppuccin Mocha, shaped like the Hyprland windows: 2px mauve border,
    # 10px corners, translucent so Hyprland's blur shows through.
    theme = {
      name = "catppuccin";
      style = ''
        @define-color base #${c.base};
        @define-color mantle #${c.mantle};
        @define-color surface0 #${c.surface0};
        @define-color surface1 #${c.surface1};
        @define-color overlay1 #${c.overlay1};
        @define-color text #${c.text};
        @define-color subtext0 #${c.subtext0};
        @define-color mauve #${c.mauve};
        @define-color red #${c.red};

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
          background: alpha(@base, 0.9);
          border: 2px solid @mauve;
          border-radius: 10px;
          padding: ${px 16};
          box-shadow: 0 12px 32px alpha(#${c.crust}, 0.6);
        }

        .input {
          background: @mantle;
          color: @text;
          caret-color: @mauve;
          border-radius: 8px;
          padding: ${px 10} ${px 14};
          margin-bottom: ${px 10};
        }
        .input placeholder {
          color: @overlay1;
        }
        .input selection {
          background: @surface1;
        }

        .list {
          color: @text;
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
          background: @surface0;
          box-shadow: inset 3px 0 0 @mauve;
        }
        .item-subtext {
          font-size: ${px 12};
          color: @subtext0;
        }
        .item-image-text {
          font-size: ${px 28};
        }

        .placeholder,
        .elephant-hint,
        .preview-box {
          color: @subtext0;
        }
        .preview {
          border: 1px solid @surface1;
          border-radius: 8px;
          color: @text;
        }

        .calc .item-text {
          font-size: ${px 22};
          color: @mauve;
        }

        .keybinds {
          padding-top: ${px 10};
          border-top: 1px solid @surface0;
          font-size: ${px 12};
          color: @subtext0;
        }
        .keybind-bind {
          opacity: 0.5;
        }
        .keybind-label {
          padding: 1px 4px;
          border-radius: 4px;
          border: 1px solid @surface1;
        }

        popover {
          background: @mantle;
          border: 1px solid @surface1;
          border-radius: 10px;
          padding: ${px 8};
        }

        .error {
          padding: ${px 10};
          border-radius: 8px;
          background: @red;
          color: #${c.crust};
        }
      '';
    };
  };

  # Notifications and the notification centre (SUPER+N). Catppuccin's
  # Mocha stylesheet is imported, then reshaped to match the Hyprland windows:
  # 2px mauve border, 10px corners, translucent so Hyprland's blur shows.
  services.swaync = {
    enable = true;
    settings = {
      positionX = "right";
      positionY = "top";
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
      fit-to-screen = true;
      timeout = 6;
      timeout-low = 4;
      timeout-critical = 0;
      transition-time = 200;
      hide-on-clear = true;
      hide-on-action = true;
      image-visibility = "when-available";
      widgets = [
        "title"
        "dnd"
        "mpris"
        "notifications"
      ];
      widget-config = {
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
      };
    };
    style = ''
      @import "${config.catppuccin.sources.swaync}/mocha.css";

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
    '';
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
}
