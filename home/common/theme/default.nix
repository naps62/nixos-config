# Palette, per-mode theme names, and the darkman scripts that swap them. Read
# colours from config.custom.theme.colors, never by importing ./palette.nix.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.custom.theme;
  inherit (lib) mkOption types;

  modes = {
    dark = "prefer-dark";
    light = "prefer-light";
  };

  # Everything an onSwitch script gets to know about the mode it switches to.
  modeInfo = mode: {
    inherit mode;
    scheme = modes.${mode};
    flavour = cfg.flavour.${mode};
    colors = cfg.colors.${mode};
  };

  linkScript =
    mode: l:
    let
      target = l.${mode};
    in
    ''
      ${l.setup}
      mkdir -p "$(dirname ${l.path})"
      changed=
      [ "$(readlink ${l.path})" = ${target} ] || changed=1
      ln -sfn ${target} ${l.path}
    ''
    + lib.optionalString (l.reload != "") (
      if l.reloadOnlyIfChanged then
        ''
          if [ -n "$changed" ]; then
          ${l.reload}
          fi
        ''
      else
        l.reload
    );

  scriptsFor =
    mode:
    lib.mapAttrs (_: linkScript mode) cfg.links // lib.mapAttrs (_: f: f (modeInfo mode)) cfg.onSwitch;

  linkModule = types.submodule {
    options = {
      path = mkOption {
        type = types.str;
        description = "Absolute path of the symlink darkman repoints.";
      };
      dark = mkOption {
        type = types.str;
        description = "Link target in dark mode, also the first-login default.";
      };
      light = mkOption {
        type = types.str;
        description = "Link target in light mode.";
      };
      setup = mkOption {
        type = types.lines;
        default = "";
        description = "Shell run before the link is made, at switch and at activation.";
      };
      reload = mkOption {
        type = types.lines;
        default = "";
        description = "Shell run after the link moves, to restyle a running program.";
      };
      reloadOnlyIfChanged = mkOption {
        type = types.bool;
        default = false;
        description = "Skip the reload when the link already pointed at the target.";
      };
    };
  };
in
{
  imports = [
    inputs.catppuccin.homeModules.catppuccin
    ./cursor.nix
  ];

  options.custom.theme = {
    palette = mkOption {
      type = types.attrs;
      readOnly = true;
      default = import ./palette.nix;
      description = "Every Catppuccin flavour, as bare hex without '#'.";
    };

    accent = mkOption {
      type = types.str;
      default = "mauve";
      description = "Catppuccin accent for the GTK, icon and Qt themes.";
    };

    flavour = {
      dark = mkOption {
        type = types.str;
        default = "mocha";
      };
      light = mkOption {
        type = types.str;
        default = "latte";
      };
    };

    colors = mkOption {
      type = types.attrs;
      readOnly = true;
      default = {
        dark = cfg.palette.${cfg.flavour.dark};
        light = cfg.palette.${cfg.flavour.light};
        # For things darkman never restyles (Hyprland borders, hyprlock, OSD).
        fixed = cfg.palette.${cfg.flavour.dark};
      };
      description = "Palette of each mode, plus `fixed` for unswitched consumers.";
    };

    names = mkOption {
      type = types.attrs;
      readOnly = true;
      default =
        let
          f = cfg.flavour;
          qtDir = "${pkgs.catppuccin-qt5ct}/share/qt6ct/colors";
        in
        {
          gtk = {
            dark = "catppuccin-${f.dark}-${cfg.accent}-standard";
            light = "catppuccin-${f.light}-${cfg.accent}-standard";
          };
          icons = {
            dark = "Papirus-Dark";
            light = "Papirus-Light";
          };
          qt = {
            dark = "${qtDir}/catppuccin-${f.dark}-${cfg.accent}.conf";
            light = "${qtDir}/catppuccin-${f.light}-${cfg.accent}.conf";
          };
        };
      description = "Theme names and files darkman switches between.";
    };

    links = mkOption {
      type = types.attrsOf linkModule;
      default = { };
      description = ''
        Symlinks darkman points at a dark or light file. Each entry becomes a
        darkman script of the same name and a first-login fallback that links
        the dark target when nothing is there yet.
      '';
    };

    onSwitch = mkOption {
      type = types.attrsOf (types.functionTo types.lines);
      default = { };
      description = ''
        Darkman scripts that are not a plain symlink. Each is called with
        { mode, scheme, flavour, colors } and returns shell.
      '';
    };
  };

  config = {
    # Ports are opted into one by one: kitty, tmux, swaync, walker,
    # hyprlock and the GTK side are themed by hand from custom.theme instead.
    catppuccin = {
      enable = true;
      autoEnable = false;
      flavor = cfg.flavour.dark;
      inherit (cfg) accent;

      bat.enable = true;
      btop.enable = true;
      zathura.enable = true;
    };

    programs.bat.enable = true;
    programs.btop.enable = true;

    services.darkman = {
      darkModeScripts = scriptsFor "dark";
      lightModeScripts = scriptsFor "light";
    };

    # darkman sets these on start; this covers the first login before it does.
    home.activation.themeLinks = lib.hm.dag.entryAfter [ "linkGeneration" ] (
      lib.concatMapStrings (l: ''
        ${l.setup}
        [ -e ${l.path} ] || { run mkdir -p "$(dirname ${l.path})"; run ln -sfn ${l.dark} ${l.path}; }
      '') (lib.attrValues cfg.links)
    );
  };
}
