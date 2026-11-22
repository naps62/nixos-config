{ config, lib, pkgs, site, ... }:
# The LUKS passphrase is the login. NEVER enable without full-disk encryption:
# power-on would land on an open desktop. gnome-keyring unlocks only if its
# password equals the LUKS passphrase; otherwise it asks once per boot.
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
        user = site.user;
      };
      defaultSession = lib.mkDefault "hyprland";
    };

    # Services get a private session keyring by default, which hides root's
    # user keyring from pam_systemd_loadkey. Link it in.
    systemd.services.display-manager.serviceConfig.KeyringMode = "shared";

    # systemd-cryptsetup leaves the passphrase in root's kernel keyring as
    # "cryptsetup" for ~2.5 min; hand it to gnome-keyring as the login password.
    security.pam.services.sddm-autologin.rules.auth = {
      systemd_loadkey = {
        order = 10250;
        control = "optional";
        modulePath = "${config.systemd.package}/lib/security/pam_systemd_loadkey.so";
      };
      gnome_keyring = {
        order = 10260;
        control = "optional";
        modulePath = "${pkgs.gnome-keyring}/lib/security/pam_gnome_keyring.so";
      };
    };
  };
}
