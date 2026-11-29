{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
# ~/.hermes is Nix-managed here: `hermes setup`, `hermes model` and
# `hermes config set` refuse to write config.yaml, so change settings below.
# Activation rewrites ~/.hermes/.env from secretsFile; put tokens there.
let
  claude = inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.default;
  home = config.home.homeDirectory;
  secretsFile = "${home}/.config/hermes/secrets.env";
  sessionTokenFile = "${home}/.config/hermes/session-token";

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
in
{
  imports = [ inputs.hermes-agent.homeManagerModules.default ];

  programs.hermes-agent = {
    enable = true;
    desktop.enable = true;
  };

  services.hermes-agent = {
    enable = true;
    gateway.enable = true;

    # Loopback only: the dashboard serves a shell (/api/pty) and yolo has no
    # firewall. Remote access is an SSH tunnel.
    backend = {
      mode = "dashboard";
      host = "127.0.0.1";
      port = 9119;
      inherit sessionTokenFile;
    };

    environmentFiles = [ secretsFile ];

    extraPlugins = [ claudeSubscription ];
    # The units only see this PATH, and the plugin execs `claude`.
    extraPackages = [ claude ];

    settings = {
      model = {
        provider = "claude-subscription-directsdk-experimental";
        default = "sonnet";
      };
      # Otherwise Hermes refreshes ~/.claude/.credentials.json itself; the
      # refresh token is single-use, so that logs Claude Code out.
      auth.adopt_external_logins = false;
    };
  };

  home.activation.hermesSessionToken = lib.hm.dag.entryBefore [ "hermesAgentSetup" ] ''
    if [ ! -s ${sessionTokenFile} ]; then
      $DRY_RUN_CMD install -d -m 0700 ${home}/.config/hermes
      $DRY_RUN_CMD sh -c '(umask 077; ${pkgs.openssl}/bin/openssl rand -hex 32 > ${sessionTokenFile})'
    fi
  '';
}
