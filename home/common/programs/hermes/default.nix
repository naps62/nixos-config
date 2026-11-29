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
  # Generated once on activation; never in the store.
  dashboardAuth = "${config.home.homeDirectory}/.config/hermes/dashboard.env";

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

  mkUnit = description: args: extra: {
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
    }
    // extra;
  };
in
{
  imports = [ inputs.hermes-agent.homeManagerModules.default ];

  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  home.activation.hermesDashboardAuth = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -s ${dashboardAuth} ]; then
      $DRY_RUN_CMD install -d -m 0700 ${builtins.dirOf dashboardAuth}
      $DRY_RUN_CMD sh -c '(umask 077; {
        echo HERMES_DASHBOARD_BASIC_AUTH_USERNAME=naps
        echo HERMES_DASHBOARD_BASIC_AUTH_PASSWORD=$(${pkgs.openssl}/bin/openssl rand -base64 24 | tr -d "/+=")
        echo HERMES_DASHBOARD_BASIC_AUTH_SECRET=$(${pkgs.openssl}/bin/openssl rand -hex 32)
      } > ${dashboardAuth})'
    fi
  '';

  # A real copy, not a store symlink: Hermes stages provider plugins by copying
  # them, and read-only store modes make that copy fail (EACCES).
  home.activation.hermesSetup = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    if [ ! -e ${hermesHome}/config.yaml ]; then
      $DRY_RUN_CMD install -D -m 0600 ${seedConfig} ${hermesHome}/config.yaml
    fi

    plugin=${hermesHome}/plugins/claude-subscription-directsdk
    if [ "$(cat "$plugin/.nix-source" 2>/dev/null)" != ${claudeSubscription} ]; then
      $DRY_RUN_CMD rm -rf "$plugin"
      $DRY_RUN_CMD mkdir -p ${hermesHome}/plugins
      $DRY_RUN_CMD cp -r --no-preserve=mode,ownership ${claudeSubscription} "$plugin"
      $DRY_RUN_CMD sh -c "echo ${claudeSubscription} > $plugin/.nix-source"
    fi
  '';

  systemd.user.services = {
    hermes-gateway = mkUnit "Hermes Agent messaging gateway" [ "gateway" ] { };
    # On every interface (yolo has no firewall). A non-loopback bind turns on
    # Hermes' login gate, so the unit always gets the generated credentials.
    hermes-dashboard =
      mkUnit "Hermes Agent web dashboard"
        [
          "dashboard"
          "--host"
          "0.0.0.0"
          "--port"
          "9119"
          "--no-open"
        ]
        { EnvironmentFile = dashboardAuth; };
  };
}
