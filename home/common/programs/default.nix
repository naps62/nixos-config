{
  lib,
  config,
  site,
  ...
}:
{
  imports = [
    ./zsh.nix
    ./nix.nix
    ./neovim
    ./rust.nix
    ./elixir.nix
    ./nodejs.nix
    ./git
    ./solidity.nix
    ./dev.nix
    ./cpp.nix
    ./claude
    ./ssh.nix
    ./tmux.nix
    ../theme
  ];

  programs = {
    home-manager.enable = true;
  };

  home = {
    username = lib.mkDefault site.user;
    homeDirectory = lib.mkDefault "/home/${config.home.username}";
    stateVersion = lib.mkDefault "24.05";
    sessionPath = [ "$HOME/.local/bin" ];
  };
}
