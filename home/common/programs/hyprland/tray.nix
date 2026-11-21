{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.custom.hyprland) scaled;
  palette = import ../../theme/palette.nix;
  px = n: "${toString (scaled n)}px";
  cfgDir = config.xdg.configHome;

  # darkman points style.css at one of these and SIGUSR2 makes waybar reload
  # it (which also hides the tray again).
  switchTo = flavour: ''
    ln -sfn ${cfgDir}/waybar/style-${flavour}.css ${cfgDir}/waybar/style.css
    ${pkgs.systemd}/bin/systemctl --user kill --kill-whom=main --signal=SIGUSR2 waybar.service || true
  '';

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
    map (f: { "waybar/style-${f}.css".text = css palette.${f}; }) [
      "mocha"
      "latte"
    ]
  );

  services.darkman = {
    darkModeScripts.tray = switchTo "mocha";
    lightModeScripts.tray = switchTo "latte";
  };

  # darkman sets this on start; this covers the first login before it does.
  home.activation.trayStyleLink = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    [ -e ${cfgDir}/waybar/style.css ] || run ln -sfn ${cfgDir}/waybar/style-mocha.css ${cfgDir}/waybar/style.css
  '';

  home.packages = [
    (pkgs.writeShellScriptBin "tray-toggle" ''
      exec ${pkgs.systemd}/bin/systemctl --user kill --kill-whom=main --signal=SIGUSR1 waybar.service
    '')
  ];
}
