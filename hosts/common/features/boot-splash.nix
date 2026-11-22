{ pkgs, ... }:
# Graphical LUKS unlock: Plymouth asks for the passphrase instead of the tty.
# If the splash breaks, pick the previous generation at the systemd-boot menu.
{
  boot = {
    plymouth = {
      enable = true;
      theme = "catppuccin-mocha";
      themePackages = [ (pkgs.catppuccin-plymouth.override { variant = "mocha"; }) ];
    };
    consoleLogLevel = 3;
    initrd.verbose = false;
    kernelParams = [
      "quiet"
      "udev.log_level=3"
      "systemd.show_status=auto"
    ];
  };
}
