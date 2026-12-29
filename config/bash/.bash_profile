# Auto start Umbriel on tty1
if [ -z "${WAYLAND_DISPLAY}" ] && [ "${XDG_VTNR}" -eq 1 ]; then
  exec start-umbriel &> /dev/null
fi
