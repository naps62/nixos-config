{
  config,
  pkgs,
  lib,
  ...
}:
let
  claude-desktop = pkgs.claude-desktop.override {
    inherit (config.custom.aiApps) deviceScaleFactor;
  };
in
{
  home.packages = lib.optionals pkgs.stdenv.hostPlatform.isx86_64 [
    claude-desktop
  ];
}
