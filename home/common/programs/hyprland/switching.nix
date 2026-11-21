# macOS-style window and workspace switching:
#   ALT+Tab / ALT+SHIFT+Tab  Quickshell switcher, recent windows with live thumbnails
#   ALT+grave                same, only the focused app's windows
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

  qs = "${pkgs.quickshell}/bin/qs";
in
{
  xdg.configFile."quickshell/switcher/shell.qml".text =
    let
      names = [
        "base"
        "mantle"
        "surface0"
        "surface1"
        "mauve"
        "text"
        "subtext0"
      ];
    in
    builtins.replaceStrings (map (n: "@${n}@") names) (map (n: c.${n}) names) (
      builtins.readFile ./switcher/shell.qml
    );

  systemd.user.services.qs-switcher = {
    Unit = {
      Description = "Alt+Tab window switcher (Quickshell)";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${qs} -c switcher";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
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
            -- Draw over windows instead of shrinking them, which flickers.
            affectStrut = false,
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

      local function switcher(fn)
        return function()
          hl.exec_cmd("${qs} -c switcher ipc call switcher " .. fn .. " " .. hl.get_active_monitor().name)
        end
      end
      hl.bind("ALT + TAB", switcher("next"))
      hl.bind("ALT + SHIFT + TAB", switcher("prev"))
      hl.bind("ALT + grave", switcher("nextApp"))
      hl.bind("ALT + SHIFT + grave", switcher("prevApp"))
      -- Releasing Alt picks the highlighted window.
      hl.bind("ALT + ALT_L", hl.dsp.exec_cmd("${qs} -c switcher ipc call switcher commit"), { release = true, transparent = true, ignore_mods = true })

      hl.layer_rule({ match = { namespace = "qs-switcher" }, blur = true, ignore_alpha = 0.5, animation = "popin 90%" })
    '';
  };
}
