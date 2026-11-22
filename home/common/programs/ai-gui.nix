{
  config,
  pkgs,
  lib,
  ...
}:
let
  claude-desktop = pkgs.callPackage ../../../pkgs/claude-desktop/package.nix {
    inherit (config.custom.aiApps) deviceScaleFactor;
  };
in
{
  home.packages = lib.optionals pkgs.stdenv.hostPlatform.isx86_64 [
    claude-desktop
  ];
}
