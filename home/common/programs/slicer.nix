{ inputs, pkgs, ... }:
{
  # NapsSlicer, the PrusaSlicer 3.0 fork. Installs as `napsslicer` with its own
  # config dir, so it runs next to pkgs.prusa-slicer (2.9) and the Flatpak 3.x.
  home.packages = [ inputs.slicer.packages.${pkgs.stdenv.hostPlatform.system}.default ];
}
