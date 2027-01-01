#!/usr/bin/env bash
# Prints a one-hour token for the GitHub App that sandboxed agents use. nono
# runs this outside the sandbox (credential_capture in profiles/agent.json) and
# adds the token to GitHub requests itself, so agents see neither the token nor
# the app's private key. Setup steps are in the README.
#
# Usage: github-app-token [--basic]
#   --basic  print "x-access-token:<token>", for git over HTTPS
set -euo pipefail

owner=colbs255
api=https://api.github.com

secret() {
    secret-tool lookup service nono-github-app key "$1" || {
        echo "github-app-token: no $1 in the keyring (see the dotfiles README)" >&2
        exit 1
    }
}

b64url() {
    openssl base64 -A | tr '+/' '-_' | tr -d '='
}

# The header goes through a file descriptor to keep the JWT out of curl's
# command line, which other processes can read.
github() {
    curl --fail-with-body --silent --show-error --max-time 10 \
        --header @<(printf 'Authorization: Bearer %s\n' "$jwt") \
        --header 'Accept: application/vnd.github+json' "$@"
}

client_id=$(secret client-id)
private_key=$(secret private-key)

# Backdated a minute in case this machine's clock runs fast.
now=$(date +%s)
header=$(printf '{"alg":"RS256","typ":"JWT"}' | b64url)
claims=$(jq -cn --arg iss "$client_id" --argjson now "$now" \
    '{iat: ($now - 60), exp: ($now + 300), iss: $iss}' | b64url)
signature=$(printf '%s.%s' "$header" "$claims" |
    openssl dgst -sha256 -sign <(printf '%s\n' "$private_key") -binary | b64url)
jwt=$header.$claims.$signature

installation=$(github "$api/users/$owner/installation" | jq -er .id)

# Asking for specific permissions caps the token at these even if the app is
# later given more.
token=$(github "$api/app/installations/$installation/access_tokens" \
    --data '{"permissions":{"contents":"write","pull_requests":"write","checks":"read"}}' |
    jq -er .token)

if [ "${1-}" = --basic ]; then
    token=x-access-token:$token
fi
printf '%s\n' "$token"
