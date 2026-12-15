build-home:
    home-manager --extra-experimental-features nix-command --extra-experimental-features flakes switch --flake .
build-system:
    sudo nixos-rebuild switch --flake .
update:
    nix flake update
# Pull the latest main and apply it. macOS has no NixOS system config.
[linux]
upgrade: pull build-system build-home
[macos]
upgrade: pull build-home
pull:
    git switch main
    git pull --ff-only
format:
    nix fmt
    stylua config
    shellcheck $(fd -e sh) --format diff | git apply --allow-empty
lint: lint-lua lint-shell lint-desktop
lint-lua:
    stylua config --check
lint-shell:
    shellcheck $(fd -e sh)
# Umbriel and Noctalia are Linux-only, so there's nothing to check on macOS.
[linux]
lint-desktop: lint-umbriel lint-noctalia
[macos]
lint-desktop:
# umbriel only validates $XDG_CONFIG_HOME/umbriel, so point it at the repo.
# Warnings (unknown keys, bad values) already make it fail.
lint-umbriel:
    XDG_CONFIG_HOME="{{justfile_directory()}}/config" umbriel config validate
# noctalia exits 0 on warnings (unknown keys, bad values), so fail on those too.
lint-noctalia:
    out="$(noctalia config validate config/noctalia 2>&1)"; rc=$?; echo "$out"; [ "$rc" -eq 0 ] && ! echo "$out" | grep -q 'warning(s)'
clean:
    nix-collect-garbage --delete-older-than 7d
    home-manager expire-generations 7d
