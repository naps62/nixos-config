{ lib, pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    brightnessctl
  ];

  powerManagement = {
    enable = true;
    powertop.enable = true;
  };

  services = {
    upower.enable = true;
    thermald.enable = true;
    power-profiles-daemon.enable = false;
    # nixos-hardware's laptop profile turns TLP on whenever
    # power-profiles-daemon is off. It would fight auto-cpufreq over the CPU
    # governor.
    tlp.enable = lib.mkForce false;

    auto-cpufreq = {
      enable = true;
      settings = {
        battery = {
          governor = "powersave";
          turbo = "never";
        };
        charger = {
          governor = "performance";
          turbo = "auto";
        };
      };
    };
  };
}
