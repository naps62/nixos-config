_:
{
  virtualisation.docker = {
    enable = true;
    rootless = {
      enable = true;
      setSocketVariable = false;
    };
  };

  # dockerd gives containers 15s to stop, so it needs more than the 15s
  # global default or databases get killed mid-write.
  systemd.services.docker.serviceConfig.TimeoutStopSec = "45s";

  users.groups.docker = { };

  networking.firewall.enable = false;
}
