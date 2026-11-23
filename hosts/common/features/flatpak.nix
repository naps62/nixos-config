{ config, inputs, lib, ... }:
let
  # hardware.nvidia.package fails to evaluate on non-NVIDIA hosts, so nvidiaGl
  # must only be forced when this is true.
  hasNvidia = lib.elem "nvidia" config.services.xserver.videoDrivers;

  # The Flatpak GL runtime must match the host NVIDIA driver exactly, or apps
  # fail with "Unable to create a valid OpenGL context".
  nvidiaGl = "org.freedesktop.Platform.GL.nvidia-" + builtins.replaceStrings [ "." ] [ "-" ] config.hardware.nvidia.package.version;
in

{
  imports = [ inputs.nix-flatpak.nixosModules.nix-flatpak ];

  services.flatpak = {
    enable = true;

    # Tracks the driver version, so it follows nvidia bumps automatically.
    packages = lib.optional hasNvidia {
      appId = nvidiaGl;
      origin = "flathub";
    };
  };
}
