{ pkgs, ... }:
{
  # nixos-hardware's Intel module otherwise installs the i965 driver too, which
  # only serves pre-Broadwell GPUs.
  hardware.intelgpu.vaapiDriver = "intel-media-driver";

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      vpl-gpu-rt # or intel-media-sdk for QSV
      intel-media-driver
    ];
  };

  programs.xwayland.enable = true;
}
