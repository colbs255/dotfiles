# Linux home-manager config: home-common.nix plus the Umbriel/Noctalia desktop
# stack, GTK theming, and packages/xdg entries that don't apply (or don't
# build) on macOS. Loaded by the NixOS config via the home-manager module.
{ pkgs, ... }:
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
      # Other text types (source code, markdown, JSON, ...) fall back to this.
      "text/plain" = [ "org.neovim.nvim.desktop" ];
    };
  };

  xdg.configFile = {
    umbriel.source = ./umbriel;
    noctalia.source = ./noctalia;
    wallpapers.source = ./wallpapers;
    foot.source = ./foot;
    zathura.source = ./zathura;
  };

  xdg.dataFile."noctalia/plugins/upgrade".source = ./noctalia/plugins/upgrade;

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

    # Bitwarden vault picker, bound to Mod+B in Umbriel.
    (writeShellApplication {
      name = "bw-pick";
      runtimeInputs = [
        bitwarden-cli
        fzf
        jq
        libnotify
        util-linux # setsid
        wl-clipboard
      ];
      text = builtins.readFile ./bitwarden/bw-pick.sh;
    })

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
