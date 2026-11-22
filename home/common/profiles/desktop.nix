_:
# Every host with a Hyprland session, yolo included.
{
  imports = [
    ../programs/default.nix
    ../programs/desktop
    ../programs/ai-gui.nix
    ../programs/hyprland
    ../programs/kitty
    ../programs/gpg.nix
    ../features/xdg.nix
  ];
}
