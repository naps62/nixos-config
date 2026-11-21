{ config, pkgs, ... }:
{
  hardware = {
    graphics = {
      enable = true;
      extraPackages = with pkgs; [
        nvidia-vaapi-driver
      ];
    };
    nvidia = {
      modesetting.enable = true;
      # Blackwell (RTX 50xx) is unsupported by the proprietary kernel module.
      open = true;
      # Saves VRAM across suspend; needed for a clean resume (Moonlight wake).
      powerManagement.enable = true;
      nvidiaSettings = true;
      # 615 New Feature Branch, trialled since 2026-11-21: on 595 (stable)
      # some D3D12 Proton games hung the 5080 under Hyprland (Xid 109
      # CTX SWITCH TIMEOUT). Back to `stable` if 615 misbehaves.
      package = config.boot.kernelPackages.nvidiaPackages.latest;
    };
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  programs.xwayland.enable = true;

  # The driver caps its on-disk shader cache (~1 GB) and prunes it, so big
  # games recompile shaders and stutter on later launches. 12 GB cap, no
  # pruning.
  environment.sessionVariables = {
    __GL_SHADER_DISK_CACHE_SIZE = "12000000000";
    __GL_SHADER_DISK_CACHE_SKIP_CLEANUP = "1";
  };
}
