# Theme names darkman switches between. Mocha at night, Latte by day.
{ pkgs, config }:
{
  gtk = {
    dark = "catppuccin-mocha-mauve-standard";
    light = "catppuccin-latte-mauve-standard";
  };
  icons = {
    dark = "Papirus-Dark";
    light = "Papirus-Light";
  };
  qt = {
    link = "${config.xdg.stateHome}/qt-colors.conf";
    dark = "${pkgs.catppuccin-qt5ct}/share/qt6ct/colors/catppuccin-mocha-mauve.conf";
    light = "${pkgs.catppuccin-qt5ct}/share/qt6ct/colors/catppuccin-latte-mauve.conf";
  };
}
