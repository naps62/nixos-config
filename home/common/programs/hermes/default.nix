{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
# Nix installs Hermes and runs its daemons, but ~/.hermes belongs to Hermes:
# `hermes setup`, `hermes model` and `hermes config set` own config.yaml and
# .env. services.hermes-agent stays off because it marks the home managed.
let
  hermes = config.programs.hermes-agent.package;
  claude = inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.default;
  hermesHome = "${config.home.homeDirectory}/.hermes";

  # Official provider plugin: runs each turn through the real `claude` CLI on
  # its subscription login. Sha is the one Hermes' plugin catalog pins.
  claudeSubscription = pkgs.runCommand "claude-subscription-directsdk" { } ''
    cp -r ${
      pkgs.fetchFromGitHub {
        owner = "NousResearch";
        repo = "hermes-official-plugins";
        rev = "968160cec673d7c41b225e51604cc47048ceca8f";
        hash = "sha256-ispIxsQgIYNYUl6i+u6+r254E2dW0JF056Oq7bxUtqg=";
      }
    }/claude-subscription-directsdk $out
  '';

  # Written only when config.yaml is absent; Hermes owns it from then on.
  # adopt_external_logins: otherwise Hermes refreshes ~/.claude/.credentials.json
  # itself, and the single-use refresh token then logs Claude Code out.
  seedConfig = pkgs.writeText "hermes-seed-config.yaml" ''
    model:
      provider: claude-subscription-directsdk-experimental
      default: sonnet
    auth:
      adopt_external_logins: false
  '';

  mkUnit = description: args: {
    Unit = {
      Description = description;
      After = [ "default.target" ];
      ConditionPathExists = "${hermesHome}/config.yaml";
      StartLimitIntervalSec = 300;
      StartLimitBurst = 5;
    };
    Install.WantedBy = [ "default.target" ];
    Service = {
      ExecStart = lib.escapeShellArgs ([ (lib.getExe' hermes "hermes") ] ++ args);
      Environment = [
        "HERMES_HOME=${hermesHome}"
        "PATH=${
          lib.makeBinPath [
            hermes
            claude
            pkgs.bash
            pkgs.coreutils
            pkgs.git
          ]
        }"
      ];
      WorkingDirectory = config.home.homeDirectory;
      Restart = "on-failure";
      RestartSec = 10;
      UMask = "0077";
    };
  };
in
{
  imports = [ inputs.hermes-agent.homeManagerModules.default ];

  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  home.file.".hermes/plugins/claude-subscription-directsdk".source = claudeSubscription;

  home.activation.hermesSeedConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e ${hermesHome}/config.yaml ]; then
      $DRY_RUN_CMD install -D -m 0600 ${seedConfig} ${hermesHome}/config.yaml
    fi
  '';

  systemd.user.services = {
    hermes-gateway = mkUnit "Hermes Agent messaging gateway" [ "gateway" ];
    # Loopback only: the dashboard serves a shell (/api/pty) and yolo has no
    # firewall. Remote access is an SSH tunnel.
    hermes-dashboard = mkUnit "Hermes Agent web dashboard" [
      "dashboard"
      "--host"
      "127.0.0.1"
      "--port"
      "9119"
      "--no-open"
    ];
  };
}
