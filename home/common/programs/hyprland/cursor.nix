{ pkgs, config, ... }:
let
  cfg = config.custom.hyprland;
  # Both flavours, so darkman can swap between them at runtime.
  catppuccinCursors = pkgs.symlinkJoin {
    name = "catppuccin-cursors-mocha-latte";
    paths = with pkgs.catppuccin-cursors; [
      mochaDark
      latteLight
    ];
  };
  cursorPackage = if cfg.cursorPackage != null then cfg.cursorPackage else catppuccinCursors;
  cursorSize = cfg.cursorSize;
in
{
  home.packages = [
    cursorPackage
  ];

  home.pointerCursor = {
    enable = true;
    package = cursorPackage;
    name = cfg.cursorTheme.dark;
    size = cursorSize;
  };

  gtk.cursorTheme = {
    package = cursorPackage;
    name = cfg.cursorTheme.dark;
    size = cursorSize;
  };

  home.sessionVariables = {
    HYPRCURSOR_THEME = cfg.cursorTheme.dark;
    HYPRCURSOR_SIZE = cursorSize;
    XCURSOR_THEME = cfg.cursorTheme.dark;
    XCURSOR_SIZE = cursorSize;
  };

  dconf.enable = true;
}
