{ lib, ... }:
let
  # Catppuccin palettes (https://catppuccin.com/palette). Mocha for dark,
  # Latte for light, both with the mauve accent.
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
  latte = {
    accent = "#8839ef";
    red = "#d20f39";
    green = "#40a02b";
    yellow = "#df8e1d";
    text = "#4c4f69";
    overlay0 = "#9ca0b0";
    surface1 = "#bcc0cc";
    surface0 = "#ccd0da";
    base = "#eff1f5";
    mantle = "#e6e9ef";
    crust = "#dce0e8";
  };

  # libadwaita (1.6+) reads its palette from these CSS variables, so this
  # recolors every libadwaita app: Nautilus, and the portal file chooser that
  # Nautilus draws.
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
  # GTK4 drops the Orchis import: Orchis restyles libadwaita widgets and would
  # fight the palette below. GTK3 apps keep Orchis (gtk.theme).
  gtk.gtk4.theme = null;

  # The light block follows darkman, which flips the color-scheme gsetting that
  # libadwaita exposes to CSS as prefers-color-scheme.
  gtk.gtk4.extraCss = lib.mkAfter ''
    :root {
    ${vars mocha}
    }

    @media (prefers-color-scheme: light) {
      :root {
    ${vars latte}
      }
    }
  '';
}
