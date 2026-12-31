# Build and activate this machine's config: system + home on NixOS, home on macOS.
[linux]
build:
    sudo nixos-rebuild switch --flake .
[macos]
build:
    home-manager --extra-experimental-features nix-command --extra-experimental-features flakes switch --flake .
# Activate without adding a boot entry; reverts on reboot. `just test home` does only the home config (no sudo).
[linux]
test scope="system":
    @{{just_executable()}} _test-{{scope}}
[linux]
_test-system:
    sudo nixos-rebuild test --flake .
[linux]
_test-home:
    "$(nix build --no-link --print-out-paths '.#nixosConfigurations.nixos.config.home-manager.users.colby.home.activationPackage')"/activate --driver-version 1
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
# Lint everything, or one of: lua, shell, desktop, umbriel, noctalia (e.g. `just lint lua`).
lint scope="all":
    @{{just_executable()}} _lint-{{scope}}
_lint-all: _lint-lua _lint-shell _lint-desktop
_lint-lua:
    stylua config --check
_lint-shell:
    shellcheck $(fd -e sh)
# Umbriel and Noctalia are Linux-only, so there's nothing to check on macOS.
[linux]
_lint-desktop: _lint-umbriel _lint-noctalia
[macos]
_lint-desktop:
# umbriel only validates $XDG_CONFIG_HOME/umbriel, so point it at the repo.
# Warnings (unknown keys, bad values) already make it fail.
_lint-umbriel:
    XDG_CONFIG_HOME="{{justfile_directory()}}/config" umbriel config validate
_lint-noctalia: _lint-noctalia-plugins _lint-noctalia-config
_lint-noctalia-plugins:
    noctalia plugins lint config/noctalia/plugins/*
# noctalia looks for plugins in $XDG_DATA_HOME/noctalia/plugins, so point it at
# the repo. It exits 0 on warnings (unknown keys, bad values), so fail on those too.
_lint-noctalia-config:
    out="$(XDG_DATA_HOME="{{justfile_directory()}}/config" noctalia config validate config/noctalia 2>&1)"; rc=$?; echo "$out"; [ "$rc" -eq 0 ] && ! echo "$out" | grep -q 'warning(s)'
[linux]
clean:
    nix-collect-garbage --delete-older-than 7d
[macos]
clean:
    nix-collect-garbage --delete-older-than 7d
    home-manager expire-generations 7d
