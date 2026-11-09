{
  pkgs,
  ...
}:
{
  imports = [
    ./codex.nix
    ./pi.nix
    ./ralph-claude-code.nix
  ];

  programs = {
    direnv = {
      enable = true;
      enableZshIntegration = true;
      nix-direnv.enable = true;

      # Add devenv support
      stdlib = ''
        # Load devenv's direnvrc lazily: it redefines _nix_import_env, which
        # breaks nix-direnv's `use flake` if sourced for every project.
        use_devenv() {
          eval "$(devenv direnvrc)"
          use_devenv "$@"
        }
      '';
    };
  };

  home.packages = with pkgs; [
    imagemagick
    inotify-tools
    devenv
    sshfs
    file
    nmap
    lsof
    croc
    opencode
    process-compose

    # typst
    typst
    typstyle

    ruby

    mkcert
    nss.tools

    tea

    just # project command runner
    lazydocker # docker TUI
    dust # du replacement
    duf # df replacement

    rtk # cli proxy the claude hooks rewrite commands through
    wget
    sqlite
    shellcheck
    cmake
    ninja
    git-filter-repo
    expect
    whois
    p7zip
    poppler-utils # pdftotext
    jpegoptim
    sshpass
  ];
}
