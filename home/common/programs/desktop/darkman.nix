{ pkgs, config, ... }:
let
  inherit (config.custom.hyprland) cursorTheme cursorSize;
  theme = import ./theme.nix { inherit pkgs config; };
  dconfSet = "${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface";

  # libadwaita follows color-scheme on its own; GTK3, icons, cursor and Qt
  # need their names swapped explicitly.
  switchTo = mode: scheme: ''
    ${dconfSet}/color-scheme "'${scheme}'"
    ${dconfSet}/gtk-theme "'${theme.gtk.${mode}}'"
    ${dconfSet}/icon-theme "'${theme.icons.${mode}}'"
    ${dconfSet}/cursor-theme "'${cursorTheme.${mode}}'"
    ${pkgs.hyprland}/bin/hyprctl setcursor ${cursorTheme.${mode}} ${toString cursorSize}
    mkdir -p "$(dirname ${theme.qt.link})"
    ln -sfn ${theme.qt.${mode}} ${theme.qt.link}
  '';
in
{
  home.packages = with pkgs; [
    dconf
  ];

  services.darkman = {
    enable = true;
    darkModeScripts.theme = switchTo "dark" "prefer-dark";
    lightModeScripts.theme = switchTo "light" "prefer-light";
  };

  xdg.configFile."darkman/config.yaml".text = ''
    lat: 41.55
    lng: -8.42
    dbusserver: true
  '';
}
