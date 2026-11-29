{
  pkgs,
  inputs,
  host,
  ...
}:
# The user services this box exists to run. claude-rc lives in
# ../common/programs/claude-rc, shared with konishi.
#
# rev comes from its own flake, so nix owns the build as well as the unit.
let
  sem = inputs.sem.packages.${pkgs.system}.default;
in
{
  # sem is here as well as on rev's unit: the shell uses it directly too.
  home.packages = [ sem ];

  # rev's unit comes from its flake module.
  #
  # Everything under ~, three levels deep — the worktrees live at
  # ~/<area>/<repo>/worktrees/<name>. sem gives entity-level diffs; without it
  # rev falls back to line diffs.
  services.rev = {
    enable = true;
    roots = [ "%h" ];
    depth = 3;
    semBin = "${sem}/bin/sem";
  };

  # One endpoint for every repo this config pins.
  services.nixAutodeploy = {
    enable = true;
    flake = host.flakePath;
    environmentFile = "%h/.config/nix-autodeploy/env";
    repos = {
      "yolo/rev".input = "rev";
      "yolo/agent-skills".input = "agent-skills";
    };
  };
}
# week-review is not here: its unit ships with the script it runs, in the
# agent-skills module. This host opts in with
# programs.agentSkills.*.enable in home/yolo/default.nix.
