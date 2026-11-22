{
  inputs,
  ...
}:
{
  imports = [
    # Framework Laptop 13 Pro (Intel Core Ultra Series 3, Panther Lake).
    # Brings fwupd, fprintd, iio sensors, nvme.noacpi=1 and a >= 6.17 kernel.
    inputs.hardware.nixosModules.framework-intel-core-ultra-series3
    inputs.disko.nixosModules.disko
    ./disko.nix
    ./hardware-configuration.nix
    ../common/global
    ../common/features/user.nix
    ../common/features/laptop.nix
    ../common/features/networking.nix
    ../common/features/iwd.nix
    ../common/features/localsend.nix
    ../common/features/gpu/intel-graphics.nix
    ../common/features/display
    ../common/features/pipewire.nix
    ../common/features/docker.nix
    ../common/features/appimage.nix
    ../common/features/flatpak.nix
    ../common/features/fonts.nix
    ../common/features/kdeconnect.nix
    ../common/features/nix-ld.nix
    ../common/features/bluetooth.nix
    ../common/features/ledger.nix
    ../common/features/smb-mounts.nix
    ../common/features/transmission.nix
    ../common/features/udisks.nix
    ../common/features/yolo-cache.nix
    ../common/features/home
    ../common/features/fast-boot.nix
    ../common/features/boot-splash.nix
  ];

  networking.hostName = "fw";

  # LUKS passphrase doubles as the login; see display/luks-autologin.nix.
  custom.luksAutoLogin.enable = true;

  # Same NAS and yolo shares as arrakis, over the wg-home VPN.
  custom.smbMounts = [
    {
      server = "10.6.10.45";
      share = "media";
      mountPoint = "/mnt/media";
    }
    {
      server = "10.7.10.2";
      share = "home";
      mountPoint = "/mnt/yolo";
    }
  ];

  users.users.naps62.extraGroups = [ "video" ];

  # Lid closed: suspend, then hibernate after 2h so a forgotten laptop never
  # drains flat. Needs the LUKS swap partition from disko.nix, at least as big
  # as RAM. systemd's initrd finds the hibernation image on its own.
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend-then-hibernate";
    HandleLidSwitchExternalPower = "suspend";
  };
  systemd.sleep.settings.Sleep.HibernateDelaySec = "2h";

  # Set explicitly even though the Framework module defaults them on.
  services.fprintd.enable = true;
  services.fwupd.enable = true;
}
