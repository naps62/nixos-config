{ pkgs, ... }:
let
  receiveController = "lib/provider/network/server/controller/receive_controller.dart";
in
{
  # LocalSend: AirDrop-style file sharing with phones and other machines on
  # the LAN. openFirewall opens 53317 TCP/UDP; that only matters if the
  # firewall comes back, since docker.nix turns it off.
  # Destination folder and autostart: home/common/features/localsend.nix.
  programs.localsend = {
    enable = true;
    openFirewall = true;
    package = pkgs.localsend.overrideAttrs (old: {
      # No upstream per-sender option: save into <destination>/<sender alias>/.
      # Alias is the favorite's name if known, else what the sender reports.
      postPatch = (old.postPatch or "") + ''
        substituteInPlace ${receiveController} \
          --replace-fail "import 'dart:convert';" \
            "import 'dart:convert';
        import 'package:path/path.dart' as p;" \
          --replace-fail "          destinationDirectory: destinationDir," \
            "          destinationDirectory: p.join(destinationDir, _senderFolder(server.ref.read(favoritesProvider).firstWhereOrNull((e) => e.fingerprint == senderFingerprint)?.alias ?? event.info.alias)),"
        cat >> ${receiveController} <<'EOF'

        /// Folder name for a sender alias: no path separators, control
        /// characters or leading dots, so it cannot leave the destination.
        String _senderFolder(String alias) {
          final cleaned = alias.replaceAll(RegExp(r'[/\\\x00-\x1f]'), '_').replaceFirst(RegExp(r'^\.+'), "").trim();
          return cleaned.isEmpty ? 'unknown' : cleaned;
        }
        EOF
      '';

      # nixpkgs 1.18.0 needs libz.so.1 but leaves zlib off the RUNPATH, so it
      # only started from zsh (which exports zlib on LD_LIBRARY_PATH).
      nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.patchelf ];
      postFixup = (old.postFixup or "") + ''
        patchelf --add-rpath ${pkgs.zlib}/lib $out/app/localsend/localsend_app
      '';
    });
  };
}
