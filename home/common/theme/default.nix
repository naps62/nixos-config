{ inputs, ... }:
let
  palette = import ./palette.nix;
in
{
  imports = [ inputs.catppuccin.homeModules.catppuccin ];

  # Ports are opted into one by one: kitty, tmux, eww, hyprlock and the GTK
  # side are themed by hand from ./palette.nix instead.
  catppuccin = {
    enable = true;
    autoEnable = false;
    flavor = "mocha";
    inherit (palette) accent;

    bat.enable = true;
    btop.enable = true;
    fuzzel.enable = true;
    mako.enable = true;
    yazi.enable = true;
    zathura.enable = true;
  };

  programs.bat.enable = true;
  programs.btop.enable = true;
}
