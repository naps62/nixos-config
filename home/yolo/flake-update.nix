{ lib, pkgs, site, ... }:
# Weekly `nix flake update`, force-pushed to the `flake-update` branch and
# pre-built into the binary cache. Land it from main with:
#
#   git fetch origin && git merge --ff-only origin/flake-update && git push
let
  inherit (site) repo;
  roots = "/nix/var/nix/gcroots/binary-cache";

  # Same targets as nix-prebuild (prebuild.nix), with distinct out-link names
  # so the two never replace each other's roots.
  targets = lib.concatMapAttrs (
    name: h:
    lib.optionalAttrs (h.prebuild or site.hostDefaults.prebuild) {
      "update-${name}-home" = ''homeConfigurations."${site.user}@${name}".activationPackage'';
      "update-${name}-system" = "nixosConfigurations.${name}.config.system.build.toplevel";
    }
  ) site.hosts;

  flakeUpdate = pkgs.writeShellApplication {
    name = "nix-flake-update";
    runtimeInputs = [
      pkgs.git
      pkgs.nix
      pkgs.coreutils
    ];
    text = ''
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/nix-flake-update"
      clone="$state/repo"
      mkdir -p "$state"

      # A failure is recorded and the unit exits non-zero; the next attempt is
      # next week's timer, never a retry loop.
      fail() {
        echo "$(date -Is) $1" > "$state/last-failure"
        echo "nix-flake-update: $1" >&2
        exit 1
      }

      [ -d "$clone/.git" ] || git clone --quiet ${repo} "$clone" || fail "clone failed"
      cd "$clone"
      git fetch --quiet origin main || fail "fetch failed"
      git checkout --quiet -B flake-update origin/main
      git reset --quiet --hard origin/main

      nix flake update || fail "nix flake update failed"
      if git diff --quiet -- flake.lock; then
        echo "nix-flake-update: lock unchanged"
        exit 0
      fi
      git commit --quiet -m "chore(flake): update inputs" -- flake.lock
      rev=$(git rev-parse HEAD)

      if [ -n "''${FLAKE_UPDATE_DRY_RUN:-}" ]; then
        echo "nix-flake-update: dry run, stopping before push at $rev"
        git --no-pager diff --stat HEAD~1 HEAD
        exit 0
      fi

      git push --quiet --force origin HEAD:refs/heads/flake-update || fail "push failed"

      flake="git+file://$clone?rev=$rev"
      failed=0
      ${lib.concatStrings (
        lib.mapAttrsToList (name: attr: ''
          nix build --out-link ${roots}/${name} "$flake#"${lib.escapeShellArg attr} || failed=1
        '') targets
      )}
      [ "$failed" = 0 ] || fail "build failed for $rev"
      rm -f "$state/last-failure"
      echo "$rev" > "$state/rev"
    '';
  };
in
{
  systemd.user.services.nix-flake-update = {
    Unit.Description = "Weekly flake update on the flake-update branch, pre-built for the binary cache";
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe flakeUpdate;
      Environment = [
        "PATH=%h/.nix-profile/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin"
      ];
      Nice = 10;
    };
  };

  systemd.user.timers.nix-flake-update = {
    Unit.Description = "Weekly flake update for nixos-config";
    Timer = {
      OnCalendar = "Sun 03:00";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
