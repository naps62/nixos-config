{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.custom.theme) flavour colors;
  theme = c: ''
    set -g status-style "bg=#${c.mantle},fg=#${c.text}"

    # Left: session name
    set -g status-left-length 30
    set -g status-left "#[fg=#${c.mantle},bg=#${c.mauve},bold]  #S #[fg=#${c.mauve},bg=#${c.mantle},nobold] "

    # Right: continuum status + time
    set -g status-right-length 50
    set -g status-right "#[fg=#${c.overlay0}] #{?client_prefix,#[fg=#${c.yellow}]PREFIX ,}#[fg=#${c.overlay0},bg=#${c.mantle}] %H:%M #[fg=#${c.mantle},bg=#${c.mauve},bold] %d %b "

    # Window tabs
    set -g window-status-format "#[fg=#${c.overlay0}]  #I #W "
    set -g window-status-current-format "#[fg=#${c.mauve},bg=#${c.surface0},bold]  #I #W #[fg=#${c.surface0},bg=#${c.mantle}]"
    set -g window-status-separator ""

    # Pane borders
    set -g pane-border-style "fg=#${c.surface1}"
    set -g pane-active-border-style "fg=#${c.mauve}"

    # Message style
    set -g message-style "fg=#${c.mauve},bg=#${c.mantle},bold"
    set -g message-command-style "fg=#${c.mauve},bg=#${c.mantle}"

    # Copy mode
    setw -g mode-style "fg=#${c.mantle},bg=#${c.mauve}"
  '';
  dir = "${config.xdg.configHome}/tmux";
in
{
  programs.tmux = {
    enable = true;

    # The @plugin lines and the tpm bootstrap are stripped from tmux.conf:
    # home-manager writes the run-shell lines for these itself, and tpm would
    # otherwise try to git-clone them into ~/.tmux/plugins at runtime.
    plugins = with pkgs.tmuxPlugins; [
      sensible
      resurrect
      continuum
    ];

    extraConfig = builtins.readFile ./tmux.conf;
  };

  xdg.configFile."tmux/theme-${flavour.dark}.conf".text = theme colors.dark;
  xdg.configFile."tmux/theme-${flavour.light}.conf".text = theme colors.light;

  # Restyles a running server, if there is one.
  custom.theme.links.tmux = {
    path = "${dir}/theme.conf";
    dark = "${dir}/theme-${flavour.dark}.conf";
    light = "${dir}/theme-${flavour.light}.conf";
    reload = "${pkgs.tmux}/bin/tmux source-file ${dir}/theme.conf 2>/dev/null || true";
  };
}
