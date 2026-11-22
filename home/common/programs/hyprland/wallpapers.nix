{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.custom.hyprland;

  horizontalDir = "${config.home.homeDirectory}/.cache/wallpapers/3840x2160";
  verticalDir = "${config.home.homeDirectory}/.cache/wallpapers/2160x3840";

  # Catppuccin Mocha recolours from github.com/orangci/walls-catppuccin-mocha,
  # pinned to a commit so the files can't change under us. All 2048px wide or more.
  base = "https://raw.githubusercontent.com/orangci/walls-catppuccin-mocha/7bfdf10d16ad3a689f9f0cf3a0930da3d1a245a8";

  horizontal = map (f: "${base}/${f}") [
    "minimalist-black-hole.png"
    "soft-rose.jpg"
    "dark-star.jpg"
    "dark-waves.jpg"
    "galaxy-waves.jpg"
    "horizon-2.jpg"
    "puffy-stars.jpg"
    "pink-clouds.jpg"
    "snowflakes.jpg"
    "moon-beach.png"
    "lit-up-sky.png"
    "waves.png"
    "misty-boat.jpg"
  ];

  # Portrait outputs crop the centre of a landscape image, so only the ones
  # with a centred subject.
  vertical = map (f: "${base}/${f}") [
    "minimalist-black-hole.png"
    "soft-rose.jpg"
    "dark-star.jpg"
    "galaxy-waves.jpg"
    "puffy-stars.jpg"
    "misty-boat.jpg"
  ];

  # Wallpaper fetch script - downloads wallpapers to cache
  fetchScript = pkgs.writeShellScript "wallpaper-fetch" ''
    set -euo pipefail

    HORIZONTAL_DIR="$HOME/.cache/wallpapers/3840x2160"
    VERTICAL_DIR="$HOME/.cache/wallpapers/2160x3840"
    mkdir -p "$HORIZONTAL_DIR" "$VERTICAL_DIR"

    HORIZONTAL=(${builtins.concatStringsSep " " (map (url: ''"${url}"'') horizontal)})
    VERTICAL=(${builtins.concatStringsSep " " (map (url: ''"${url}"'') vertical)})

    download() {
      local url="$1"
      local dir="$2"
      local filename=$(basename "$url")
      local filepath="$dir/$filename"

      if [ ! -f "$filepath" ]; then
        echo "Downloading $filename..." >&2
        ${pkgs.curl}/bin/curl -sSL -o "$filepath" "$url" || {
          echo "Failed to download $url" >&2
          return 1
        }
      fi
    }

    # Drop anything no longer listed, so wpaperd stops picking it.
    prune() {
      local dir="$1"
      shift
      local keep=" $(for u in "$@"; do printf '%s ' "$(basename "$u")"; done)"
      for f in "$dir"/*; do
        [ -e "$f" ] || continue
        case "$keep" in
          *" $(basename "$f") "*) ;;
          *) echo "Removing $(basename "$f")" >&2; rm -f "$f" ;;
        esac
      done
    }
    prune "$HORIZONTAL_DIR" "''${HORIZONTAL[@]}"
    prune "$VERTICAL_DIR" "''${VERTICAL[@]}"

    echo "Fetching horizontal wallpapers..."
    for url in "''${HORIZONTAL[@]}"; do
      download "$url" "$HORIZONTAL_DIR"
    done

    echo "Fetching vertical wallpapers..."
    for url in "''${VERTICAL[@]}"; do
      download "$url" "$VERTICAL_DIR"
    done

    echo "Done. Wallpapers cached in:"
    echo "  Horizontal: $HORIZONTAL_DIR"
    echo "  Vertical:   $VERTICAL_DIR"
  '';

  # Pick one of the cached wallpapers for the focused output.
  wallpaperPick = pkgs.writeShellApplication {
    name = "wallpaper-pick";
    runtimeInputs = [
      pkgs.walker
      pkgs.wpaperd
      pkgs.jq
      inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland
    ];
    text = ''
      output=$(hyprctl -j monitors | jq -r '.[] | select(.focused) | .name')
      dir=${horizontalDir}
      for v in ${lib.escapeShellArgs cfg.verticalOutputs}; do
        [ "$v" = "$output" ] && dir=${verticalDir}
      done
      file=$(find "$dir" -maxdepth 1 -type f -printf '%f\n' | sort |
        walker --dmenu --placeholder "Wallpaper" --nohints) || exit 0
      [ -n "$file" ] && wpaperctl set "$dir/$file" "$output"
    '';
  };
in
{
  options.custom.hyprland.wallpaperPickCommand = lib.mkOption {
    type = lib.types.str;
    readOnly = true;
    default = lib.getExe wallpaperPick;
    description = "Absolute path to `wallpaper-pick`, for the swaync button.";
  };

  config = {
    home.packages = [ wallpaperPick ];
    home.file.".local/bin/wallpaper-fetch".source = fetchScript;

    # `any` covers every output not named in custom.hyprland.verticalOutputs,
    # which get the portrait set instead.
    services.wpaperd = {
      enable = true;
      settings = {
        default = {
          duration = "6h";
          sorting = "random";
          mode = "center";
        };
        any.path = horizontalDir;
      }
      // builtins.listToAttrs (
        map (output: {
          name = output;
          value.path = verticalDir;
        }) cfg.verticalOutputs
      );
    };
  };
}
