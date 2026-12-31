# AGENTS.md

Guidance for AI coding agents working in this repo.

## What this is

Personal dotfiles managed with Nix flakes + home-manager, targeting NixOS (primary)
and macOS. `flake.nix` exposes:

- `nixosConfigurations.nixos` — system config (`config/configuration.nix`), which
  includes the Linux user config (`config/home-linux.nix`) as a home-manager module
- `homeConfigurations."colby@macbook"` — standalone macOS user config
  (`config/home-darwin.nix`)

Both user configs import `config/home-common.nix`.

## Adding or changing a tool's config

1. Put the native config file(s) under `config/<tool>/` using that tool's own
   format — don't wrap it in Nix (no `services.<tool>` home-manager modules
   unless there's a specific reason; this repo consistently uses plain
   `xdg.configFile` symlinks + `home.packages` instead, even when a home-manager
   module exists).
2. Add the package to `home.packages` if it's new: in `config/home-common.nix`, or
   `config/home-linux.nix` / `config/home-darwin.nix` if it's OS-specific.
3. Add the `xdg.configFile` mapping in the same file.
4. If the tool needs autostarting under Umbriel, add it to the `autostart`
   list under `[general]` in `config/umbriel/config.toml`.

## Updating

`.github/workflows/update-flake-lock.yml` (runs weekly, Mondays 06:00 UTC;
manual trigger: `gh workflow run update-flake-lock.yml`) does this in CI and
opens (or refreshes) a `pr-bot/flake-update` PR with auto-merge enabled, so it
merges once "Validate configs" passes. To update locally instead:

1. Run `just update` and commit the changes.
2. Run `just check-build` to verify it builds
3. Make a pr

## Build / apply changes

- `just check-build` — build this machine's config without activating it (no sudo)
- `just build` — build and activate: system + user config on NixOS (sudo), user
  config on macOS
- `just test` — NixOS only: like `build`, but no boot entry and reverts on reboot (sudo)
- `just test home` — NixOS only: like `test`, but just the home config (no sudo)

Always run `just check-build` after editing anything under `config/` to verify it
builds before considering a config change done. Leave activating it to the user:
on NixOS, `build` and `test` touch the whole machine and need sudo.

## Formatting / lint

- `just format` — format nix, lua, and bash
- `just lint` — check/lint nix, lua, and bash; `just lint lua` (or `shell`,
  `desktop`, `umbriel`, `noctalia`) runs just one

## Git / PRs

- Feature branches + PRs via `gh pr create`, not direct commits to `main`.
- Commit messages: short imperative summary, no strict convention enforced
  beyond that.
