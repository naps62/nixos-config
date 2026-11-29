{
  lib,
  pkgs,
  site,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./binary-cache.nix
    ../common/profiles/base.nix
  ];

  # Hypervisor-side settings this host depends on are in ./PROXMOX.md —
  # `vga: virtio-gl` in particular, without which sunshine captures a black
  # screen and reports no error.
  networking.hostName = "yolo";

  # A VM on a trusted LAN segment whose whole job is serving ports: agent dev
  # servers on arbitrary ports, the web previews, Sunshine, Samba, the cache.
  networking.firewall.enable = false;

  # Sunshine as the remote desktop. The web UI is only reachable over the
  # network here: .250.1 now, the site address after the IP handover.
  custom.sunshine = {
    enable = true;
    capture = "kms";
    webUiOrigins = [
      "https://10.7.250.1:47990"
      "https://${site.yolo.address}:47990"
    ];
  };

  # Hung shutdown waiting on systemd-zram-setup@zram0: deactivating zram swap
  # has to fault every stored page back into RAM first. Redundant here anyway —
  # this VM has a real 8G swap partition, and the host manages its own memory.
  zramSwap.enable = lib.mkForce false;

  boot.kernelParams = [
    # When the host pages this VM's memory out, KVM's async page fault parks
    # the faulting task in an uninterruptible wait instead of stalling the
    # whole vCPU. If the "page ready" wakeup is ever dropped, that task is
    # wedged forever and SIGKILL cannot touch it — it took out nix activation
    # generators and a dozen agent sessions, a few per day, until a reboot.
    # Disabling async PF makes host page-ins stall the vCPU
    # synchronously: slower under host memory pressure, but nothing hangs.
    "no-kvmapf"

    # The only out-of-band way in. `vga: virtio-gl` renders through a GL
    # context with no QEMU console surface, so noVNC and screendump both go
    # dark; this pairs with the VM's serial0 socket to keep `qm terminal`
    # working. Listed last so it wins /dev/console and gets the getty.
    "console=tty1"
    "console=ttyS0,115200"
  ];

  # Not a security downgrade: naps62 is in `docker`, which is already
  # root-equivalent, and sshd is key-only — so the prompt guards nothing while
  # blocking unattended rebuilds (nh shells out to sudo and needs a TTY).
  security.sudo.wheelNeedsPassword = false;

  # Nix shells out to git for the `type = "git"` flake inputs (hyprland).
  # Without it at system level, a fresh install cannot build the home config
  # that would have provided git — so neither rebuild works.
  environment.systemPackages = [ pkgs.git ];

  # Hermes' gateway and dashboard are user units; keep them up without a login.
  users.users.${site.user}.linger = true;

  services = {
    # Lets the Proxmox host drive clean shutdowns/reboots and report the guest's
    # IP. The qemu-guest profile in hardware-configuration.nix only sets up the
    # virtio drivers; the agent itself is a separate service.
    qemuGuest.enable = true;

    # Exposes /home/naps62 to arrakis/konishi (custom.smbMounts on both, mounted
    # at ~/yolo). Guest auth — the home dir holds SSH keys and credentials, so
    # the only guard is `hosts allow` limiting clients to the wireguard subnet
    # (desktops connect from wg addresses, 10.10.*).
    # Clients address this VM as site.yolo.address; keep that DHCP lease reserved.
    samba = {
      enable = true;
      openFirewall = true;
      settings = {
        global = {
          "map to guest" = "bad user";
          "hosts allow" = "10.10.0.0/16 127.0.0.1";
          "hosts deny" = "ALL";
        };
        home = {
          path = site.home;
          "read only" = "no";
          "guest ok" = "yes";
          "force user" = site.user;
          "force group" = "users";
        };
      };
    };

    # No physical seat: Sunshine is a user service and cannot capture until a
    # graphical session exists, so a cold boot must reach one unattended. No
    # hyprlock on start (unlike konishi) — nobody could type the password in.
    displayManager = {
      autoLogin = {
        enable = true;
        inherit (site) user;
      };
      defaultSession = "hyprland";
    };

    # A Proxmox guest has no emulated sound card, so PipeWire starts with no
    # sink and Sunshine has nothing to capture — the stream is silent. This sink
    # is the only one, so it wins the default and Sunshine records its monitor.
    pipewire.extraConfig.pipewire."10-null-sink" = {
      "context.objects" = [
        {
          factory = "adapter";
          args = {
            "factory.name" = "support.null-audio-sink";
            "node.name" = "sunshine-sink";
            "node.description" = "Sunshine";
            "media.class" = "Audio/Sink";
            "audio.position" = "FL,FR";
          };
        }
      ];
    };
  };
}
