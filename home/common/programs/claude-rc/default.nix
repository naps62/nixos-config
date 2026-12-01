{ pkgs, site, ... }:
# Claude Code Remote Control servers, one per project listed in
# ~/.config/claude-rc/projects. `claude-rc add <path>` edits the list, and a
# path unit reconciles the running instances whenever it changes.
#
# User units only run while the user has a session, so a host needs a login
# (or lingering) for the servers to be up.
let
  # A user unit gets almost no PATH by default; these are the profile dirs the
  # original units got for free from the system PATH on Ubuntu.
  toolPath = "%h/.local/bin:%h/.nix-profile/bin:/etc/profiles/per-user/${site.user}/bin:/run/current-system/sw/bin";

  # runtimeInputs is prepended to PATH, not a replacement, so `claude` still
  # resolves from the unit's own PATH.
  claude-rc-run = pkgs.writeShellApplication {
    name = "claude-rc-run";
    runtimeInputs = with pkgs; [
      git
      gawk
      coreutils
      jq
    ];
    text = builtins.readFile ./claude-rc-run;
  };

  claude-rc = pkgs.writeShellApplication {
    name = "claude-rc";
    runtimeInputs = with pkgs; [
      git
      gawk
      gnused
      gnugrep
      coreutils
      findutils
      systemd
    ];
    text = builtins.readFile ./claude-rc;
  };
in
{
  home.packages = [ claude-rc ];

  systemd.user.services.claude-rc-sync = {
    Unit.Description = "Reconcile Claude Remote Control servers with the project list";
    Service = {
      Type = "oneshot";
      ExecStart = "${claude-rc}/bin/claude-rc sync";
      Environment = [ "PATH=${toolPath}" ];
    };
    # This is what starts the instances at login.
    Install.WantedBy = [ "default.target" ];
  };

  systemd.user.services.claude-rc-trim = {
    Unit.Description = "Trim Claude Remote Control logs";
    Service = {
      Type = "oneshot";
      ExecStart = "${claude-rc}/bin/claude-rc trim";
    };
  };

  systemd.user.timers.claude-rc-trim = {
    Unit.Description = "Trim Claude Remote Control logs hourly";
    Timer = {
      OnStartupSec = "5min";
      OnUnitActiveSec = "1h";
    };
    Install.WantedBy = [ "timers.target" ];
  };

  # A plain file, NOT systemd.user.services: home-manager tries to start every
  # unit it manages, and starting a template without an instance is an error
  # ("missing the instance name"). `claude-rc sync` starts the instances.
  xdg.configFile."systemd/user/claude-rc@.service".text = ''
    [Unit]
    Description=Claude Code Remote Control (/%I)
    Documentation=https://code.claude.com/docs/en/remote-control
    After=network-online.target
    Wants=network-online.target
    StopWhenUnneeded=no

    [Service]
    Type=simple
    # Leading "-": a missing dir must not be fatal, or systemd fails with
    # 200/CHDIR before claude-rc-run can report the friendlier exit 78.
    WorkingDirectory=-/%I
    Environment=PATH=${toolPath}
    ExecStart=${claude-rc-run}/bin/claude-rc-run /%I
    # `always`, not `on-failure`: a >10min outage times the session out and the
    # process exits 0, which on-failure would not restart.
    Restart=always
    RestartSec=15
    # 78 = dir gone; 200 = systemd CHDIR failure. Without these, a deleted
    # project dir restart-loops every 15s forever.
    RestartPreventExitStatus=78 200
    StandardOutput=append:%h/.local/state/claude-rc/%i.log
    StandardError=inherit
  '';

  # systemd will not create the parent of StandardOutput=append:, and fails the
  # unit with 209/STDOUT if it is missing.
  home.file.".local/state/claude-rc/.keep".text = "";

  systemd.user.paths.claude-rc = {
    Unit.Description = "Watch the Claude Remote Control project list for edits";
    Path = {
      PathChanged = "%h/.config/claude-rc/projects";
      Unit = "claude-rc-sync.service";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
