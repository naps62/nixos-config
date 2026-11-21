{ config, pkgs, ... }:
let
  inherit (config.custom.hyprland) scaled;
  c = (import ../../theme/palette.nix).mocha;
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
        lines = 12;
        width = 40;
        inner-pad = 8;
      };
      border = {
        radius = 12;
        width = 1;
      };
    };
  };

  services.mako = {
    enable = true;
    # Themed by hand rather than catppuccin.mako: its include sorts after
    # background-color and would undo the translucency. Shape matches the
    # Hyprland windows (2px border, 10px corners, 8px from the screen edge).
    settings = {
      font = "FiraCode Nerd Font ${toString (scaled 11)}";
      background-color = "#${c.base}f2";
      text-color = "#${c.text}";
      border-color = "#${c.mauve}";
      progress-color = "over #${c.surface0}";
      border-radius = 10;
      border-size = 2;
      width = scaled 360;
      padding = "12,16";
      margin = "8";
      outer-margin = "4";
      icon-path = "${pkgs.papirus-icon-theme}/share/icons/Papirus-Dark";
      max-icon-size = scaled 48;
      format = "<span size='small' foreground='#${c.subtext0}'>%a</span>\\n<b>%s</b>\\n%b";
      max-visible = 4;
      group-by = "app-name";
      default-timeout = 6000;
      anchor = "top-right";
      layer = "overlay";

      "urgency=low" = {
        border-color = "#${c.surface1}";
        default-timeout = 4000;
      };
      "urgency=critical" = {
        border-color = "#${c.red}";
        default-timeout = 0;
      };
      # Grouped notifications show a count instead of repeating the app name.
      grouped = {
        format = "<span size='small' foreground='#${c.subtext0}'>%a · %g</span>\\n<b>%s</b>\\n%b";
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
}
