_:
# Steam, Sunshine and the SteamOS-style Gaming Mode session: konishi. Add to
# workstation.nix. The user-space half is custom.gaming in the home config.
{
  imports = [
    ../features/wine.nix
    ../features/gaming
    ../features/gaming/gaming-mode.nix
    ../features/gaming/session-watch.nix
  ];
}
