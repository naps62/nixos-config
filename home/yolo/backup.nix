{
  lib,
  pkgs,
  ...
}:
# File-level backup of this host to Proxmox Backup Server (ns `yolo`, datastore
# `backups`), daily, as the login user so every file is readable.
#
# Nothing secret is in Nix. At runtime the service reads:
#   ~/.config/pbs/yolo-token             API token secret (PBS_PASSWORD)
#   ~/.config/pbs/yolo-key.json          client encryption key
#   ~/.config/pbs/master-key-public.pem  master public key (recovery)
#
# One-time setup, by hand (the service refuses to run without the key):
#   proxmox-backup-client key create ~/.config/pbs/yolo-key.json --kdf none
#   chmod 600 ~/.config/pbs/yolo-key.json
# then escrow it in pass as proxmox/pbs-yolo-key. kdf none so the timer is unattended.
#
# Retention/prune and the offsite sync are configured on the PBS side.
let
  repository = "yolo@pbs!yolo@10.6.10.40:backups";
  fingerprint = "1C:33:88:1E:30:C1:50:53:A7:6B:50:34:54:73:CE:F2:34:92:C7:2D:D4:74:A9:81:22:81:12:49:23:7A:22:D7";

  # ~/.config subdirs worth keeping; the rest is browser profiles and app caches.
  configDirs = [
    "opnsense"
    "gh"
    "tea"
    "hermes"
    "claude-rc"
    "nix-autodeploy"
    "rev"
    "git"
    "systemd"
    "atuin"
    "process-compose"
  ];

  # Top-level trees, one pxar archive each. Names must be [a-z0-9-].
  trees = {
    hermes = ".hermes";
    claude = ".claude";
    ssh = ".ssh";
    gnupg = ".gnupg";
    homeassistant = "homeassistant";
    tea = "tea";
  };

  # Matched against paths inside every archive. Anchored ones (leading /) hit
  # the archive root only.
  excludes = [
    # ~/.hermes: downloaded tooling and regenerable caches, per profile too.
    "/tools"
    "/cache"
    "/image_cache"
    "/audio_cache"
    "/logs"
    "/profiles/*/tools"
    "/profiles/*/cache"
    "/profiles/*/image_cache"
    "/profiles/*/audio_cache"
    "/profiles/*/logs"
    # ~/.claude: downloaded CLI binaries and plugin checkouts.
    "/remote"
    "/plugins"
    "/shell-snapshots"
    "/statsig"
    # ~/.gnupg
    "S.gpg-agent*"
    "S.dirmngr"
    "S.keyboxd"
    # Build output and dependency trees, anywhere (mostly ~/tea).
    "target"
    "node_modules"
    "_build"
    "build"
    ".pub-cache"
    ".dart_tool"
    ".gradle"
    "deps"
    "dist"
    ".next"
    ".direnv"
    ".venv"
    "venv"
    "__pycache__"
    ".pytest_cache"
    ".cache"
    "result"
    "result-*"
    "*.o"
    # Runtime state that is meaningless after a restore.
    "*.sock"
    "*.pid"
    "*.lock"
  ];

  specs =
    lib.mapAttrsToList (name: dir: ''"${name}.pxar:$HOME/${dir}"'') trees
    ++ map (d: ''"config-${d}.pxar:$HOME/.config/${d}"'') configDirs
    ++ [ ''"files.pxar:$stage"'' ];

  backup = pkgs.writeShellApplication {
    name = "yolo-backup";
    runtimeInputs = [
      pkgs.proxmox-backup-client
      pkgs.coreutils
    ];
    text = ''
      cfg="$HOME/.config/pbs"
      [ -r "$cfg/yolo-key.json" ] || { echo "yolo-backup: $cfg/yolo-key.json missing; see home/yolo/backup.nix" >&2; exit 1; }

      # Single files can't be pxar roots, so they are staged into a directory.
      stage=$(mktemp -d)
      trap 'rm -rf "$stage"' EXIT
      for f in .env.claude .claude.json; do
        [ -e "$HOME/$f" ] && cp -p "$HOME/$f" "$stage/"
      done

      PBS_PASSWORD=$(cat "$cfg/yolo-token")
      export PBS_PASSWORD
      export PBS_REPOSITORY=${lib.escapeShellArg repository}
      export PBS_FINGERPRINT=${lib.escapeShellArg fingerprint}

      exec proxmox-backup-client backup \
        ${lib.concatStringsSep " \\\n        " specs} \
        --ns yolo \
        --backup-id yolo \
        --keyfile "$cfg/yolo-key.json" \
        --master-pubkey-file "$cfg/master-key-public.pem" \
        --change-detection-mode metadata \
        --skip-lost-and-found true \
        --entries-max 4194304 \
        ${lib.concatMapStringsSep " \\\n        " (e: "--exclude ${lib.escapeShellArg e}") excludes}
    '';
  };

  notify = pkgs.writeShellApplication {
    name = "yolo-backup-notify";
    runtimeInputs = [ pkgs.curl ];
    text = ''
      # NTFY_TOKEN comes from the nix-autodeploy env file.
      [ -n "''${NTFY_TOKEN:-}" ] || exit 0
      curl -fsS -X POST "https://ntfy.home.naps.pt/nix-autodeploy" \
        -H "Authorization: Bearer $NTFY_TOKEN" \
        -H "Title: yolo backup failed" \
        -d "yolo-backup.service failed; see journalctl --user -u yolo-backup" > /dev/null || true
    '';
  };
in
{
  home.packages = [ pkgs.proxmox-backup-client ];

  systemd.user.services.yolo-backup = {
    Unit = {
      Description = "Back up yolo to Proxmox Backup Server";
      OnFailure = [ "yolo-backup-notify.service" ];
      After = [ "network-online.target" ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe backup;
      Nice = 10;
      IOSchedulingClass = "idle";
    };
  };

  systemd.user.services.yolo-backup-notify = {
    Unit.Description = "Notify that the yolo backup failed";
    Service = {
      Type = "oneshot";
      EnvironmentFile = "-%h/.config/nix-autodeploy/env";
      ExecStart = lib.getExe notify;
    };
  };

  systemd.user.timers.yolo-backup = {
    Unit.Description = "Daily yolo backup to PBS";
    Timer = {
      OnCalendar = "daily";
      RandomizedDelaySec = "1h";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
