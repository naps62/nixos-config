_:
{
  # LocalSend: AirDrop-style file sharing with phones and other machines on
  # the LAN. openFirewall opens 53317 TCP/UDP; that only matters if the
  # firewall comes back, since docker.nix turns it off.
  programs.localsend = {
    enable = true;
    openFirewall = true;
  };
}
