_:
# Every host, yolo included.
{
  imports = [
    ../global
    ../features/user.nix
    ../features/networking.nix
    ../features/display
    ../features/pipewire.nix
    ../features/docker.nix
    ../features/sunshine.nix
    ../features/fonts.nix
    ../features/kdeconnect.nix
    ../features/nix-ld.nix
    ../features/appimage.nix
    ../features/transmission.nix
    ../features/home
  ];
}
