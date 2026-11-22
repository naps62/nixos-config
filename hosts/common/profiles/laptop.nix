_:
# Battery-powered, LUKS-encrypted machines: arrakis, fw. Add to workstation.nix.
{
  imports = [
    ../features/laptop.nix
    ../features/boot-splash.nix
  ];
}
