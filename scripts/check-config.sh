#!/usr/bin/env bash
# Offline checks for the files that could leak or redirect a Platform Token.
# Run locally or in CI; complements scripts/sync-upstream.sh verify.

set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT_DIR"

fail() {
  echo "error: $*" >&2
  exit 1
}

command -v jq >/dev/null 2>&1 || fail "required command not found: jq"

# .mcp.json is checked in and references a real credential variable, so a changed
# URL or extra server would send DT_PLATFORM_TOKEN somewhere else.
EXPECTED_URL='${DT_ENVIRONMENT}/platform-reserved/mcp-gateway/v0.1/servers/dynatrace-mcp/mcp'
EXPECTED_AUTH='Bearer ${DT_PLATFORM_TOKEN}'

[[ -f .mcp.json ]] || fail ".mcp.json is missing"
[[ $(jq -r '.mcpServers | keys | join(",")' .mcp.json) == "dynatrace-mcp" ]] \
  || fail ".mcp.json must define exactly one server named dynatrace-mcp"
[[ $(jq -r '.mcpServers["dynatrace-mcp"] | keys | join(",")' .mcp.json) == "headers,type,url" ]] \
  || fail ".mcp.json server may only have type, url, and headers"
[[ $(jq -r '.mcpServers["dynatrace-mcp"].type' .mcp.json) == "http" ]] \
  || fail ".mcp.json server type must be http"
[[ $(jq -r '.mcpServers["dynatrace-mcp"].url' .mcp.json) == "$EXPECTED_URL" ]] \
  || fail ".mcp.json url must be exactly $EXPECTED_URL"
[[ $(jq -r '.mcpServers["dynatrace-mcp"].headers | keys | join(",")' .mcp.json) == "Authorization" ]] \
  || fail ".mcp.json headers may only contain Authorization"
[[ $(jq -r '.mcpServers["dynatrace-mcp"].headers.Authorization' .mcp.json) == "$EXPECTED_AUTH" ]] \
  || fail ".mcp.json Authorization must be exactly $EXPECTED_AUTH"

# The VS Code file is generated and holds a token, so only the template may be tracked.
if git ls-files --error-unmatch .vscode/mcp.json >/dev/null 2>&1; then
  fail ".vscode/mcp.json is tracked; it is generated and contains a token"
fi
git check-ignore -q .vscode/mcp.json || fail ".vscode/mcp.json must be listed in .gitignore"
# setup.sh writes the Claude Code token here by default.
if git ls-files --error-unmatch .claude/settings.local.json >/dev/null 2>&1; then
  fail ".claude/settings.local.json is tracked; setup.sh writes a token to it"
fi
git check-ignore -q .claude/settings.local.json || fail ".claude/settings.local.json must be listed in .gitignore"
if git check-ignore -q .mcp.json; then
  fail ".mcp.json is ignored by .gitignore but must be tracked"
fi

# Platform token shape: dt0<letter><2 digits>.<8+ chars>.<32+ chars>. Placeholders
# such as dt0s16.ABC12345XYZ.•••••••• do not match, and all-X/all-Y placeholders in
# vendored examples are skipped. Output is captured because xargs exits 123 when any
# grep batch has no match, which would hide real hits in an `if` on the pipeline.
token_hits=$(git ls-files -z | xargs -0 grep -IEn 'dt0[a-z][0-9]{2}\.[A-Z0-9]{8,}\.[A-Z0-9]{32,}' 2>/dev/null \
  | grep -vE 'dt0[a-z][0-9]{2}\.X+\.Y+' || true)
if [[ -n "$token_hits" ]]; then
  printf '%s\n' "$token_hits" >&2
  fail "a string shaped like a Dynatrace token is tracked (matches above)"
fi

# Copilot and Claude Code each read their own briefing file; they must not drift.
if ! diff <(sed 's|\.\./docs/|./docs/|g' .github/copilot-instructions.md) CLAUDE.md >/dev/null; then
  diff <(sed 's|\.\./docs/|./docs/|g' .github/copilot-instructions.md) CLAUDE.md || true
  fail ".github/copilot-instructions.md and CLAUDE.md differ beyond docs link paths"
fi

# setup.sh sends users to these PERMISSIONS.md sections for the token scope lists,
# so each section must keep its name and still contain scopes.
for section in "Full Read-Only MCP" "Core Incident Analysis"; do
  grep -qF "MCP_PROFILE_SECTION=\"$section\"" setup.sh \
    || fail "setup.sh no longer references the PERMISSIONS.md section '$section'"
  scope_lines=$(awk -v s="## $section" '$0 == s {f=1; next} /^## / {f=0} f' docs/PERMISSIONS.md \
    | grep -cE '^[a-z0-9]+(-[a-z0-9]+)*:[a-z0-9.-]+(:[a-z0-9.-]+)?$' || true)
  [[ "$scope_lines" -gt 0 ]] \
    || fail "docs/PERMISSIONS.md section '$section' is missing or lists no scopes"
done

# setup.sh installs the dtctl binary; the lock pins the dtctl skill. They must be the same release.
setup_dtctl=$(sed -n 's/^MIN_DTCTL_VERSION="\(.*\)"$/\1/p' setup.sh)
lock_dtctl=$(jq -r '.imports[] | select(.id == "dtctl-skill") | .ref' upstream-sources.lock.json)
[[ "v$setup_dtctl" == "$lock_dtctl" ]] \
  || fail "setup.sh installs dtctl $setup_dtctl but the lock pins the dtctl skill at $lock_dtctl"

echo "Config checks passed"
