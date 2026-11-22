{ ... }:
{
  imports = [
    ./wayland.nix
    ./sddm.nix
    ./luks-autologin.nix
  ];
}
