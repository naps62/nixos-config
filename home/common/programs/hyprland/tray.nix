{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.custom.hyprland) scaled;
  px = n: "${toString (scaled n)}px";
  cfgDir = config.xdg.configHome;
  theme = config.custom.theme;

  # Same shape as walker and swaync: 2px mauve border, 10px corners,
  # translucent base so Hyprland's blur shows through.
  css = c: ''
    * {
      font-family: "FiraCode Nerd Font";
      min-height: 0;
    }

    window#waybar {
      background: transparent;
    }

    #tray {
      background: alpha(#${c.base}, 0.9);
      border: 2px solid #${c.mauve};
      border-radius: 10px;
      padding: 0 ${px 12};
    }

    #tray > .needs-attention {
      background: alpha(#${c.red}, 0.3);
      border-radius: 6px;
    }

    #tray menu {
      background: #${c.base};
      border: 1px solid #${c.surface1};
      border-radius: 8px;
      color: #${c.text};
    }

    #tray menu menuitem:hover {
      background: #${c.surface0};
    }
  '';
in
{
  # Tray-only waybar (StatusNotifierItem host for Steam, Discord, nm-applet,
  # kdeconnect, ...). It runs for the whole session so apps always find a
  # watcher to register with, but starts hidden: SUPER+B toggles it by sending
  # SIGUSR1, which is waybar's built-in show/hide.
  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings.tray = {
      layer = "top";
      position = "top";
      exclusive = false;
      start_hidden = true;
      height = scaled 36;
      margin-top = 8;
      margin-right = 8;
      modules-right = [ "tray" ];
      tray = {
        icon-size = scaled 20;
        spacing = scaled 12;
      };
    };
  };

  xdg.configFile = lib.mergeAttrsList (
    map (m: { "waybar/style-${theme.flavour.${m}}.css".text = css theme.colors.${m}; }) [
      "dark"
      "light"
    ]
  );

  # SIGUSR2 makes waybar reload the stylesheet (which also hides the tray again).
  custom.theme.links.tray = {
    path = "${cfgDir}/waybar/style.css";
    dark = "${cfgDir}/waybar/style-${theme.flavour.dark}.css";
    light = "${cfgDir}/waybar/style-${theme.flavour.light}.css";
    reload = "${pkgs.systemd}/bin/systemctl --user kill --kill-whom=main --signal=SIGUSR2 waybar.service || true";
  };

  home.packages = [
    (pkgs.writeShellScriptBin "tray-toggle" ''
      exec ${pkgs.systemd}/bin/systemctl --user kill --kill-whom=main --signal=SIGUSR1 waybar.service
    '')
  ];
}
