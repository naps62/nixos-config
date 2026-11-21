_:
{
  # Internal panel at 1.5: the 13.5" 2880x1920 panel becomes a 1920x1280
  # logical desktop. Check the real mode with `hyprctl monitors` on first boot
  # and adjust the scale if the panel differs.
  wayland.windowManager.hyprland.extraConfig = ''
    hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1.5 })
    hl.monitor({ output = "", mode = "preferred", position = "auto-up", scale = 1 })
  '';
}
