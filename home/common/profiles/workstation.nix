_:
# Machines a person sits in front of: arrakis, fw, konishi.
{
  imports = [
    ./desktop.nix
    ../programs/workstation-apps.nix
    ../programs/editors.nix
    ../programs/dev-workstation.nix
    ../programs/3d.nix
    ../programs/slicer.nix
    ../programs/dictation.nix
    # Options-gated (custom.gaming): Moonlight on every workstation, the full
    # toolkit only where a host enables it.
    ../programs/gaming
    ../features/downloads-cleanup.nix
    ../features/localsend.nix
  ];
}
