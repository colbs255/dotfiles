# Build and activate this machine's config: system + home on NixOS, home on macOS.
[linux]
build:
    sudo nixos-rebuild switch --flake .
[macos]
build:
    home-manager --extra-experimental-features nix-command --extra-experimental-features flakes switch --flake .
# Activate without adding a boot entry; reverts on reboot. For quick iteration.
[linux]
test:
    sudo nixos-rebuild test --flake .
# Build this machine's config without activating it (no sudo needed).
[linux]
check-build:
    nix build --no-link '.#nixosConfigurations.nixos.config.system.build.toplevel'
[macos]
check-build:
    home-manager --extra-experimental-features nix-command --extra-experimental-features flakes build --no-out-link --flake .
update:
    nix flake update
# Pull the latest main and apply it.
upgrade: pull build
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
# Except for plugin settings: plugins are downloaded at runtime, so the validator
# never has them loaded.
lint-noctalia:
    out="$(noctalia config validate config/noctalia 2>&1)"; rc=$?; echo "$out"; [ "$rc" -eq 0 ] && ! echo "$out" | grep 'WARN' | grep -qv 'no loaded plugin with this id'
[linux]
clean:
    nix-collect-garbage --delete-older-than 7d
[macos]
clean:
    nix-collect-garbage --delete-older-than 7d
    home-manager expire-generations 7d
