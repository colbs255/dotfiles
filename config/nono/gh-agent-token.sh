#!/usr/bin/env bash
# Mints a GitHub App installation token for sandboxed agents. nono's
# credential proxy runs this outside the sandbox (see `credential_capture` in
# profiles/agent.json) and injects the token into requests to github.com and
# api.github.com; the agent itself only ever sees a placeholder.
#
# Reads from ~/.config/gh-agent/ (denied inside the sandbox):
#   app-id           the GitHub App's numeric ID
#   private-key.pem  a private key generated on the App's settings page
# The App must be installed on exactly one account (yours).
#
# Usage: gh-agent-token           # prints the token (API: "token <t>")
#        gh-agent-token --basic   # prints x-access-token:<t> (git Basic auth)
set -euo pipefail

dir=${GH_AGENT_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/gh-agent}
app_id=$(<"$dir/app-id")
key=$dir/private-key.pem

b64url() { openssl base64 -A | tr '+/' '-_' | tr -d '='; }

# App JWT, backdated a minute for clock drift; GitHub caps lifetime at 10 min.
now=$(date +%s)
header=$(printf '{"alg":"RS256","typ":"JWT"}' | b64url)
payload=$(printf '{"iat":%d,"exp":%d,"iss":"%s"}' $((now - 60)) $((now + 540)) "$app_id" | b64url)
signature=$(printf '%s.%s' "$header" "$payload" | openssl dgst -sha256 -sign "$key" -binary | b64url)
jwt=$header.$payload.$signature

api() {
    curl -fsS -H "Authorization: Bearer $jwt" -H "Accept: application/vnd.github+json" "$@"
}

installation_id=$(api https://api.github.com/app/installations | jq -er '.[0].id')
token=$(api -X POST "https://api.github.com/app/installations/$installation_id/access_tokens" | jq -er .token)

if [[ ${1:-} == --basic ]]; then
    printf 'x-access-token:%s\n' "$token"
else
    printf '%s\n' "$token"
fi
