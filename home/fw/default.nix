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
    ../common/programs/hyprland
    ../common/programs/kitty
    ../common/programs/gpg.nix
    ../common/features/xdg.nix
    ../common/features/downloads-cleanup.nix
    ../common/features/localsend.nix
    ../common/programs/3d.nix
    ../common/programs/slicer.nix
    ../common/programs/godot.nix
    ../common/programs/gaming
    ./monitors.nix
  ];

  # The internal panel runs at a fractional monitor scale (monitors.nix), so
  # Wayland apps are already scaled and textScale stays at its 1.0 default.
  # Only reach for textScale if the panel ends up at scale 1.
  custom.hyprland = {
    cursorSize = 24;
    # XWayland apps are unscaled (force_zero_scaling); 2 is the nearest
    # integer above the 1.5 panel scale.
    gdkScale = 2;
  };

  # Fingerprint unlock for hyprlock (fprintd is on in hosts/fw). Enroll first
  # with `fprintd-enroll`.
  programs.hyprlock.settings.auth.fingerprint = {
    enabled = true;
    ready_message = "Scan fingerprint to unlock";
    present_message = "Scanning...";
    retries = 3;
  };

  custom.gaming.moonlight = true;
  custom.gaming.retroarch = true;
}
