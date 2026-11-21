{ pkgs, ... }:
{
  # Trialling GUI editors alongside neovim, for reviewing agent-generated
  # diffs. Drop the ones that don't stick.
  home.packages = with pkgs; [
    code-cursor
    # VSCodium and Cursor both default to Open VSX, which carries
    # GitHub.vscode-pull-request-github. Zed has no PR review at all.
    vscodium
  ];

  # settings.json stays editable from Zed; these keys are merged in on switch.
  programs.zed-editor = {
    enable = true;
    extensions = [ "catppuccin" ];
    userSettings.theme = {
      mode = "system";
      light = "Catppuccin Latte";
      dark = "Catppuccin Mocha";
    };
  };
}
