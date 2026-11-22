{ config, lib, ... }:
# Boot-time trims for machines a person sits in front of (not yolo).
{
  # Hold Space at boot to get the systemd-boot menu back.
  boot.loader.timeout = lib.mkDefault 0;

  # Starts on first `docker` use via docker.socket. Containers with a restart
  # policy do not come back until then.
  virtualisation.docker.enableOnBoot = false;

  systemd.services.NetworkManager-wait-online.enable = false;

  # The refresh timer is Persistent, so it fired at every boot.
  systemd.timers.fwupd-refresh = lib.mkIf config.services.fwupd.enable {
    timerConfig.Persistent = lib.mkForce false;
  };

  # Runs 3 minutes after boot instead of competing with the session. After an
  # NVIDIA bump, Flatpak GL apps fail until it has run.
  systemd.services.flatpak-managed-install = lib.mkIf config.services.flatpak.enable {
    wantedBy = lib.mkForce [ ];
  };
  systemd.timers.flatpak-managed-install = lib.mkIf config.services.flatpak.enable {
    wantedBy = [ "timers.target" ];
    timerConfig.OnBootSec = "3min";
  };
}
