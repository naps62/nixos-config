{ lib, ... }:
let
  # Catppuccin Mocha, mauve accent.
  mocha = {
    accent = "#cba6f7";
    red = "#f38ba8";
    green = "#a6e3a1";
    yellow = "#f9e2af";
    text = "#cdd6f4";
    overlay0 = "#6c7086";
    surface1 = "#45475a";
    surface0 = "#313244";
    base = "#1e1e2e";
    mantle = "#181825";
    crust = "#11111b";
  };

  # libadwaita 1.6+ reads these variables; the older @define-color names no
  # longer reach its widgets.
  vars = c: ''
    --accent-bg-color: ${c.accent};
    --accent-fg-color: ${c.crust};
    --accent-color: ${c.accent};
    --destructive-bg-color: ${c.red};
    --destructive-fg-color: ${c.crust};
    --destructive-color: ${c.red};
    --success-bg-color: ${c.green};
    --success-fg-color: ${c.crust};
    --success-color: ${c.green};
    --warning-bg-color: ${c.yellow};
    --warning-fg-color: ${c.crust};
    --warning-color: ${c.yellow};
    --error-bg-color: ${c.red};
    --error-fg-color: ${c.crust};
    --error-color: ${c.red};
    --window-bg-color: ${c.base};
    --window-fg-color: ${c.text};
    --view-bg-color: ${c.base};
    --view-fg-color: ${c.text};
    --headerbar-bg-color: ${c.mantle};
    --headerbar-fg-color: ${c.text};
    --headerbar-border-color: ${c.surface0};
    --headerbar-backdrop-color: ${c.base};
    --headerbar-shade-color: ${c.crust};
    --sidebar-bg-color: ${c.mantle};
    --sidebar-fg-color: ${c.text};
    --sidebar-backdrop-color: ${c.mantle};
    --sidebar-border-color: ${c.surface0};
    --secondary-sidebar-bg-color: ${c.mantle};
    --secondary-sidebar-fg-color: ${c.text};
    --secondary-sidebar-backdrop-color: ${c.mantle};
    --secondary-sidebar-border-color: ${c.surface0};
    --card-bg-color: ${c.surface0};
    --card-fg-color: ${c.text};
    --card-shade-color: ${c.crust};
    --dialog-bg-color: ${c.base};
    --dialog-fg-color: ${c.text};
    --popover-bg-color: ${c.surface0};
    --popover-fg-color: ${c.text};
    --popover-shade-color: ${c.crust};
    --thumbnail-bg-color: ${c.surface0};
    --thumbnail-fg-color: ${c.text};
    --shade-color: ${c.crust};
    --scrollbar-outline-color: ${c.surface1};
    --border-color: ${c.overlay0};
  '';
in
{
  # Orchis's gtk-4.0 CSS restyles libadwaita widgets and fights the palette.
  gtk.gtk4.theme = null;

  gtk.gtk4.extraCss = lib.mkAfter ''
    :root {
    ${vars mocha}
    }
  '';
}
