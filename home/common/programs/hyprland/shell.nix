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
    settings = {
      font = "FiraCode Nerd Font ${toString (scaled 11)}";
      border-radius = 12;
      border-size = 1;
      width = scaled 300;
      padding = "14";
      margin = "12";
      default-timeout = 6000;
      anchor = "top-right";
      layer = "overlay";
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
