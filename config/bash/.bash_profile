# Auto start Hyprland on tty1, Umbriel on tty2
if [ -z "${WAYLAND_DISPLAY}" ] && [ "${XDG_VTNR}" -eq 1 ]; then
  exec start-hyprland &> /dev/null
elif [ -z "${WAYLAND_DISPLAY}" ] && [ "${XDG_VTNR}" -eq 2 ]; then
  exec start-umbriel &> /dev/null
fi
