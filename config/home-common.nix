# Cross-platform home-manager config: shared across NixOS and macOS.
# Imported by ./home-linux.nix / ./home-darwin.nix, which add OS-specific
# config (desktop environment, GTK, xdg mime, etc.) on top.
{ pkgs, lib, ... }:
let
  # Agents run inside a nono sandbox (profiles in ./nono/profiles). The
  # sandboxed package keeps the real package's other files (completions,
  # helper binaries) but replaces bin/<bin> with a wrapper, and keeps the raw
  # binary as bin/<bin>-unsandboxed as a deliberate escape hatch.
  runSandboxed = pkgs.writeShellApplication {
    name = "run-sandboxed";
    runtimeInputs = [
      pkgs.nono
      # run-sandboxed.sh calls `git rev-parse --git-common-dir` to find a
      # worktree's shared .git dir outside the cwd and grant it to the sandbox.
      pkgs.git
    ];
    text = builtins.readFile ./nono/run-sandboxed.sh;
  };
  sandboxed =
    {
      pkg,
      bin,
      profile,
      extraArgs ? [ ],
      env ? { },
    }:
    pkgs.symlinkJoin {
      name = "${bin}-sandboxed";
      paths = [ pkg ];
      postBuild = ''
        rm "$out/bin/${bin}"
        ln -s ${pkg}/bin/${bin} "$out/bin/${bin}-unsandboxed"
        cat > "$out/bin/${bin}" <<EOF
        #!${pkgs.runtimeShell}
        ${lib.concatStrings (lib.mapAttrsToList (k: v: "export ${k}=${lib.escapeShellArg v}\n") env)}
        exec ${runSandboxed}/bin/run-sandboxed ${profile} ${pkg}/bin/${bin} ${lib.escapeShellArgs extraArgs} "\$@"
        EOF
        chmod +x "$out/bin/${bin}"
      '';
    };
in
{
  home.username = "colby";

  home.stateVersion = "23.11"; # Please read the comment before changing.

  xdg.configFile = {
    lazygit.source = ./lazygit;
    ideavim.source = ./ideavim;
    nvim.source = ./nvim;
    helix.source = ./helix;
    fish.source = ./fish;
    bat.source = ./bat;
    git.source = ./git;
    tmux.source = ./tmux;
    # Only the config file is managed here (not the whole hunk/ dir) so that
    # state.json and extensions/ stay writable for hunk's own runtime use.
    "hunk/config.toml".source = ./hunk/config.toml;
    # Only these files are managed here (not the whole herdr/ dir) so that
    # the rest of the directory stays writable for herdr's runtime socket/state.
    "herdr/config.toml".source = ./herdr/config.toml;
    "herdr/scripts/spawn-agent.sh" = {
      source = ./herdr/scripts/spawn-agent.sh;
      executable = true;
    };
    "herdr/scripts/spawn-agent-runner.sh" = {
      source = ./herdr/scripts/spawn-agent-runner.sh;
      executable = true;
    };
    # Only the config file is managed here (not the whole gh/ dir) so that
    # hosts.yml stays a regular writable file for `gh auth login` to use.
    "gh/config.yml".source = ./gh/config.yml;
    # Only the profiles are managed here (not the whole nono/ dir) so that
    # profile-drafts/ stays writable for nono's own runtime use.
    "nono/profiles/agent.json".source = ./nono/profiles/agent.json;
    "nono/profiles/claude.json".source = ./nono/profiles/claude.json;
    "nono/profiles/codex.json".source = ./nono/profiles/codex.json;
  };

  home.file.".bash_profile".source = ./bash/.bash_profile;
  # Only these paths are managed, not the whole ~/.claude dir.
  home.file.".claude/settings.json".source = ./claude/settings.json;
  home.file.".claude/commands".source = ./claude/commands;
  home.file.".claude/skills".source = ./claude/skills;

  nix = {
    package = pkgs.nix;
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
  };
  programs.home-manager.enable = true;

  home.packages = with pkgs; [
    # Editors / IDEs
    neovim
    helix

    # Shell / terminal / CLI
    fish
    tmux
    zoxide
    fzf
    yazi
    bat
    eza
    tree
    fd
    ripgrep
    sd
    bottom
    jq
    ouch
    wget

    # Git / VCS
    git
    gh
    lazygit
    delta

    # AI / agent tooling
    nono
    # nono is the only boundary: the agents' own permission prompts and
    # built-in sandboxes are switched off inside it.
    (sandboxed {
      pkg = claude-code;
      bin = "claude";
      profile = "claude";
      extraArgs = [ "--dangerously-skip-permissions" ];
      # ~/.claude is read-only in the sandbox, so skip transcript and prompt
      # history writes instead of warning that they fail.
      env.CLAUDE_CODE_SKIP_PROMPT_HISTORY = "1";
    })
    (sandboxed {
      pkg = codex;
      bin = "codex";
      profile = "codex";
      extraArgs = [ "--dangerously-bypass-approvals-and-sandbox" ];
    })
    herdr
    hunk

    # Dev toolchains
    gnumake
    just
    gcc
    tree-sitter
    shellcheck
    bash-language-server
    direnv

    # Misc
    bitwarden-cli
  ];
}
