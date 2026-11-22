{
  config,
  lib,
  pkgs,
  site,
  ...
}:
# Sunshine — self-hosted stream host for Moonlight clients. Host-level because
# it needs root-owned bits: display capture, /dev/uinput for virtual
# gamepad/mouse, and firewall ports. Two setups, picked with `capture`:
#
#   wlr  A Hyprland desktop on real hardware (konishi). Captures over
#        wlr-screencopy with no CAP_SYS_ADMIN; other sessions (Plasma, Gaming
#        Mode) fall back to KMS through a separate wrapper. sunshine.conf stays
#        hand-managed through the web UI.
#   kms  A headless VM used as a remote desktop (yolo). Captures the scanout
#        framebuffer over KMS, software-encodes, and is configured from here.
#
# First run: open https://<host>:47990 to set the web-UI credentials, then pair
# the client (enter the PIN Moonlight shows). Moonlight discovers the host via
# Sunshine's built-in mDNS.
let
  cfg = config.custom.sunshine;
  sunshine = lib.getExe config.services.sunshine.package;

  # Settings passed on the command line under Hyprland. They override
  # sunshine.conf.
  hyprlandArgs =
    lib.optional (cfg.streamOutput != null) "output_name=${cfg.streamOutput}"
    # Replaces the global_prep_cmd in sunshine.conf.
    ++ lib.optional (cfg.prepCommand != null) (
      "global_prep_cmd="
      + builtins.toJSON [
        {
          do = "${site.home}/.nix-profile/bin/${cfg.prepCommand} do";
          undo = "${site.home}/.nix-profile/bin/${cfg.prepCommand} undo";
        }
      ]
    );
in
{
  options.custom.sunshine = {
    enable = lib.mkEnableOption "the Sunshine stream host";

    capture = lib.mkOption {
      type = lib.types.enum [
        "wlr"
        "kms"
      ];
      description = "Which setup this host is; see the header of this file.";
    };

    nvenc = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Hardware encoding on an NVIDIA GPU: a CUDA-enabled Sunshine build plus
        the driver's libcuda on its library path. On an AMD/Intel host leave
        this off and use VAAPI.
      '';
    };

    virtualDualSense = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Let Sunshine present a real PS5 controller through /dev/uhid.";
    };

    streamOutput = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "STREAM";
      description = "Output Sunshine captures under Hyprland (wlr only). null keeps sunshine.conf's.";
    };

    prepCommand = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "sunshine-stream";
      description = ''
        Program in the user's nix profile that Sunshine runs as `<name> do`
        when a stream starts under Hyprland and `<name> undo` when it ends
        (wlr only). The home config must install it: a failing prep command
        makes Sunshine refuse the launch.
      '';
    };

    webUiOrigins = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "https://10.0.0.2:47990" ];
      description = ''
        Origins besides localhost that may use the web UI (kms only). Needed
        where there is no local browser: sunshine CSRF-rejects the rest.
      '';
    };
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        services.sunshine = {
          enable = true;
          autoStart = true; # start with the graphical session
          openFirewall = true; # 47984-48010 TCP + 47998-48010 UDP for Moonlight
        };

        # hardware.uinput (pulled in by services.sunshine) makes /dev/uinput
        # root:uinput 0660 and adds nobody to the group, so sunshine's virtual
        # mouse and keyboard die with "Permission denied" and the stream takes
        # no input.
        users.groups.uinput.members = [ site.user ];
      }

      # Hardware (NVENC) encoding needs two things that the stock nixpkgs
      # setup doesn't give you:
      #
      #   1. A CUDA-enabled Sunshine. The default build is compiled with
      #      -DSUNSHINE_ENABLE_CUDA=FALSE, so it has the NVENC *encoders* but no
      #      CUDA frame-scaling/colour-conversion path — every NVENC probe dies
      #      with "Couldn't scale frame: Invalid argument" and it silently falls
      #      back to CPU x264. `cudaSupport = true` rebuilds it with CUDA.
      #
      #   2. libcuda.so.1 discoverable at runtime. It lives in
      #      /run/opengl-driver/lib (NVIDIA driver), which isn't on Sunshine's
      #      default library path, so we add it via LD_LIBRARY_PATH on the
      #      service. Merges into the module's own
      #      systemd.user.services.sunshine definition.
      (lib.mkIf cfg.nvenc {
        services.sunshine.package = pkgs.sunshine.override { cudaSupport = true; };
        systemd.user.services.sunshine.environment.LD_LIBRARY_PATH = "/run/opengl-driver/lib";
      })

      # DualSense/DualShock emulation. Sunshine presents a *real* PS5 HID
      # (touchpad, motion, LEDs, rumble) via /dev/uhid, not plain uinput — a
      # uinput pad can't carry those features. The kernel uhid node is root-only
      # (0600) with no udev rule, so Sunshine (a user service) can't open it and
      # silently falls back to an Xbox pad: "Unable to create virtual DualShock
      # 5 controller: Permission denied".
      #
      # NOTE: `uaccess` does NOT work for uhid — unlike uinput it isn't attached
      # to the seat (no `seat` tag), so logind never grants the ACL. Use a group
      # grant instead, mirroring Sunshine's upstream uinput rule: group `input`,
      # mode 0660 (the user is already in `input`). Deterministic, no
      # seat/session dependency.
      (lib.mkIf cfg.virtualDualSense {
        boot.kernelModules = [ "uhid" ];
        services.udev.extraRules = ''
          KERNEL=="uhid", SUBSYSTEM=="misc", MODE="0660", GROUP="input"
        '';
      })

      (lib.mkIf (cfg.capture == "wlr") {
        # capSysAdmin is deliberately OFF: Hyprland is wlroots-based, so
        # Sunshine captures via wlr-screencopy and never needs CAP_SYS_ADMIN.
        # Keeping the setcap wrapper would be worse than useless with nvenc —
        # glibc runs setcap binaries in secure-execution mode, which *ignores*
        # LD_LIBRARY_PATH, so it would break the libcuda loading and take NVENC
        # down with it.
        services.sunshine.capSysAdmin = false;

        # wlr-screencopy only exists under Hyprland. Plasma and gaming mode
        # capture over KMS, which needs CAP_SYS_ADMIN, via a separate wrapper so
        # the Hyprland path is unchanged. `capture=kms` overrides
        # `capture = wlr` in sunshine.conf.
        security.wrappers.sunshine-kms = {
          owner = "root";
          group = "root";
          capabilities = "cap_sys_admin+p";
          source = sunshine;
        };

        systemd.user.services.sunshine.serviceConfig.ExecStart = lib.mkForce (
          lib.getExe (
            pkgs.writeShellApplication {
              name = "sunshine-session";
              runtimeInputs = [ pkgs.procps ];
              text = ''
                # Match the full command line: Hyprland's comm is ".Hyprland-wrapp",
                # so `pgrep -x Hyprland` never matched. start-hyprland (the SDDM
                # session) execs a bare `Hyprland`, so argv0 has no /bin/ either.
                if pgrep -u "$(id -u)" -f '(^|/)Hyprland( |$)' >/dev/null; then
                  exec ${sunshine} ${lib.escapeShellArgs hyprlandArgs} "$@"
                fi
                # Gamescope has no Wayland display for Qt, and Sunshine's tray aborts
                # the whole process when Qt finds none (core dump, then start-limit).
                # Switching from Hyprland leaves its WAYLAND_DISPLAY in the user
                # manager; Sunshine then fails to init capture and finds no encoder.
                unset WAYLAND_DISPLAY
                exec ${config.security.wrapperDir}/sunshine-kms capture=kms system_tray=disabled "$@"
              '';
            }
          )
        );
      })

      (lib.mkIf (cfg.capture == "kms") {
        # Sunshine opens /dev/dri/renderD* once per encoder probe and never
        # closes them — ~973 fds against the 1024 default. Mesa then cannot
        # dlopen the GBM driver ("Too many open files"), capture falls back to a
        # broken path, and moonlight shows a black, artefacted picture rather
        # than any error.
        systemd.user.services.sunshine.serviceConfig.LimitNOFILE = 65536;

        services.sunshine = {
          capSysAdmin = true; # kms capture reads the scanout framebuffer via DRM

          settings = {
            # MUST be set. Auto-probe tries portalgrab first, and
            # xdg-desktop-portal-hyprland implements no RemoteDesktop interface
            # — the probe then hangs forever instead of falling back, so
            # sunshine never binds its ports and the unit sits "active" doing
            # nothing.
            #
            # "kms", not "wlr": the wlr backend takes wlr-screencopy's dmabuf
            # path, which on virtio-gpu returns empty buffers — sunshine encodes
            # a flat frame (~50-byte P-frames) and every client shows black,
            # with no error on either side. grim still works because it uses the
            # shm path, and sunshine exposes no way to force shm.
            #
            # "wlr", not "wlgrab": wlgrab is the name that backend logs under,
            # but it is not accepted as a value — sunshine rejects it with
            # "Unable to initialize capture method", then still starts and binds
            # its ports with no encoder, so the failure only shows up as a 503
            # in moonlight.
            capture = "kms";

            # Bare comma-separated, NOT a JSON array: sunshine splits this on
            # commas and never strips brackets or quotes, so "[...]" makes every
            # entry fail its starts_with("https://") check.
            csrf_allowed_origins = lib.mkIf (cfg.webUiOrigins != [ ]) (
              lib.concatStringsSep "," cfg.webUiOrigins
            );

            # At the default 20, sunshine's FEC mangles large frames and
            # moonlight draws horizontal bands over an otherwise-fine stream —
            # no error on either side, and the network shows 0% loss. konishi
            # carries the same workaround in its hand-written
            # ~/.config/sunshine/sunshine.conf.
            fec_percentage = 1;
          };
        };
      })
    ]
  );
}
