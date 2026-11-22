{ config, lib, ... }:
# The LUKS passphrase is the login. NEVER enable without full-disk encryption:
# power-on would land on an open desktop. gnome-keyring is no longer unlocked
# at login, so it asks for its password once per boot.
let
  cfg = config.custom.luksAutoLogin;
in
{
  options.custom.luksAutoLogin.enable = lib.mkEnableOption "auto-login into Hyprland after the LUKS unlock";

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.boot.initrd.luks.devices != { };
        message = "custom.luksAutoLogin needs a LUKS-encrypted root; this host has no boot.initrd.luks.devices.";
      }
    ];

    services.displayManager = {
      autoLogin = {
        enable = true;
        user = "naps62";
      };
      defaultSession = lib.mkDefault "hyprland";
    };
  };
}
