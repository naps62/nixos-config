{
  pkgs,
  lib,
  site,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../common/profiles/workstation.nix
    ../common/profiles/gaming.nix
    ../common/features/gpu/nvidia.nix
    ../common/features/ha-agent.nix
  ];

  networking.hostName = "konishi";

  # Hide boot text: the console only shows Gaming Mode starting. spinner, not
  # the default bgrt: bgrt shows the firmware logo, which the BIOS has disabled
  # here.
  custom.boot = {
    splash = "spinner";
    silent = true;
  };

  # Kernel NT sync driver; Proton-GE uses /dev/ntsync when present.
  boot.kernelModules = [ "ntsync" ];

  # Split-lock mitigation stalls a thread that takes a split lock for ~10ms.
  # Some Windows games under Proton do this constantly and stutter.
  boot.kernel.sysctl."kernel.split_lock_mitigate" = 0;

  systemd.services.transmission.wantedBy = lib.mkForce [ ];

  # Set here rather than in hardware-configuration.nix so it survives a
  # nixos-generate-config regeneration; the list merges with that file's.
  fileSystems."/".options = [ "noatime" ];

  # NAS media share and yolo VM — reachable only over the wg-home VPN. Not
  # automounted here: anything touching /mnt blocked the session while the VPN
  # was down. Connect the VPN, then `sudo mount /mnt/media` (or /mnt/yolo).
  custom.smbMounts = map (share: share // { automount = false; }) (
    with site.shares;
    [
      media
      yolo
    ]
  );

  # Arm Wake-on-LAN (magic packet) on the Intel igc NIC and re-apply it on every
  # boot — the driver resets WoL state otherwise. Lets Moonlight wake this box
  # from suspend to stream. NOTE: also needs "Wake on LAN" enabled in BIOS (and
  # ErP/deep-S5 disabled if you want wake from full power-off, not just suspend).
  networking.interfaces.enp5s0.wakeOnLan.enable = true;

  # Jovian autologin (custom.gamingMode.bootToDesktop below picks Hyprland over
  # gaming mode). Originally booted straight into Gaming Mode: SDDM auto-logs
  # naps62 in to the gamescope session, so Sunshine (a user service that needs a session)
  # is up after a cold boot or Wake-on-LAN and Moonlight lands on Steam. autoStart
  # also lets steamos-manager switch sessions, which "Switch to Desktop" needs;
  # that goes to Hyprland, and logging out of it returns to Gaming Mode. Safe
  # without a lock screen: no full-disk encryption here, and streaming needs a
  # paired Moonlight client. konishi-only — never arrakis.
  jovian.steam = {
    autoStart = true;
    desktopSession = "hyprland";
  };

  # hyprlock comes from home-manager, which can't create its PAM service. Without
  # /etc/pam.d/hyprlock it falls back to `su` and its lock screen misbehaves.
  security.pam.services.hyprlock = { };

  custom.gamingMode.output = "DP-1";

  # Boot into Gaming Mode. Under Hyprland on the 5080, some Proton games hang
  # the GPU (Xid 109 CTX SWITCH TIMEOUT) and gamescope nested inside Hyprland
  # doesn't help. Set true to boot into Hyprland, which streams a virtual output
  # (home/common/programs/gaming/stream-output.nix).
  custom.gamingMode.bootToDesktop = false;

  # sunshine-stream comes from the home config (custom.gaming.streamOutput)
  # and also runs sunshine-session-lock.
  custom.sunshine = {
    nvenc = true;
    streamOutput = "STREAM";
    prepCommand = "sunshine-stream";
  };

  networking.nameservers = [
    "10.1.10.1"
  ];
}
