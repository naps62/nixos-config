# Local packages from ../pkgs. Applied to the home package set in flake.nix, so
# modules use pkgs.<name>, and exported as the flake's `packages`
# (`nix build .#pi`).
final: _prev: {
  blender-mcp = final.callPackage ../pkgs/blender-mcp/package.nix { };
  claude-desktop = final.callPackage ../pkgs/claude-desktop/package.nix { };
  pi = final.callPackage ../pkgs/pi/package.nix { };
}
