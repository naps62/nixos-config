{
  config,
  lib,
  pkgs,
  ...
}:
let
  palette = import ../theme/palette.nix;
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
  # Repoint the symlink and restyle a running server, if there is one.
  switchTo = flavour: ''
    ln -sfn ${dir}/theme-${flavour}.conf ${dir}/theme.conf
    ${pkgs.tmux}/bin/tmux source-file ${dir}/theme.conf 2>/dev/null || true
  '';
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

  xdg.configFile."tmux/theme-mocha.conf".text = theme palette.mocha;
  xdg.configFile."tmux/theme-latte.conf".text = theme palette.latte;

  services.darkman = {
    darkModeScripts.tmux = switchTo "mocha";
    lightModeScripts.tmux = switchTo "latte";
  };

  # darkman sets this on start; this covers hosts or logins before it does.
  home.activation.tmuxTheme = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    [ -e ${dir}/theme.conf ] || run ln -sfn ${dir}/theme-mocha.conf ${dir}/theme.conf
  '';
}
