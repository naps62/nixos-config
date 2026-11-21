{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ../common/programs/default.nix
    ../common/programs/ai-gui.nix
    ../common/programs/desktop
    ../common/programs/hyprland
    ../common/programs/kitty
    ../common/programs/gpg.nix
    ../common/programs/rev
    ../common/programs/nix-autodeploy
    ../common/features/xdg.nix
    ./monitors.nix
    ./prebuild.nix
    ./services.nix
    ../common/programs/claude-rc
    ./ssh.nix
  ];

  custom.hyprland.cursorSize = 32;

  # Amber, and a different silhouette to the Catppuccin cursor — this desktop is only ever seen
  # inside a Moonlight window, so the cursor has to be tellable at a glance from
  # the client's own. Same theme in both modes; darkman would otherwise swap it.
  custom.hyprland.cursorPackage = pkgs.bibata-cursors;
  custom.hyprland.cursorTheme = {
    dark = "Bibata-Modern-Amber";
    light = "Bibata-Modern-Amber";
  };

  # Headless browser driver the agent tooling shells out to. Was a global npm
  # install on the ubuntu box.
  home.packages = [ pkgs.agent-browser ];

  # This is the one box that runs the agent-skills units; each starts a session,
  # so a second machine enabling them would run the same job twice.
  programs.agentSkills = {
    machine = "yolo";
    prDaemon.enable = false;
    hourlog.enable = true;
    weekReview.enable = true;
  };
  programs.nh.flake = "/home/naps62/tea/nixos-config";

  # Idle lock and dpms-off blank the virtual output: Sunshine then captures a
  # flat frame and Moonlight goes black, with no console to unlock from.
  services.hypridle.enable = lib.mkForce false;

  # Blur and shadow cost a fullscreen pass per frame, and every frame here is
  # also x264-encoded for the stream — on a virtio-gpu with no VirGL, in software.
  wayland.windowManager.hyprland.extraConfig = ''
    hl.config({
      decoration = {
        blur = { enabled = false },
        shadow = { enabled = false },
      },
    })
  '';
}
