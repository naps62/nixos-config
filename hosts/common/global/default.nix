{ pkgs, ... }:
{
  imports = [
    ./boot.nix
    ./nix.nix
    ./ssh.nix
  ];

  environment.systemPackages = with pkgs; [
    python3
    gcc
    gnumake
  ];

  # The NixOS manual (and its options.json) rebuilds on every switch and is
  # never read locally.
  documentation.nixos.enable = false;

  time = {
    timeZone = "Europe/Lisbon";
  };

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "pt_PT.UTF-8";
      LC_IDENTIFICATION = "pt_PT.UTF-8";
      LC_MEASUREMENT = "pt_PT.UTF-8";
      LC_MONETARY = "pt_PT.UTF-8";
      LC_NAME = "pt_PT.UTF-8";
      LC_NUMERIC = "pt_PT.UTF-8";
      LC_PAPER = "pt_PT.UTF-8";
      LC_TELEPHONE = "pt_PT.UTF-8";
      LC_TIME = "pt_PT.UTF-8";
    };
  };

  services.dbus.packages = with pkgs; [ gcr_3 ];

  # NixOS provides /bin/sh but not /bin/bash. Some third-party scripts
  # hardcode #!/bin/bash, so provide it too.
  system.activationScripts.binbash = ''
    ln -sf ${pkgs.bash}/bin/bash /bin/bash
  '';

  # Compressed RAM swap — better behaviour under memory pressure.
  zramSwap.enable = true;

  # Default is 90s, which a single hung unit spends in full on every shutdown.
  systemd.settings.Manager.DefaultTimeoutStopSec = "15s";
  systemd.user.settings.Manager.DefaultTimeoutStopSec = "10s";
  # Took 9s to stop on arrakis with the network already down.
  systemd.services.systemd-timesyncd.serviceConfig.TimeoutStopSec = "2s";

  # Periodic SSD TRIM.
  services.fstrim.enable = true;

  system.stateVersion = "24.05";
}
