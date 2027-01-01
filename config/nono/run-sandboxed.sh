#!/usr/bin/env bash
# Runs an agent binary inside a nono sandbox. Installed as the `claude` and
# `codex` commands (see home-common.nix), so every launcher (shells, herdr,
# umbriel's quake terminal) goes through the sandbox; the raw binaries stay
# reachable as `claude-unsandboxed` / `codex-unsandboxed`.
#
# Usage: run-sandboxed <nono-profile> <real-binary> [agent-args...]
#
# Agents are launched in allow-all mode (the wrapper passes their skip-
# permissions/bypass-sandbox flags), so nono is the only boundary.
#
# The profile (config/nono/profiles/) grants the current directory
# read-write. The one dynamic grant added here is the repo's shared git dir
# when it lives outside the cwd (git worktrees, or launching from a repo
# subdirectory), since git can't commit without it.
#
# nono runs as a child of this script rather than via exec. nono makes itself
# non-dumpable, so its /proc/<pid>/environ is unreadable and herdr can't see
# the HERDR_AGENT hint (set by sandboxed.nix) on it; this script stays the
# pane's readable foreground process instead. Termination signals sent to
# this script are forwarded to nono so it doesn't outlive the wrapper.
set -euo pipefail

profile=$1
real=$2
shift 2

args=(--silent --profile "$profile" --allow-cwd)

if common=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null); then
    case "$common" in
    "$PWD" | "$PWD"/*) ;;
    *) args+=(--allow "$common") ;;
    esac
fi

# Lets agents push and open PRs as a GitHub App (see github-app-token.sh), once
# the app's details are in the keyring. Without them, GitHub access stays
# read-only and anonymous.
if secret-tool lookup service nono-github-app key client-id >/dev/null 2>&1; then
    args+=(--credential github_api --credential github_git)
    # Programs from nixpkgs prefer this over the SSL_CERT_FILE that nono sets,
    # and would reject its proxy's certificate.
    unset NIX_SSL_CERT_FILE
    # SSH keys aren't available in the sandbox, so SSH remotes use HTTPS.
    count=${GIT_CONFIG_COUNT:-0}
    for prefix in git@github.com: ssh://git@github.com/; do
        export "GIT_CONFIG_KEY_$count=url.https://github.com/.insteadOf" "GIT_CONFIG_VALUE_$count=$prefix"
        count=$((count + 1))
    done
    export GIT_CONFIG_COUNT=$count
fi

# Without job control, bash gives background jobs /dev/null as stdin unless
# it's redirected explicitly; nono needs the terminal.
nono run "${args[@]}" -- "$real" "$@" <&0 &
child=$!
trap 'kill -TERM "$child" 2>/dev/null || true' TERM HUP INT

# A trapped signal interrupts `wait`, so keep waiting until nono has exited.
status=0
while :; do
    wait "$child" && status=0 || status=$?
    kill -0 "$child" 2>/dev/null || break
done
exit "$status"
