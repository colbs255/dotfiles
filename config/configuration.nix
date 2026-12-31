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
  programs.steam.enable = true;
  programs.localsend.enable = true;
  hardware.enableRedistributableFirmware = true;
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [ intel-media-driver ];
  };
  # Noctalia's lock screen authenticates against the "noctalia" PAM service;
  # without it PAM falls back to "other", which denies everything.
  security.pam.services.noctalia = { };

  # Secret Service provider (gh, browsers, etc. store tokens here instead of
  # plaintext files). We log in on the TTY, so the "login" PAM service unlocks
  # the keyring with the login password. Also enables gcr-ssh-agent, which
  # saves SSH key passphrases in the keyring.
  services.gnome.gnome-keyring.enable = true;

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
  # Speeds up builds
  documentation.nixos.enable = false;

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

  # Apply main right now. Started from the Noctalia upgrade panel
  # (config/noctalia/plugins/upgrade), which reads the files in /run/desktop-upgrade.
  systemd.services.desktop-upgrade = {
    description = "Upgrade to the latest dotfiles commit";
    after = [ "nixos-upgrade.service" ];
    # The switch this runs must not stop or restart it.
    restartIfChanged = false;
    unitConfig.X-StopOnRemoval = false;
    environment.HOME = "/root";
    path = config.systemd.services.nixos-upgrade.path ++ [ config.system.build.nixos-rebuild ];
    serviceConfig = {
      Type = "oneshot";
      RuntimeDirectory = "desktop-upgrade";
      RuntimeDirectoryPreserve = true;
    };
    script = ''
      cd "$RUNTIME_DIRECTORY"
      rm -f rev result
      echo "$INVOCATION_ID" > invocation
      git ls-remote --exit-code https://github.com/colbs255/dotfiles refs/heads/main > ref
      cut -f1 ref > rev
      nixos-rebuild switch --flake "github:colbs255/dotfiles/$(cat rev)"
    '';
    postStop = ''
      echo "$SERVICE_RESULT" > "$RUNTIME_DIRECTORY/result"
    '';
  };

  environment.systemPackages = with pkgs; [
    vim
  ];
  system.stateVersion = "23.11"; # Did you read the comment?
}
