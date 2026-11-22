{ pkgs, site, ... }:
{
  programs.zsh.enable = true;

  users.users.${site.user} = {
    isNormalUser = true;
    description = "Miguel Palhas";
    extraGroups = [
      "networkmanager"
      "input"
      "wheel"
      "docker"
      "dialout"
      "adbusers"
      "kvm"
    ];
    shell = pkgs.zsh;
    initialHashedPassword = "$y$j9T$uRTzF/sBdrqVGZTRhPuR00$wgLgEGlq.lEmlCPiy69jkbtfC9HKpyaVPDHDdBGtE5D";
    # Pinned here, not fetched from github.com/naps62.keys: a fetch hash
    # breaks every host whenever a key is added on GitHub. Add new keys here.
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB+A3O25zDRz149X/DeWAbzrkUJaSf5Nh58dV3v4UCm8"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAbjk5mUvUXlazF/nBRjuMIDhSOsvRFpoZU0w9ZCdilb"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFQZ5qTY8MLTMCe6FUUcHH3vFiElLY8Nu4yJRi2VS40S"
    ];
  };

  boot.loader = {
    systemd-boot.enable = true;
    # Cap boot menu entries so old generations don't accumulate forever
    # (GC prunes the store; this prunes the boot entries).
    systemd-boot.configurationLimit = 20;
    efi.canTouchEfiVariables = true;
  };

  system.stateVersion = "24.05";
}
