# dotfiles

## Installation

### NixOS

``` bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/colbs255/dotfiles/main/install/nixos/install.sh)"
```

### MacOS

1. Install nix package manager

``` bash
sh <(curl -L https://nixos.org/nix/install)
```

2. Run install script

``` bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/colbs255/dotfiles/main/install/macos/install.sh)"
```

## GitHub access for sandboxed agents (NixOS)

`claude` and `codex` run in a [nono](https://github.com/nolabs-ai/nono) sandbox. With the steps
below they can push branches and open PRs as a GitHub App, but can't change repo settings or
workflow files. They never see the app's key or its tokens. Without these steps, their GitHub
access is anonymous.

1. [Create a GitHub App](https://github.com/settings/apps/new) with the webhook turned off and
   these repository permissions: Contents (read and write), Pull requests (read and write),
   Checks (read-only).
2. Install it on only the repos agents should work in.
3. Generate a private key on the app's settings page, then save it and the app's client ID to the
   keyring:

``` bash
nix shell nixpkgs#libsecret
secret-tool store --label='nono GitHub App client ID' service nono-github-app key client-id
secret-tool store --label='nono GitHub App private key' service nono-github-app key private-key < key.pem
```

4. Delete the downloaded key file and restart any running agents.

While this is on, all sandboxed traffic goes through nono's proxy, so agents can't connect to local
servers or use anything that ignores the `HTTPS_PROXY` setting. To let them reach a local port, add
it to `network.open_port` in `config/nono/profiles/agent.json`.

To turn access off, run `secret-tool clear service nono-github-app` in the same kind of shell and
restart any running agents. To revoke it, delete the private key on the app's settings page.
