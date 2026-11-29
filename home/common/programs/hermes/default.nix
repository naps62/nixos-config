{ inputs, ... }:
# Hermes Agent CLI (`hermes`). Interactive only: services.hermes-agent stays off,
# because enabling it makes ~/.hermes/config.yaml Nix-managed and the CLI then
# refuses `hermes setup` / `hermes model`. API keys live in ~/.hermes/.env,
# written by `hermes setup`, never in this repo.
{
  imports = [ inputs.hermes-agent.homeManagerModules.default ];

  programs.hermes-agent.enable = true;
}
