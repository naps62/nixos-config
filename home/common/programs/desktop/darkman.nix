{ pkgs, config, ... }:
let
  inherit (config.custom.theme) names cursor;
  dconfSet = "${pkgs.dconf}/bin/dconf write /org/gnome/desktop/interface";
in
{
  home.packages = with pkgs; [
    dconf
  ];

  services.darkman.enable = true;

  # libadwaita follows color-scheme on its own; GTK3, icons and the cursor
  # need their names swapped explicitly.
  custom.theme.onSwitch.theme =
    { mode, scheme, ... }:
    ''
      ${dconfSet}/color-scheme "'${scheme}'"
      ${dconfSet}/gtk-theme "'${names.gtk.${mode}}'"
      ${dconfSet}/icon-theme "'${names.icons.${mode}}'"
      ${dconfSet}/cursor-theme "'${cursor.name.${mode}}'"
      ${pkgs.hyprland}/bin/hyprctl setcursor ${cursor.name.${mode}} ${toString cursor.size}
    '';

  xdg.configFile."darkman/config.yaml".text = ''
    lat: 41.55
    lng: -8.42
    dbusserver: true
  '';
}
