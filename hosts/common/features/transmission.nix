{ pkgs, site, ... }:
{
  services.transmission = {
    enable = true;
    package = pkgs.transmission_4;
    # The web UI (9091) has no password, so it is only opened to the admin VPN
    # (10.10.0.0/16, see extraCommands below). yolo runs without a firewall and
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

  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -s 10.10.0.0/16 -p tcp --dport 9091 -j nixos-fw-accept
  '';

  users.users.${site.user}.extraGroups = [ "transmission" ];
}
