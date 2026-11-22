{ ... }:
{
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
