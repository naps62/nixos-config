{ pkgs, ... }:
{
  imports = [ ./desktop/spicetify.nix ];

  home.packages = with pkgs; [
    obsidian
    obs-studio
    kooha
    gimp
    font-manager
    xournalpp
    remmina
    slack
    signal-desktop
    zoom-us
    bun
  ];
}
