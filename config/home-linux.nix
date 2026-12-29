# Linux home-manager config: home-common.nix plus the Umbriel/Noctalia desktop
# stack, GTK theming, and packages/xdg entries that don't apply (or don't
# build) on macOS. Loaded by the NixOS config via the home-manager module.
{ pkgs, lib, ... }:
let
  # Every type Helix's desktop entry claims. Neovim's claims the same ones, so
  # without an explicit default Helix can win. Other text types (markdown,
  # JSON, ...) fall back to text/plain.
  textMimeTypes = [
    "text/plain"
    "text/english"
    "text/x-makefile"
    "text/x-c++hdr"
    "text/x-c++src"
    "text/x-chdr"
    "text/x-csrc"
    "text/x-java"
    "text/x-moc"
    "text/x-pascal"
    "text/x-tcl"
    "text/x-tex"
    "text/x-c"
    "text/x-c++"
    "application/x-shellscript"
  ];
in
{
  imports = [
    ./home-common.nix
    ./firefox # pkgs.firefox isn't packaged for Darwin
  ];

  home.homeDirectory = "/home/colby";

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "application/pdf" = [ "org.pwmt.zathura.desktop" ];
      "x-scheme-handler/http" = [ "firefox.desktop" ];
      "x-scheme-handler/https" = [ "firefox.desktop" ];
      "x-scheme-handler/chrome" = [ "firefox.desktop" ];
      "text/html" = [ "firefox.desktop" ];
      "application/xhtml+xml" = [ "firefox.desktop" ];
      "application/x-extension-htm" = [ "firefox.desktop" ];
      "application/x-extension-html" = [ "firefox.desktop" ];
      "application/x-extension-shtml" = [ "firefox.desktop" ];
      "application/x-extension-xhtml" = [ "firefox.desktop" ];
      "application/x-extension-xht" = [ "firefox.desktop" ];
      "x-scheme-handler/claude-cli" = [ "claude-code-url-handler.desktop" ];
    }
    // lib.genAttrs textMimeTypes (_: [ "org.neovim.nvim.desktop" ]);
  };

  xdg.configFile = {
    umbriel.source = ./umbriel;
    noctalia.source = ./noctalia;
    wallpapers.source = ./wallpapers;
    foot.source = ./foot;
    zathura.source = ./zathura;
  };

  # Nixpkgs 25.05 moved the location of nerdfonts and apps don't like it
  # We copy the fonts to the old location so our apps are happy
  home.file.".local/share/fonts/NerdFonts" = {
    source = "${pkgs.nerd-fonts.jetbrains-mono}/share/fonts/truetype/NerdFonts/JetBrainsMono";
    recursive = true;
  };

  fonts.fontconfig.enable = true;

  gtk = {
    enable = true;
    gtk4.theme = null;
    theme = {
      name = "WhiteSur-Dark";
      package = pkgs.whitesur-gtk-theme.override {
        colorVariants = [ "dark" ];
        opacityVariants = [ "normal" ];
        altVariants = [ "normal" ];
        schemeVariants = [ "standard" ];
      };
    };
    iconTheme = {
      name = "WhiteSur-dark";
      package = pkgs.whitesur-icon-theme;
    };
  };

  home.packages = with pkgs; [
    # Umbriel / Wayland desktop
    noctalia
    foot
    libnotify
    wl-clipboard

    # File / doc viewers
    luciole
    zathura
    mupdf
    xdg-utils

    bubblewrap

    # freecad has no aarch64-darwin build in nixpkgs
    freecad

    # Creative / CAD
    godot
    inkscape
    openscad

    # Media
    mpv

    # Misc
    nerd-fonts.jetbrains-mono
  ];
}
