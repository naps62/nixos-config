{ inputs, pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    wl-clipboard
    # System-wide, not in home: the GNOME portal D-Bus-activates Nautilus
    # (org.gnome.Nautilus) to draw the file chooser, and the session bus only
    # sees service files from the system profile reliably.
    nautilus
  ];

  programs.hyprland = {
    enable = true;
    package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
    portalPackage = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
  };

  # swayosd (the volume/brightness OSD, configured in home) writes
  # /sys/class/backlight/*/brightness directly. The package ships a udev rule
  # that chgrps those files to `video`; without both the rule and the group,
  # brightness keys pop the OSD but change nothing.
  services.udev.packages = [ pkgs.swayosd ];
  users.users.naps62.extraGroups = [ "video" ];

  # GTK/GNOME services still useful on Wayland
  programs.dconf.enable = true;

  # Route the Secret portal (org.freedesktop.portal.Secret) to gnome-keyring.
  # Hyprland's portal doesn't implement Secret, and the preferred backend list
  # (hyprland;gtk) has no Secret provider — so without this, the portal exposes
  # no Secret interface at all. Electron apps (e.g. Claude Desktop) fetch their
  # token-encryption key through this portal; when it's missing, os_crypt init
  # fails (prev_init_success:false) and they can't persist a login across boots.
  xdg.portal.config.common."org.freedesktop.impl.portal.Secret" = "gnome-keyring";

  # File chooser dialogs go through xdg-desktop-portal-gnome, which hands them
  # to Nautilus (Nautilus implements impl.portal.FileChooser since GNOME 47).
  # The gtk backend would draw the stock GTK3 chooser instead. This is written
  # as hyprland-portals.conf so it takes precedence over the copy Hyprland
  # ships, which only lists hyprland;gtk.
  #
  # Apps still need to ask the portal: GTK4 apps do by default, GTK3 apps only
  # with GTK_USE_PORTAL=1 (set in the Hyprland env), and only when they use
  # GtkFileChooserNative. Apps that build a plain GtkFileChooserDialog
  # (e.g. wxWidgets 3.2, so nixpkgs' prusa-slicer) keep the GTK3 dialog.
  xdg.portal = {
    extraPortals = [ pkgs.xdg-desktop-portal-gnome ];
    config.hyprland = {
      default = [
        "hyprland"
        "gtk"
      ];
      "org.freedesktop.impl.portal.FileChooser" = "gnome";
      "org.freedesktop.impl.portal.Secret" = "gnome-keyring";
    };
  };

  services = {
    # thumbnail support for images
    tumbler.enable = true;

    gnome = {
      glib-networking.enable = true;
      gnome-keyring.enable = true;
    };
  };

  nix.settings = {
    substituters = [ "https://hyprland.cachix.org" ];
    trusted-public-keys = [ "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc=" ];
  };
}
