{
  ...
}:
{
  imports = [
    ../common/profiles/workstation.nix
    ./monitors.nix
  ];

  # The internal panel runs at a fractional monitor scale (monitors.nix), so
  # Wayland apps are already scaled and textScale stays at its 1.0 default.
  # Only reach for textScale if the panel ends up at scale 1.
  # Config only; the service is in hosts/common/features/hyprwhspr.nix.
  custom.dictation.enable = true;

  custom.theme.cursor.size = 24;
  custom.hyprland = {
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
}
