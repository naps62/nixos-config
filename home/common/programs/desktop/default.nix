{
  pkgs,
  config,
  ...
}:
let
  theme = import ./theme.nix { inherit pkgs config; };
  gtkTheme =
    variant:
    pkgs.catppuccin-gtk.override {
      accents = [ "mauve" ];
      inherit variant;
    };
  qtConf = ''
    [Appearance]
    style=Fusion
    custom_palette=true
    color_scheme_path=${theme.qt.link}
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
      (gtkTheme "latte")
      catppuccin-qt5ct
    ];
  };

  # Themed by catppuccin.zathura (home/common/theme).
  programs.zathura.enable = true;

  # Mocha is the default; darkman swaps in Latte by day (see ./darkman.nix).
  gtk = {
    enable = true;
    theme = {
      name = theme.gtk.dark;
      package = gtkTheme "mocha";
    };
    iconTheme = {
      name = theme.icons.dark;
      package = pkgs.catppuccin-papirus-folders.override {
        flavor = "mocha";
        accent = "mauve";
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
}
