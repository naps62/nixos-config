{
  pkgs,
  ...
}:
{
  imports = [
    ../common/profiles/workstation.nix
    ../common/programs/claude-rc
    ./monitors.nix
  ];

  home.packages = with pkgs; [
    cinny-desktop
    element-desktop
  ];

  home.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";
    # Was GDM_BACKEND, which nothing reads (SDDM is the DM here).
    GBM_BACKEND = "nvidia-drm";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
  };

  # Plain `nvdec` keeps frames in GPU memory and breaks some filters.
  custom.mpv.hwdec = "nvdec-copy";

  # Cycles renders on the 5080. The CUDA build is not on cache.nixos.org; yolo's
  # nix-prebuild compiles it once and serves it from its cache.
  custom.blender.cuda = true;

  custom.theme.cursor.size = 42;

  # RTX 5080: the large model is fast enough to feel instant.
  custom.dictation = {
    enable = true;
    model = "large-v3-turbo-q8_0";
    acceleration = "cuda";
  };

  custom.hyprland = {
    # 600px hot edge centred on the 3840px-wide DP-1.
    overviewEdgeMargin = 1620;
    # The screen actually shared in every call; skips the xdph picker entirely.
    shareOutput = "DP-1";
    # 4K at scale 1: GTK, Qt, swaync and walker text. See hyprland/text-scale.nix.
    textScale = 1.5;
  };

  custom.gaming = {
    enable = true;
    nvidia = true;
    moonlight = true;
    tvApps = true;
    # This box is the Sunshine host: let a connecting Moonlight client unlock
    # the session, and re-lock it when the stream ends.
    sunshineSessionLock = true;
    # Moonlight streams a virtual output with the game workspace (SUPER+0) on
    # it, instead of DP-1.
    streamOutput.enable = true;
    # The Shield streams to the TV with a controller; the desk keeps keyboard
    # and mouse meanwhile.
    streamOutput.controllerOnlyClients = [ "*shield*" ];
  };

  # 4K@1x monitors render the Electron AI apps tiny; scale their UI up. Tune to taste.
  custom.aiApps.deviceScaleFactor = "1.5";

  wayland.windowManager.hyprland.extraConfig = ''
    hl.on("hyprland.start", function()
      -- boot-into-lock: paired with SDDM autologin (host config), lock the
      -- session the moment Hyprland starts so a cold boot lands on hyprlock, not
      -- an open desktop. A brief flash before it paints is possible.
      hl.exec_cmd("hyprlock")
    end)

    -- ethui-dev
    hl.window_rule({ match = { title = "ethui-dev.*" }, workspace = "2", no_initial_focus = true })
    hl.window_rule({ match = { title = "ethui-dev - dialog.*" }, float = true })

    hl.window_rule({ match = { title = "ethui.*" }, workspace = "1", no_initial_focus = true })
    hl.window_rule({ match = { title = "ethui - dialog.*" }, float = true })

    hl.window_rule({ match = { title = [[^\[bevy\].*]] }, workspace = "1" })

    hl.window_rule({ match = { class = "bevy-.*" }, workspace = "3 silent", no_initial_focus = true, fullscreen = true })

    hl.window_rule({
      match = { title = "egui-.*" },
      workspace = "1 silent",
      border_size = 0,
      float = true,
      no_blur = true,
      move = "100%-w-20 100%-h-20",
    })

    -- Back on since 2026-11-21. It was off to test whether leaving direct
    -- scanout when Sunshine starts a capture crashes Big Picture's GPU
    -- process (EGL_CONTEXT_LOST); that crash also happened with it off. If
    -- it returns at stream start, set this to false again.
    hl.config({ render = { direct_scanout = true } })
  '';

  programs.kitty.settings.font_size = 16;
}
