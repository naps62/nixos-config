_:
# Machines a person sits in front of: arrakis, fw, konishi.
{
  imports = [
    ./base.nix
    ../features/firewall.nix
    ../features/iwd.nix
    ../features/localsend.nix
    ../features/flatpak.nix
    ../features/bluetooth.nix
    ../features/ledger.nix
    ../features/smb-mounts.nix
    ../features/udisks.nix
    ../features/yolo-cache.nix
    ../features/fast-boot.nix
    ../features/hyprwhspr.nix
  ];
}
