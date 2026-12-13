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

exec nono run "${args[@]}" -- "$real" "$@"
