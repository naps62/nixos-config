{ config, pkgs, ... }:
let
  inherit (config.custom.hyprland) scaled;
  c = (import ../../theme/palette.nix).mocha;
  px = n: "${toString (scaled n)}px";
in
{
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        terminal = "${pkgs.kitty}/bin/kitty";
        layer = "overlay";
        font = "FiraCode Nerd Font:size=${toString (scaled 12)}";
        icon-theme = "Papirus-Dark";
        prompt = "'󰍉  '";
        placeholder = "Search";
        lines = 10;
        width = 42;
        horizontal-pad = 20;
        vertical-pad = 16;
        inner-pad = 12;
        line-height = scaled 26;
        # dmenu pickers (screenshot) shrink to their entries.
        minimal-lines = true;
      };
      # Themed by hand rather than catppuccin.fuzzel: its include sits in [main],
      # which sorts after [colors] and would override it. Shape matches the
      # Hyprland windows.
      colors = {
        background = "${c.base}e6";
        text = "${c.text}ff";
        prompt = "${c.mauve}ff";
        placeholder = "${c.overlay1}ff";
        input = "${c.text}ff";
        match = "${c.mauve}ff";
        selection = "${c.surface0}ff";
        selection-text = "${c.text}ff";
        selection-match = "${c.mauve}ff";
        counter = "${c.overlay1}ff";
        border = "${c.mauve}ff";
      };
      border = {
        radius = 10;
        width = 2;
      };
    };
  };

  # Notifications and the notification centre (SUPER+SHIFT+N). Catppuccin's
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
