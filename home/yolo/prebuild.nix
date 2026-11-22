{ lib, pkgs, site, ... }:
# Fills hosts/yolo/binary-cache.nix with builds of every host marked `prebuild`
# in lib/site.nix, whenever nixos-config main moves. A user unit: slicer, rev and agent-skills are
# private, and only this user's git credential helper (tea) can fetch them.
let
  inherit (site) repo;
  roots = "/nix/var/nix/gcroots/binary-cache";

  # out-link name -> flake attribute
  targets = lib.concatMapAttrs (
    name: h:
    lib.optionalAttrs (h.prebuild or site.hostDefaults.prebuild) {
      "${name}-home" = ''homeConfigurations."${site.user}@${name}".activationPackage'';
      "${name}-system" = "nixosConfigurations.${name}.config.system.build.toplevel";
    }
  ) site.hosts;

  prebuild = pkgs.writeShellApplication {
    name = "nix-prebuild";
    runtimeInputs = [
      pkgs.git
      pkgs.nix
      pkgs.coreutils
    ];
    text = ''
      state="''${XDG_STATE_HOME:-$HOME/.local/state}/nix-prebuild"
      mkdir -p "$state"

      rev=$(git ls-remote ${repo} refs/heads/main | cut -f1)
      [ -n "$rev" ] || { echo "nix-prebuild: could not read main"; exit 1; }
      [ "$(cat "$state/rev" 2>/dev/null)" != "$rev" ] || exit 0

      flake="git+${repo}?rev=$rev"
      failed=0
      ${lib.concatStrings (
        lib.mapAttrsToList (name: attr: ''
          nix build --out-link ${roots}/${name} "$flake#"${lib.escapeShellArg attr} || failed=1
        '') targets
      )}
      # Recorded even on failure, or a broken rev rebuilds every tick.
      echo "$rev" > "$state/rev"
      exit "$failed"
    '';
  };
in
{
  systemd.user.services.nix-prebuild = {
    Unit.Description = "Pre-build the other hosts from nixos-config main for the binary cache";
    Service = {
      Type = "oneshot";
      ExecStart = lib.getExe prebuild;
      Environment = [
        "PATH=%h/.nix-profile/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin"
      ];
      Nice = 10;
    };
  };

  systemd.user.timers.nix-prebuild = {
    Unit.Description = "Poll nixos-config main for the binary cache pre-build";
    Timer = {
      OnBootSec = "5min";
      OnUnitInactiveSec = "10min";
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
