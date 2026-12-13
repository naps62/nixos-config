{ inputs, site, ... }:
{
  imports = [ inputs.hyprwhspr.nixosModules.default ];

  # Dictation daemon (user service) plus uinput and the `input` group it needs
  # to read the global shortcut. The user's config.json comes from
  # home/common/programs/dictation.nix. The model is a one-time manual
  # `hyprwhspr model download` per host.
  services.hyprwhspr = {
    enable = true;
    users = [ site.user ];
  };
}
