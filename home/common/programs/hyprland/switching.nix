# macOS-style window and workspace switching:
#   ALT+Tab / ALT+SHIFT+Tab  hyprshell, recent windows on this monitor
#   ALT+grave                hyprshell, recent windows of the focused app
#   SUPER+Tab                Hyprspace overview (Mission Control)
#   3-finger swipe           left/right switches workspace, up/down toggles overview
{
  pkgs,
  inputs,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
  c = (import ../../theme/palette.nix).mocha;

  switcher = {
    key = "Tab";
    modifier = "alt";
    filter_by = [ "current_monitor" ];
    switch_workspaces = false;
    kill_key = "q";
    exclude_workspaces = "special:.*";
  };
in
{
  services.hyprshell = {
    enable = true;
    package = inputs.hyprshell.packages.${system}.hyprshell;
    systemd.enable = true;
    # The overview and launcher stay off: Hyprspace and Walker own those.
    settings = {
      version = 4;
      windows = {
        scale = 7.5;
        items_per_row = 6;
        switch = switcher;
        switch_2 = switcher // {
          key = "grave";
          filter_by = [ "same_class" ];
        };
      };
    };
    style = ''
      :root {
        --border-color: #${c.surface1};
        --border-color-active: #${c.mauve};
        --bg-color: alpha(#${c.base}, 0.80);
        --bg-color-hover: #${c.surface0};
        --border-radius: 10px;
        --border-size: 2px;
        --border-style: solid;
        --text-color: #${c.text};
        --window-padding: 3px;
        --bg-window-color: alpha(#${c.mantle}, 0.90);
      }
    '';
  };

  wayland.windowManager.hyprland = {
    plugins = [ inputs.hyprspace.packages.${system}.Hyprspace ];
    extraConfig = ''
      hl.config({
        plugin = {
          overview = {
            panelColor = "rgba(${c.base}cc)",
            panelBorderColor = "rgb(${c.mauve})",
            panelBorderWidth = 2,
            workspaceActiveBackground = "rgba(${c.surface0}cc)",
            workspaceInactiveBackground = "rgba(${c.mantle}cc)",
            workspaceActiveBorder = "rgb(${c.mauve})",
            workspaceInactiveBorder = "rgb(${c.surface1})",
            workspaceBorderSize = 2,
            centerAligned = true,
            autoDrag = true,
            exitOnClick = true,
            switchOnDrop = true,
            exitOnSwitch = true,
            showNewWorkspace = true,
            showEmptyWorkspace = false,
            showSpecialWorkspace = false,
          },
        },
      })

      hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

      hl.bind("SUPER + TAB", function() hl.plugin.overview.toggle() end)

      hl.layer_rule({ match = { namespace = "hyprshell_switch" }, blur = true, ignore_alpha = 0.5 })
    '';
  };
}
