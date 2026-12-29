{
  # Graphical login on tty1 (greetd). If it breaks, log in on another TTY
  # (Ctrl+Alt+F2) and run `start-umbriel`.
  services.displayManager.noctalia-greeter = {
    enable = true;
    # Written to /var/lib/noctalia-greeter/greeter.toml. The greeter user can't
    # read our home directory, so match config/{noctalia,umbriel} by hand here.
    settings = {
      session.default = "Umbriel";
      appearance = {
        scheme = "Tokyo-Night";
        scheme_selector_position = "hidden";
        hide_logo = true;
        wallpaper = {
          path = "${./wallpapers/desktop/desktop.png}";
          fill_mode = "crop";
          blur = 0.5;
          tint = 0.3;
        };
      };
      keyboard.options = "ctrl:nocaps";
      # The greeter defaults to "flat"; Umbriel uses libinput's default (adaptive).
      pointer = {
        accel_profile = "adaptive";
        accel_speed = 0.3;
      };
    };
  };
}
