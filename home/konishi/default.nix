{
  ...
}:
{
  imports = [
    ../common/programs/default.nix
    ../common/programs/desktop
    ../common/programs/workstation-apps.nix
    ../common/programs/editors.nix
    ../common/programs/dev-workstation.nix
    ../common/programs/ai-gui.nix
    ../common/programs/claude-rc
    ../common/programs/hyprland
    ../common/programs/kitty
    ../common/programs/gpg.nix
    ../common/programs/3d.nix
    ../common/programs/slicer.nix
    ../common/programs/godot.nix
    ../common/programs/gaming
    ../common/features/xdg.nix
    ../common/features/downloads-cleanup.nix
    ./monitors.nix
  ];

  home.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";
    # Was GDM_BACKEND, which nothing reads (SDDM is the DM here).
    GBM_BACKEND = "nvidia-drm";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
  };

  # Plain `nvdec` keeps frames in GPU memory and breaks some filters.
  custom.mpv.hwdec = "nvdec-copy";

  # The 4060 would render Cycles far faster, but nothing caches this build —
  # flipping it on compiles Blender, OpenUSD, OpenSubdiv and OpenImageDenoise.
  custom.blender.cuda = false;

  custom.hyprland = {
    yaziSize = "2400 1800";
    # 600px hot edge centred on the 3840px-wide DP-1.
    overviewEdgeMargin = 1620;
    cursorSize = 42;
    # The screen actually shared in every call; skips the xdph picker entirely.
    shareOutput = "DP-1";
    # 4K at scale 1: GTK, Qt, swaync and walker text. See hyprland/text-scale.nix.
    textScale = 1.5;
  };

  custom.gaming = {
    enable = true;
    nvidia = true;
    retroarch = true;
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

  # RTX 4060 is present — let OpenWhispr use it for local transcription.
  custom.aiApps.cudaAcceleration = true;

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

    -- Experiment: was `true`. With a fullscreen game direct-scanning-out,
    -- Sunshine starting a capture forces the compositor off the direct path,
    -- and that surface/context churn is a suspected trigger for Chromium's
    -- `EGL_CONTEXT_LOST` crash (Big Picture drops to software rendering mid-
    -- stream). Disabled to test whether the crashes stop. If it makes no
    -- difference, flip back to `true` for the local fullscreen latency win.
    hl.config({ render = { direct_scanout = false } })
  '';

  programs.kitty.settings.font_size = 16;
}
