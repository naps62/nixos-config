# Facts about this site that more than one module needs. Plain data, no
# modules: flake.nix imports it and hands it to every NixOS and home module as
# `site`, plus the current host's entry (with defaults filled in) as `host`.
rec {
  user = "naps62";
  home = "/home/${user}";

  # Forge URL of this repo; home/yolo/prebuild.nix polls it.
  repo = "https://git.naps.pt/naps62/nixos-config";

  # The Proxmox VM. Keep its DHCP lease reserved: clients use the address for
  # the binary cache, the SMB share and ssh.
  yolo = {
    address = "10.7.10.2";
    cache = {
      port = 5000;
      # Private half is /var/lib/secrets/harmonia.secret on yolo, never in git.
      publicKey = "yolo-1:tVxZ1ZytZcR3zp4pIK+27NteyoYIH95sy2Y/U21kFH8=";
    };
  };

  nas.address = "10.6.10.45";

  # Guest SMB shares for custom.smbMounts, reachable only over the wg-home VPN.
  shares = {
    media = {
      server = nas.address;
      share = "media";
      mountPoint = "/mnt/media";
    };
    # yolo's home directory (share defined in hosts/yolo/default.nix).
    yolo = {
      server = yolo.address;
      share = "home";
      mountPoint = "/mnt/yolo";
    };
  };

  # Every machine. flake.nix builds nixosConfigurations, homeConfigurations
  # and checks from this table, and yolo's prebuild timer reads it too. A new
  # host is one line here plus hosts/<name> and home/<name>.
  #   system    - nixpkgs platform (default x86_64-linux)
  #   flakePath - where this machine keeps its clone of the repo
  #   prebuild  - whether yolo builds it into the binary cache
  hosts = {
    arrakis = { };
    fw = { };
    konishi = { };
    yolo = {
      flakePath = "${home}/tea/nixos-config";
      # yolo is the builder; its own closure is already in its store.
      prebuild = false;
    };
  };

  hostDefaults = {
    system = "x86_64-linux";
    flakePath = "${home}/projects/nixos-config";
    prebuild = true;
  };
}
