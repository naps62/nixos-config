{ site, ... }:
# Serves this VM's store to arrakis, fw and konishi (hosts/common/features/yolo-cache.nix).
# home/yolo/prebuild.nix fills it from nixos-config main.
let
  addr = site.yolo.address;
  inherit (site.yolo.cache) port;
in
{
  services.harmonia.cache = {
    enable = true;
    # Never in git. Public half is in lib/site.nix.
    signKeyPaths = [ "/var/lib/secrets/harmonia.secret" ];
    # Not the default [::]: ens18 has global IPv6 addresses and docker.nix
    # turns the firewall off, so that would publish the store over v6.
    settings.bind = "${addr}:${toString port}";
  };

  # The address is DHCP and may not exist when the socket starts at boot.
  systemd.sockets.harmonia.socketConfig.FreeBind = true;

  # No-op while docker.nix disables the firewall; scopes the port if it returns.
  networking.firewall.interfaces.ens18.allowedTCPPorts = [ port ];

  # prebuild.nix out-links. Outside gcroots/auto so `nh clean` keeps them.
  systemd.tmpfiles.rules = [ "d /nix/var/nix/gcroots/binary-cache 0755 ${site.user} users -" ];
}
