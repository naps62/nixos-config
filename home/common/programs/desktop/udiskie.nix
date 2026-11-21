{ ... }:
{
  # Mounts removable media on insert. Needed on top of host-side udisks2:
  # udisks2 only exposes the API, and Nautilus does not automount outside a
  # GNOME session, so nothing would otherwise mount anything.
  services.udiskie = {
    enable = true;
    automount = true;
    notify = true;
    # No systray dependency — unmount from Nautilus or `udisksctl unmount`.
    tray = "never";
  };
}
