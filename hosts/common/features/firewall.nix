_:
# Firewall on, for machines that join networks we don't control. Each feature
# opens its own ports next to the service (openFirewall and friends); nothing
# is opened here. A dev server meant to be reached from another machine needs
# its port opened by hand:
#   sudo nixos-firewall-tool open tcp 5173   # until the next reboot or rebuild
{
  networking.firewall = {
    enable = true;

    # wg-home is a NetworkManager WireGuard connection. With the default strict
    # reverse-path filter, replies routed through the tunnel are dropped.
    checkReversePath = "loose";

    # Containers reaching services on the host (host.docker.internal). Ports
    # that containers publish never pass through this firewall: Docker manages
    # its own rules for those.
    trustedInterfaces = [
      "docker0"
      "br-+"
    ];
  };
}
