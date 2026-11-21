{
  pkgs,
  lib,
  config,
  ...
}:
let
  destination = "${config.home.homeDirectory}/downloads/localsend";
  prefs = "${config.xdg.dataHome}/org.localsend.localsend_app/shared_preferences.json";
  # Installed by hosts/common/features/localsend.nix, which carries the
  # per-sender patch; the home config is standalone, so reference it by path.
  localsend = "/run/current-system/sw/bin/localsend_app";
in
{
  # LocalSend rewrites this file from memory on any settings change, so an
  # edit made while it runs is lost until the next activation.
  home.activation.localsendDestination = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p ${destination} "$(dirname ${prefs})"
    [ -s ${prefs} ] || run sh -c 'echo "{}" > ${prefs}'
    tmp="$(mktemp)"
    ${pkgs.jq}/bin/jq --arg d ${destination} '."flutter.ls_destination" = $d' ${prefs} > "$tmp" \
      && run mv "$tmp" ${prefs} || rm -f "$tmp"
  '';

  systemd.user.services.localsend = {
    Unit = {
      Description = "LocalSend (tray)";
      PartOf = [ "graphical-session.target" ];
      After = [
        "graphical-session.target"
        # waybar hosts the tray; the icon only shows if it registers first.
        "waybar.service"
      ];
    };
    Service = {
      ExecStart = "${localsend} --hidden";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
