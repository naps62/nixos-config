{
  pkgs,
  inputs,
  host,
  ...
}:
# The user services this box exists to run. claude-rc lives in
# ../common/programs/claude-rc, shared with konishi.
#
let
  sem = inputs.sem.packages.${pkgs.system}.default;
in
{
  # sem for the shell.
  home.packages = [ sem ];

  # One endpoint for every repo this config pins.
  services.nixAutodeploy = {
    enable = true;
    flake = host.flakePath;
    environmentFile = "%h/.config/nix-autodeploy/env";
    repos = {
      "yolo/agent-skills".input = "agent-skills";
    };
  };
}
