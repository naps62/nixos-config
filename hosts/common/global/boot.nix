{
  config,
  lib,
  pkgs,
  ...
}:
# How every host boots: loader, initrd and the optional splash. Start-up trims
# for services (not the boot itself) are in features/fast-boot.nix.
let
  cfg = config.custom.boot;
in
{
  options.custom.boot = {
    splash = lib.mkOption {
      type = lib.types.nullOr (
        lib.types.enum [
          "catppuccin-mocha"
          "spinner"
        ]
      );
      default = null;
      description = ''
        Plymouth theme, or null for a plain text boot. With LUKS, Plymouth also
        asks for the passphrase instead of the tty. `spinner` rather than the
        default bgrt where the firmware logo is disabled. If the splash breaks,
        pick the previous generation at the systemd-boot menu.
      '';
    };

    silent = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        With a splash, also hide systemd's status lines and the console cursor,
        so nothing but the splash shows before the session starts.
      '';
    };
  };

  config = lib.mkMerge [
    {
      boot.loader = {
        systemd-boot.enable = true;
        # Cap boot menu entries so old generations don't accumulate forever
        # (GC prunes the store; this prunes the boot entries).
        systemd-boot.configurationLimit = 20;
        efi.canTouchEfiVariables = true;
      };

      # Loaded in the initrd so mounting /boot needs no modprobe. On arrakis the
      # IPU6 camera driver stalls module loading for 10s, which held /boot and
      # everything after local-fs.target.
      boot.initrd.kernelModules = [
        "vfat"
        "nls_cp437"
        "nls_iso8859-1"
      ];
    }

    (lib.mkIf (cfg.splash != null) {
      boot = {
        plymouth = {
          enable = true;
          theme = cfg.splash;
          themePackages = lib.optional (cfg.splash == "catppuccin-mocha") (
            pkgs.catppuccin-plymouth.override { variant = "mocha"; }
          );
        };
        consoleLogLevel = if cfg.silent then 0 else 3;
        kernelParams = [
          "quiet"
        ]
        ++ lib.optional cfg.silent "loglevel=3"
        ++ [
          "udev.log_level=3"
          "systemd.show_status=${if cfg.silent then "false" else "auto"}"
        ]
        ++ lib.optional cfg.silent "vt.global_cursor_default=0";
      };
    })
  ];
}
