# Builds sandboxed agent packages: `sandboxed { pkg, bin, profile, ... }`.
# Agents run inside a nono sandbox (profiles in ./profiles). The sandboxed
# package keeps the real package's other files (completions, helper binaries)
# but replaces bin/<bin> with a wrapper, and keeps the raw binary as
# bin/<bin>-unsandboxed as a deliberate escape hatch.
{ pkgs, lib }:
let
  runSandboxed = pkgs.writeShellApplication {
    name = "run-sandboxed";
    runtimeInputs = [
      pkgs.nono
      # run-sandboxed.sh calls `git rev-parse --git-common-dir` to find a
      # worktree's shared .git dir outside the cwd and grant it to the sandbox.
      pkgs.git
    ];
    text = builtins.readFile ./run-sandboxed.sh;
  };
  # gh can't read ~/.config/gh inside the sandbox (hosts.yml holds your own
  # token), so point it at a read-only copy of just config.yml. Auth comes
  # from the GH_TOKEN placeholder nono sets.
  ghConfigDir = pkgs.linkFarm "gh-sandbox-config" [
    {
      name = "config.yml";
      path = ../gh/config.yml;
    }
  ];
  sandboxed =
    {
      pkg,
      bin,
      profile,
      extraArgs ? [ ],
    }:
    pkgs.symlinkJoin {
      name = "${bin}-sandboxed";
      paths = [ pkg ];
      postBuild = ''
        rm "$out/bin/${bin}"
        ln -s ${pkg}/bin/${bin} "$out/bin/${bin}-unsandboxed"
        cat > "$out/bin/${bin}" <<EOF
        #!${pkgs.runtimeShell}
        # Tells herdr which agent's detection to use: the pane's foreground
        # process is the sandbox wrapper, not the agent. Harmless elsewhere.
        export HERDR_AGENT=${bin}
        export GH_CONFIG_DIR=${ghConfigDir} GH_NO_UPDATE_NOTIFIER=1
        exec ${runSandboxed}/bin/run-sandboxed ${profile} ${pkg}/bin/${bin} ${lib.escapeShellArgs extraArgs} "\$@"
        EOF
        chmod +x "$out/bin/${bin}"
      '';
    };
in
sandboxed
