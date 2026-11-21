_:
{
  # NetworkManager drives Wi-Fi through iwd instead of wpa_supplicant, so
  # impala (an iwd TUI) and nm-applet see the same networks. NetworkManager
  # still owns IP config and wired links. Saved Wi-Fi profiles carry over;
  # roll back a generation if one stops connecting.
  networking.networkmanager.wifi.backend = "iwd";
}
