{ inputs, pkgs, ... }:
let
  slicer = inputs.slicer.packages.${pkgs.stdenv.hostPlatform.system}.default;
in
{
  # NapsSlicer, the PrusaSlicer 3.0 fork. Installs as `napsslicer` with its own
  # config dir, so it runs next to pkgs.prusa-slicer (2.9) and the Flatpak 3.x.
  #
  # GTK_USE_PORTAL is unset because the slicer forces GDK_BACKEND=x11, and
  # Nautilus 51 segfaults (gxdp_wayland_set_x11_parent) when the portal hands
  # it an X11 parent outside Mutter. It keeps the GTK3 chooser instead.
  home.packages = [
    (pkgs.symlinkJoin {
      name = "napsslicer-no-portal";
      paths = [ slicer ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        wrapProgram $out/bin/napsslicer --unset GTK_USE_PORTAL
      '';
    })
  ];
}
