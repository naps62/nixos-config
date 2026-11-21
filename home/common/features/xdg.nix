_:
{
  home.sessionVariables.BROWSER = "google-chrome-stable";

  xdg = {
    userDirs = {
      enable = true;
      createDirectories = false;
      # Keep exporting XDG_*_DIR as session variables (new default is false).
      setSessionVariables = true;
      desktop = null;
      documents = null;
      download = "downloads";
      music = null;
      pictures = null;
      publicShare = null;
      templates = null;
      videos = null;
    };

    mimeApps = {
      enable = true;
      defaultApplications = {
        # web
        "text/html" = "google-chrome.desktop";
        "application/xhtml+xml" = "google-chrome.desktop";
        "x-scheme-handler/http" = "google-chrome.desktop";
        "x-scheme-handler/https" = "google-chrome.desktop";
        "x-scheme-handler/about" = "google-chrome.desktop";
        "x-scheme-handler/unknown" = "google-chrome.desktop";

        # slicer (Prusa account login redirect)
        "x-scheme-handler/prusaslicer" = "pt.naps.NapsSlicer.desktop";

        # video
        "video/mp4" = "mpv.desktop";
        "video/webm" = "mpv.desktop";
        "video/x-flv" = "mpv.desktop";
        "video/x-matroska" = "mpv.desktop";
        "video/x-ms-wmv" = "mpv.desktop";

        # images
        "image/jpeg" = "imv.desktop";
        "image/png" = "imv.desktop";

        # pdfs
        "application/pdf" = "org.pwmt.zathura.desktop";
        "application/fdf" = "org.pwmt.zathura.desktop";
        "application/pdx" = "org.pwmt.zathura.desktop";
        "application/x-pdf" = "org.pwmt.zathura.desktop";
        "application/xfdf" = "org.pwmt.zathura.desktop";

        # files
        "inode/directory" = "org.gnome.Nautilus.desktop";

        # 3d printing
        "model/3mf" = "PrusaSlicer.desktop";
        "application/x-3mf" = "PrusaSlicer.desktop";
        "model/stl" = "PrusaSlicer.desktop";
        "application/sla" = "PrusaSlicer.desktop";
      };
    };
  };
}
