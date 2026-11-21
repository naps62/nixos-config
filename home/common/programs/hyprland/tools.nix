# Terminal UIs for Wi-Fi, Bluetooth and audio, plus satty for annotating
# screenshots. Each TUI gets a Walker entry and a floating kitty window.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.custom.hyprland) scaled;
  c = (import ../../theme/palette.nix).mocha;

  tuis = {
    impala = {
      name = "Wi-Fi (impala)";
      icon = "network-wireless";
      comment = "Connect to Wi-Fi networks";
    };
    bluetui = {
      name = "Bluetooth (bluetui)";
      icon = "bluetooth";
      comment = "Pair and connect Bluetooth devices";
    };
    wiremix = {
      name = "Audio mixer (wiremix)";
      icon = "audio-volume-high";
      comment = "Set volumes and audio devices";
    };
  };

  # kitty's --class sets the Wayland app-id, which the window rule matches.
  tuiCommand = n: "${config.programs.kitty.package}/bin/kitty --class tui-${n} ${pkgs.${n}}/bin/${n}";

  size = "${toString (scaled 1200)} ${toString (scaled 800)}";

  screenshotDir = "~/downloads/screenshots";
in
{
  options.custom.hyprland.tuiCommands = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    readOnly = true;
    default = lib.mapAttrs (n: _: tuiCommand n) tuis;
    description = "Commands that open each TUI (impala, bluetui, wiremix) in a floating kitty.";
  };

  config = {
    home.packages = map (n: pkgs.${n}) (builtins.attrNames tuis) ++ [ pkgs.satty ];

    xdg.desktopEntries = lib.mapAttrs (n: t: {
      inherit (t) name icon comment;
      exec = tuiCommand n;
      terminal = false;
      categories = [
        "Settings"
        "System"
      ];
    }) tuis;

    wayland.windowManager.hyprland.extraConfig = ''
      hl.window_rule({ match = { class = "tui-.*" }, float = true, size = "${size}", center = true })
      hl.window_rule({ match = { class = [[com\.gabm\.satty]] }, float = true })
    '';

    # Enter copies, saves next to the plain screenshots and closes. The arrow
    # tool is what most annotations start with.
    xdg.configFile."satty/config.toml".source = (pkgs.formats.toml { }).generate "satty.toml" {
      general = {
        initial-tool = "arrow";
        copy-command = "${pkgs.wl-clipboard}/bin/wl-copy";
        annotation-size-factor = 2;
        output-filename = "${screenshotDir}/%Y-%m-%d_%H-%M-%S-annotated.png";
        actions-on-enter = [
          "save-to-clipboard"
          "save-to-file"
          "exit"
        ];
        actions-on-escape = [ "exit" ];
        resize = {
          mode = "smart";
        };
        floating-hack = true;
      };
      font.family = "FiraCode Nerd Font";
      # Catppuccin accents; satty itself follows the GTK theme darkman sets.
      color-palette.palette = map (n: "#${c.${n}}ff") [
        "red"
        "peach"
        "yellow"
        "green"
        "blue"
        "mauve"
      ];
    };
  };
}
