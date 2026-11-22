{
  pkgs,
  config,
  lib,
  ...
}:
let
  cfg = config.custom.theme.cursor;
  # Both flavours, so darkman can swap between them at runtime.
  catppuccinCursors = pkgs.symlinkJoin {
    name = "catppuccin-cursors-mocha-latte";
    paths = with pkgs.catppuccin-cursors; [
      mochaDark
      latteLight
    ];
  };
in
{
  options.custom.theme.cursor = {
    size = lib.mkOption {
      type = lib.types.int;
      default = 24;
      description = "Cursor size for XCURSOR_SIZE and HYPRCURSOR_SIZE.";
    };
    package = lib.mkOption {
      type = lib.types.package;
      default = catppuccinCursors;
      defaultText = lib.literalMD "Catppuccin Mocha and Latte cursors";
      description = "Package providing name.dark and name.light under share/icons.";
    };
    name = {
      dark = lib.mkOption {
        type = lib.types.str;
        default = "catppuccin-mocha-dark-cursors";
        description = "Cursor theme darkman selects in dark mode.";
      };
      light = lib.mkOption {
        type = lib.types.str;
        default = "catppuccin-latte-light-cursors";
        description = "Cursor theme darkman selects in light mode.";
      };
    };
  };

  config = {
    home.packages = [
      cfg.package
    ];

    home.pointerCursor = {
      enable = true;
      inherit (cfg) package size;
      name = cfg.name.dark;
    };

    gtk.cursorTheme = {
      inherit (cfg) package size;
      name = cfg.name.dark;
    };

    home.sessionVariables = {
      HYPRCURSOR_THEME = cfg.name.dark;
      HYPRCURSOR_SIZE = cfg.size;
      XCURSOR_THEME = cfg.name.dark;
      XCURSOR_SIZE = cfg.size;
    };

    dconf.enable = true;
  };
}
