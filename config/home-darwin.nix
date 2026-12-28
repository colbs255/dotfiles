# macOS home-manager config: home-common.nix plus mac-specific config.
{ pkgs, lib, ... }:
{
  imports = [ ./home-common.nix ];

  home.homeDirectory = "/Users/colby";

  # Standalone home-manager only: on NixOS, configuration.nix handles these.
  nix = {
    package = pkgs.nix;
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
  };
  programs.home-manager.enable = true;

  xdg.configFile.alacritty.source = ./alacritty;
  xdg.configFile.rex.source = ./rex;
  # zsh reads ~/.zshrc, not ~/.config, so this one goes in home.file.
  home.file.".zshrc".source = ./zsh/.zshrc;

  # GUI apps don't play well when installed with Nix, so we use Homebrew instead.
  home.activation.brewBundle = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    /opt/homebrew/bin/brew bundle --file="${./homebrew/Brewfile}"
  '';
}
