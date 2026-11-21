# macOS-style window and workspace switching:
#   ALT+Tab / ALT+SHIFT+Tab  Quickshell switcher, recent windows with live thumbnails
#   ALT+grave                same, only the focused app's windows
#   SUPER+Tab                Hyprspace overview (Mission Control)
#   SUPER+grave              window spread for this workspace (App Exposé)
#   3-finger swipe           left/right switches workspace, up opens the overview,
#                            down opens the spread (or closes the overview)
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  # nixpkgs' hyprspace lags behind; build the pinned flake input against
  # nixpkgs' Hyprland, since plugins break on any ABI change.
  hyprspace = pkgs.hyprlandPlugins.hyprspace.overrideAttrs {
    version =
      let
        d = inputs.hyprspace.lastModifiedDate;
      in
      "0-unstable-${builtins.substring 0 4 d}-${builtins.substring 4 2 d}-${builtins.substring 6 2 d}";
    src = inputs.hyprspace;
  };
  palette = import ../../theme/palette.nix;
  c = palette.mocha;

  flavourFile = "${config.xdg.stateHome}/qs-switcher/flavour";

  overviewColors = c: ''
    panelColor = "rgba(${c.base}cc)",
    panelBorderColor = "rgb(${c.mauve})",
    workspaceActiveBackground = "rgba(${c.surface0}cc)",
    workspaceInactiveBackground = "rgba(${c.mantle}cc)",
    workspaceActiveBorder = "rgb(${c.mauve})",
    workspaceInactiveBorder = "rgb(${c.surface1})",
  '';

  # The switcher watches flavourFile; the overview is a Hyprland plugin, so its
  # colours are pushed straight into the running config.
  switchTo = flavour: ''
    mkdir -p "$(dirname ${flavourFile})"
    echo ${flavour} > ${flavourFile}
    ${pkgs.hyprland}/bin/hyprctl eval ${
      lib.escapeShellArg "hl.config({ plugin = { overview = { ${
        builtins.replaceStrings [ "\n" ] [ " " ] (overviewColors palette.${flavour})
      } } } })"
    } >/dev/null 2>&1 || true
  '';

  qs = "${pkgs.quickshell}/bin/qs";
in
{
  xdg.configFile =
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
      vars = [ "@flavourFile@" ] ++ map (n: "@mocha.${n}@") names ++ map (n: "@latte.${n}@") names;
      values = [ flavourFile ] ++ map (n: palette.mocha.${n}) names ++ map (n: palette.latte.${n}) names;
    in
    {
      "quickshell/switcher/shell.qml".text = builtins.replaceStrings vars values (
        builtins.readFile ./switcher/shell.qml
      );
      "quickshell/switcher/Expose.qml".source = ./switcher/Expose.qml;
    };

  services.darkman = {
    darkModeScripts.switcher = switchTo "mocha";
    lightModeScripts.switcher = switchTo "latte";
  };

  # darkman writes this on start; this covers the first login before it does.
  home.activation.switcherFlavour = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    [ -e ${flavourFile} ] || { run mkdir -p "$(dirname ${flavourFile})"; run sh -c 'echo mocha > ${flavourFile}'; }
  '';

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
    plugins = [ hyprspace ];
    extraConfig = ''
      hl.config({
        plugin = {
          overview = {
            ${overviewColors c}
            panelBorderWidth = 2,
            workspaceBorderSize = 2,
            centerAligned = true,
            -- Swipes go through hl.gesture below, so up and down can differ.
            disableGestures = true,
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

      -- Hyprspace exposes no open/closed state, so track it here. It can go
      -- stale when the overview closes itself; the next swipe resyncs it.
      local overview_open = false
      local function overview(open)
        overview_open = open
        if open then hl.plugin.overview.open() else hl.plugin.overview.close() end
      end

      local function spread_open()
        for _, l in ipairs(hl.get_layers()) do
          if l.namespace == "qs-expose" then return true end
        end
        return false
      end

      -- Window spread (macOS App Exposé) for the active workspace.
      local function spread()
        local mon = hl.get_active_monitor()
        local parts = { mon.name, mon.x .. "," .. mon.y }
        for _, w in ipairs(hl.get_workspace_windows(hl.get_active_workspace())) do
          if w.mapped and not w.hidden then
            local class = (w.class or ""):gsub("[^%w%._%-]", "")
            table.insert(parts, table.concat({ w.address, w.at.x, w.at.y, w.size.x, w.size.y, class }, ","))
          end
        end
        hl.exec_cmd("${qs} -c switcher ipc call switcher expose '" .. table.concat(parts, ";") .. "'")
      end

      local function overview_toggle() overview(not overview_open) end
      -- Global so the top hot edge can call it through `hyprctl eval`.
      _G.overview_toggle = overview_toggle
      hl.bind("SUPER + TAB", overview_toggle)
      hl.bind("SUPER + GRAVE", spread)

      hl.gesture({ fingers = 3, direction = "up", action = function()
        if spread_open() then
          hl.exec_cmd("${qs} -c switcher ipc call switcher exposeClose")
        else
          overview(true)
        end
      end })
      hl.gesture({ fingers = 3, direction = "down", action = function()
        if overview_open then overview(false) else spread() end
      end })

      local function clean(str)
        local out = tostring(str or ""):gsub("[^%w%._%- ]", "")
        return out
      end

      -- Every window outside special workspaces, most recently focused first.
      local function window_list()
        local wins = {}
        for _, w in ipairs(hl.get_windows()) do
          if w.mapped and not w.hidden and w.workspace and w.workspace.id > 0 then
            table.insert(wins, w)
          end
        end
        local function rank(w)
          return (w.focus_history_id or -1) < 0 and math.huge or w.focus_history_id
        end
        table.sort(wins, function(a, b) return rank(a) < rank(b) end)
        local parts = {}
        for _, w in ipairs(wins) do
          table.insert(parts, table.concat({ w.address, w.workspace.id, clean(w.workspace.name), clean(w.class) }, ","))
        end
        return table.concat(parts, ";")
      end

      local function switcher(fn)
        return function()
          hl.exec_cmd("${qs} -c switcher ipc call switcher " .. fn .. " " .. hl.get_active_monitor().name .. " '" .. window_list() .. "'")
        end
      end
      hl.bind("ALT + TAB", switcher("next"))
      hl.bind("ALT + SHIFT + TAB", switcher("prev"))
      hl.bind("ALT + grave", switcher("nextApp"))
      hl.bind("ALT + SHIFT + grave", switcher("prevApp"))
      -- Releasing Alt picks the highlighted window.
      hl.bind("ALT + ALT_L", hl.dsp.exec_cmd("${qs} -c switcher ipc call switcher commit"), { release = true, transparent = true, ignore_mods = true })

      hl.layer_rule({ match = { namespace = "qs-expose" }, no_anim = true })
      hl.layer_rule({ match = { namespace = "qs-switcher" }, blur = true, ignore_alpha = 0.5, animation = "popin 90%" })
    '';
  };
}
