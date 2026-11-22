{ pkgs, site, ... }:
{
  services.transmission = {
    enable = true;
    package = pkgs.transmission_4;
    # The web UI (9091) has no password, so it is not opened in the firewall:
    # use it from the machine itself. yolo runs without a firewall and still
    # serves it on the LAN.
    openPeerPorts = true;
    settings = {
      rpc-bind-address = "0.0.0.0";
      rpc-whitelist-enabled = false;
      rpc-host-whitelist-enabled = false;
      rpc-authentication-required = false;
      download-dir = "/var/lib/transmission/Downloads";
    };
  };

  users.users.${site.user}.extraGroups = [ "transmission" ];
}
