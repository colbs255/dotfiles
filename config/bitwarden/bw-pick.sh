#!/usr/bin/env bash
# Vault picker: unlock, pick a login, copy a field. Bound to Mod+B in Umbriel,
# in its own terminal window.
#
# Nothing outlives the window except the clipboard entry: each run asks for the
# master password, and there is no `bw serve` or agent for other processes
# (e.g. sandboxed coding agents) to query. The session key is only handed to the
# bw commands that need it, and secrets go through pipes, never arguments or
# here-strings (bash can write those to a temp file).
set -euo pipefail

clear_after=45 # seconds

# Keep the window open long enough to read an error.
trap '[ $? -eq 0 ] || read -rsp "Press Enter to close." || true' EXIT

copy() {
    # --sensitive keeps it out of Noctalia's clipboard history. wl-copy briefly
    # writes stdin to a temp file, so point it at the in-memory runtime dir.
    # Killing it clears the clipboard, unless something else was copied since.
    TMPDIR=$XDG_RUNTIME_DIR setsid -f timeout "$clear_after" \
        wl-copy --foreground --sensitive >/dev/null 2>&1
}

if bw login --check >/dev/null 2>&1; then
    session=$(bw unlock --raw) || {
        echo "Could not unlock the vault. Wrong master password?" >&2
        exit 1
    }
else
    echo "First use on this machine: log in to Bitwarden."
    session=$(bw login --raw)
fi

echo "Loading vault..."
BW_SESSION=$session bw sync >/dev/null || echo "Sync failed, using the local copy." >&2
# Only logins, and only their fields we can copy.
items=$(BW_SESSION=$session bw list items |
    jq -c '[.[] | select(.type == 1) | {id, name, username: .login.username, password: .login.password}]')

# fzf exits 130 on Esc and 1 on no match: both just close the window.
picked=$(printf '%s' "$items" |
    jq -r '.[] | [.id, .name, .username // ""] | map(gsub("[\t\n]"; " ")) | join("\t")' |
    sort -f -t $'\t' -k 2 |
    fzf --delimiter '\t' --with-nth 2.. --tabstop 4 --layout reverse --prompt 'Vault> ' \
        --header 'Enter password, Ctrl+U username, Ctrl+T code' \
        --expect ctrl-u,ctrl-t) || exit 0

key=$(head -n 1 <<<"$picked")
id=$(tail -n 1 <<<"$picked" | cut -f 1)

case "$key" in
ctrl-u) what=Username value=$(printf '%s' "$items" | jq -r --arg id "$id" '.[] | select(.id == $id) | .username // ""') ;;
ctrl-t) what="One-time code" value=$(BW_SESSION=$session bw get totp "$id") ;;
*) what=Password value=$(printf '%s' "$items" | jq -r --arg id "$id" '.[] | select(.id == $id) | .password // ""') ;;
esac

if [ -z "$value" ]; then
    echo "This login has no $what." >&2
    exit 1
fi
printf '%s' "$value" | copy
notify-send -a Bitwarden "$what copied" "Clears in $clear_after seconds." || true
