_:
# Battery-powered, LUKS-encrypted machines: arrakis, fw. Add to workstation.nix.
{
  imports = [
    ../features/laptop.nix
  ];

  # Graphical LUKS unlock.
  custom.boot.splash = "catppuccin-mocha";
}
