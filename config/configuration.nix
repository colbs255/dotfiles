{ config, pkgs, ... }:

{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  # Bootloader
  # Menu is hidden; hold Space during boot to show it
  boot.loader.timeout = 0;
  boot.loader.systemd-boot.enable = true;
  # /boot is only 512M; keep old kernels/initrds from filling it up
  boot.loader.systemd-boot.configurationLimit = 5;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Networking
  networking.networkmanager.enable = true;
  services.openssh.enable = pkgs.lib.mkForce false;
  networking.firewall.enable = true;
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  services.blueman.enable = true;

  services.getty = {
    extraArgs = [ "--skip-login" ];
    loginOptions = "-p -- colby";
  };

  # Devices
  services.devmon.enable = true;
  services.gvfs.enable = true;
  services.udisks2.enable = true;
  services.fwupd.enable = true;

  # Flatpak
  services.flatpak.enable = true;
  xdg.portal.enable = true;
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  # Containers
  virtualisation.podman = {
    enable = true;
    dockerCompat = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  programs.umbriel.enable = true;
  # Second session, running the Caelestia shell. Start it from a TTY with
  # `start-hyprland`, after exiting Umbriel (they share one systemd user session).
  programs.hyprland.enable = true;
  # Umbriel's module overrides Hyprland's own portal defaults, so set them here.
  xdg.portal.config.hyprland.default = [
    "hyprland"
    "gtk"
  ];
  programs.steam.enable = true;
  programs.localsend.enable = true;
  hardware.enableRedistributableFirmware = true;
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [ intel-media-driver ];
  };
  programs.ssh.startAgent = true;
  # Noctalia's lock screen authenticates against the "noctalia" PAM service;
  # without it PAM falls back to "other", which denies everything.
  security.pam.services.noctalia = { };

  # Secret Service provider (gh, browsers, etc. store tokens here instead of
  # plaintext files). We log in on the TTY, so the "login" PAM service unlocks
  # the keyring with the login password.
  services.gnome.gnome-keyring.enable = true;
  # Keep programs.ssh.startAgent above; gcr-ssh-agent conflicts with it.
  services.gnome.gcr-ssh-agent.enable = false;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.colby = {
    isNormalUser = true;
    description = "Colby";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    packages = with pkgs; [ ];
  };

  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # Apply whatever is on main (CI keeps flake.lock fresh); takes effect on next reboot
  system.autoUpgrade = {
    enable = true;
    flake = "github:colbs255/dotfiles";
    upgrade = false; # flake.lock pins versions; no channels to update
    operation = "boot";
    dates = "daily";
  };

  environment.systemPackages = with pkgs; [
    vim
  ];
  system.stateVersion = "23.11"; # Did you read the comment?
}
