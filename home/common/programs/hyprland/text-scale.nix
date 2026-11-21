# Monitors at `scale = 1` give native-Wayland GTK/Qt no scaling, so text is
# scaled per toolkit. kitty, Electron apps, eww and cursors have their own knobs.
{ config, lib, ... }:
let
  inherit (config.custom.hyprland) textScale;
in
{
  options.custom.hyprland = {
    textScale = lib.mkOption {
      type = lib.types.float;
      default = 1.0;
      example = 1.5;
      description = "Multiplier for UI font sizes in GTK, Qt, swaync and walker.";
    };
    scaled = lib.mkOption {
      type = lib.types.functionTo lib.types.int;
      readOnly = true;
      default = base: builtins.floor (base * textScale + 0.5);
      description = "Multiplies a base size by textScale, rounded to an integer.";
    };
  };

  config = lib.mkIf (textScale != 1.0) {
    dconf.settings."org/gnome/desktop/interface".text-scaling-factor = textScale;

    wayland.windowManager.hyprland.extraConfig = ''
      hl.env("QT_FONT_DPI", "${toString (builtins.floor (96 * textScale + 0.5))}")
    '';
  };
}
