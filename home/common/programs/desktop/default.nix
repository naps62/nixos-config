{
  pkgs,
  config,
  ...
}:
let
  theme = config.custom.theme;
  qtLink = "${config.xdg.stateHome}/qt-colors.conf";
  gtkTheme =
    variant:
    pkgs.catppuccin-gtk.override {
      accents = [ theme.accent ];
      inherit variant;
    };
  qtConf = ''
    [Appearance]
    style=Fusion
    custom_palette=true
    color_scheme_path=${qtLink}
  '';
in
{
  imports = [
    ./darkman.nix
    ./udiskie.nix
    ./nautilus.nix
    # mpv is installed by programs.mpv there, not as a bare package here.
    ../mpv.nix
  ];

  home = {
    packages = with pkgs; [
      # various
      google-chrome
      imv
      pavucontrol
      libsForQt5.qt5ct
      kdePackages.qt6ct
      nwg-look
      jq
      ffmpeg
      unzip

      # networking
      networkmanagerapplet
      mtr
      dnsutils

      # darkman's day theme; the night one comes in through gtk.theme
      (gtkTheme theme.flavour.light)
      catppuccin-qt5ct
    ];
  };

  # Themed by catppuccin.zathura (home/common/theme).
  programs.zathura.enable = true;

  # Mocha is the default; darkman swaps in Latte by day (see ./darkman.nix).
  gtk = {
    enable = true;
    theme = {
      name = theme.names.gtk.dark;
      package = gtkTheme theme.flavour.dark;
    };
    iconTheme = {
      name = theme.names.icons.dark;
      package = pkgs.catppuccin-papirus-folders.override {
        flavor = theme.flavour.dark;
        inherit (theme) accent;
      };
    };
  };

  # qt5ct/qt6ct read the colour scheme through a symlink that darkman points at
  # the Mocha or Latte file. QT_QPA_PLATFORMTHEME=qt6ct is set in the Hyprland
  # env block; Fusion is the style that fully honours a custom palette.
  xdg.configFile = {
    "qt5ct/qt5ct.conf".text = qtConf;
    "qt6ct/qt6ct.conf".text = qtConf;
  };
  custom.theme.links.qt = {
    path = qtLink;
    inherit (theme.names.qt) dark light;
  };
}
