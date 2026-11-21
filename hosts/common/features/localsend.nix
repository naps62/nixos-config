{ pkgs, ... }:
{
  # LocalSend: AirDrop-style file sharing with phones and other machines on
  # the LAN. openFirewall opens 53317 TCP/UDP; that only matters if the
  # firewall comes back, since docker.nix turns it off.
  programs.localsend = {
    enable = true;
    openFirewall = true;
    # nixpkgs 1.18.0 needs libz.so.1 but leaves zlib off the RUNPATH, so it
    # only started from zsh (which exports zlib on LD_LIBRARY_PATH).
    package = pkgs.localsend.overrideAttrs (old: {
      nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.patchelf ];
      postFixup = (old.postFixup or "") + ''
        patchelf --add-rpath ${pkgs.zlib}/lib $out/app/localsend/localsend_app
      '';
    });
  };
}
