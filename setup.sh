#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MIN_DTCTL_VERSION="0.49.0"

# Returns 0 if $1 >= $2 for dotted numeric versions (e.g. 0.30.10 vs 0.30.9).
# Anything that isn't a strict X.Y.Z version (including "unknown" or empty)
# fails closed rather than silently passing.
version_ge() {
  [[ "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
  [[ "$1" == "$2" ]] && return 0
  [[ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | tail -1)" == "$1" ]]
}

get_dtctl_version() {
local version_output
local version

version_output=$(dtctl version 2>/dev/null) || return 1
version=$(printf '%s\n' "$version_output" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1 || true)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || return 1
printf '%s\n' "$version"
}

normalize_tenant() {
local tenant="$1"
tenant="${tenant#https://}"
tenant="${tenant#http://}"
tenant="${tenant%/}"
tenant=$(printf '%s' "$tenant" | tr '[:upper:]' '[:lower:]')

if [[ "$tenant" =~ ^[a-z0-9-]+\.apps\.dynatrace\.com$ ]] || \
[[ "$tenant" =~ ^[a-z0-9-]+\.sprint\.apps\.dynatracelabs\.com$ ]]; then
printf '%s\n' "$tenant"
return 0
fi

return 1
}

extract_tenant_from_config() {
local config_file="$1"
local gateway_url
local tenant

[[ -f "$config_file" ]] || return 1
gateway_url=$(grep -Eo '"url"[[:space:]]*:[[:space:]]*"https://[a-zA-Z0-9-]+\.(apps\.dynatrace\.com|sprint\.apps\.dynatracelabs\.com)/platform-reserved/mcp-gateway/v0\.1/servers/dynatrace-mcp/mcp"' "$config_file" | head -1) || return 1
[[ -n "$gateway_url" ]] || return 1

tenant=$(printf '%s' "$gateway_url" | sed -E 's|.*https://([^/]+)/.*|\1|')
normalize_tenant "$tenant"
}

sha256_of() {
if command -v sha256sum &>/dev/null; then
sha256sum "$1" | awk '{print $1}'
else
shasum -a 256 "$1" | awk '{print $1}'
fi
}

# Installs exactly MIN_DTCTL_VERSION from the release, verified against the
# release's checksums.txt. The upstream install.sh is not used because it always
# installs the latest release and does not verify what it downloads.
install_dtctl_pinned() {
local version="$MIN_DTCTL_VERSION" os arch asset base tmp expected actual install_dir

case "$(uname -s)" in
Darwin) os="darwin" ;;
Linux) os="linux" ;;
*) echo " Unsupported OS for automatic install: $(uname -s). Use WSL or install manually."; return 1 ;;
esac
case "$(uname -m)" in
x86_64|amd64) arch="amd64" ;;
arm64|aarch64) arch="arm64" ;;
*) echo " Unsupported architecture: $(uname -m)"; return 1 ;;
esac

asset="dtctl_${version}_${os}_${arch}.tar.gz"
base="https://github.com/Dynatrace/dtctl/releases/download/v${version}"
tmp=$(mktemp -d)

if ! curl -fsSL "$base/$asset" -o "$tmp/$asset" || ! curl -fsSL "$base/checksums.txt" -o "$tmp/checksums.txt"; then
echo " Download failed from $base"
rm -rf "$tmp"
return 1
fi

expected=$(awk -v f="$asset" '$2 == f {print $1}' "$tmp/checksums.txt")
actual=$(sha256_of "$tmp/$asset")
if [[ -z "$expected" || "$expected" != "$actual" ]]; then
echo " Checksum verification failed for $asset (expected ${expected:-none}, got $actual)"
rm -rf "$tmp"
return 1
fi
echo " Checksum verified for $asset"

tar -xzf "$tmp/$asset" -C "$tmp" dtctl || { rm -rf "$tmp"; return 1; }
if [[ -n "${DTCTL_INSTALL_DIR:-}" ]]; then
install_dir="$DTCTL_INSTALL_DIR"
elif [[ "$os" == "darwin" ]]; then
install_dir="/usr/local/bin"
else
install_dir="$HOME/.local/bin"
fi
mkdir -p "$install_dir" 2>/dev/null || sudo mkdir -p "$install_dir"
if [[ -w "$install_dir" ]]; then
mv "$tmp/dtctl" "$install_dir/dtctl"
else
echo " Installing to $install_dir (requires sudo)..."
sudo mv "$tmp/dtctl" "$install_dir/dtctl"
fi
chmod +x "$install_dir/dtctl" 2>/dev/null || sudo chmod +x "$install_dir/dtctl"
rm -rf "$tmp"
DTCTL_INSTALLED_DIR="$install_dir"
}

# The Claude Code config (.mcp.json) is checked in and reads DT_ENVIRONMENT and
# DT_PLATFORM_TOKEN from the environment, so only the VS Code config is generated.
VSCODE_TEMPLATE="$SCRIPT_DIR/.vscode/mcp.json.template"

echo ""
echo "Dynatrace AI Workspace — Setup"
echo "================================"
echo ""

# --- Prerequisites -----------------------------------------------------------
echo "Checking prerequisites..."
echo ""
PREREQ_FAILED=false
DTCTL_STATUS="pending"

# jq
if command -v jq &>/dev/null; then
JQ_VERSION=$(jq --version 2>/dev/null | sed 's/^jq-//' || echo "installed")
echo " [ok] jq ${JQ_VERSION}"
else
echo " [warn] jq not found — needed for template regeneration if you hand-edit templates"
fi

# Claude Code CLI
CLAUDE_CLI_STATUS="unavailable"
if command -v claude &>/dev/null; then
CLAUDE_VERSION=$(claude --version 2>/dev/null | head -1 || echo "installed")
echo " [ok] claude ${CLAUDE_VERSION}"
CLAUDE_CLI_STATUS="ok"
else
echo " [info] claude CLI not found — optional for terminal-only workflows"
echo " Install: npm install -g @anthropic-ai/claude-code"
fi

# dtctl — REQUIRED with minimum version v${MIN_DTCTL_VERSION}
if command -v dtctl &>/dev/null; then
if DTCTL_VERSION=$(get_dtctl_version) && version_ge "$DTCTL_VERSION" "$MIN_DTCTL_VERSION"; then
echo " [ok] dtctl v${DTCTL_VERSION} (requires >= v${MIN_DTCTL_VERSION})"
DTCTL_STATUS="ok"
else
echo " [fail] dtctl v${DTCTL_VERSION:-unknown} — v${MIN_DTCTL_VERSION} or higher required"
echo ""
echo " v${MIN_DTCTL_VERSION} is required for this workspace:"
echo "  • dtctl inventory — discover queryable data and capabilities before exploratory DQL"
echo "  • dtctl plugin — discover kubectl-style dtctl-* extensions safely"
echo "  • reliable agent envelopes, query polling, authentication, and first-apply ID handling"
echo "  • breakpoint and snapshot workflows for Live Debugger investigations"
echo ""
echo " Upgrade dtctl (for example 'brew upgrade dtctl'), or download v${MIN_DTCTL_VERSION} from"
echo "  https://github.com/Dynatrace/dtctl/releases/tag/v${MIN_DTCTL_VERSION}"
echo ""
PREREQ_FAILED=true
fi
else
echo " [fail] dtctl not found — REQUIRED for workspace workflows"
echo " Must be v${MIN_DTCTL_VERSION} or higher"
echo ""
read -rp "Install dtctl now? (y/N) " INSTALL_DTCTL
if [[ "$INSTALL_DTCTL" =~ ^[Yy]$ ]]; then
echo ""
echo "Installing dtctl v${MIN_DTCTL_VERSION}..."
if install_dtctl_pinned; then
export PATH="${DTCTL_INSTALLED_DIR}:$HOME/.local/bin:$HOME/bin:$PATH"
if command -v dtctl &>/dev/null; then
if DTCTL_VERSION=$(get_dtctl_version) && version_ge "$DTCTL_VERSION" "$MIN_DTCTL_VERSION"; then
echo " [ok] dtctl v${DTCTL_VERSION} installed"
DTCTL_STATUS="just_installed"
else
echo " [fail] Installed dtctl v${DTCTL_VERSION:-unknown}, but v${MIN_DTCTL_VERSION}+ required"
echo " Another dtctl earlier on your PATH may be shadowing the one just installed."
echo " Check 'which -a dtctl', or install manually:"
echo " https://github.com/Dynatrace/dtctl/releases/tag/v${MIN_DTCTL_VERSION}"
PREREQ_FAILED=true
fi
else
echo " [fail] Installer completed, but dtctl is not available in PATH"
echo " Open a new terminal, verify dtctl v${MIN_DTCTL_VERSION}+, and re-run setup.sh."
PREREQ_FAILED=true
fi
else
echo " [fail] dtctl installation failed"
echo " Install manually: https://github.com/Dynatrace/dtctl/releases/tag/v${MIN_DTCTL_VERSION}"
PREREQ_FAILED=true
fi
else
echo " [fail] dtctl v${MIN_DTCTL_VERSION}+ is REQUIRED — cannot continue without it"
echo " https://github.com/Dynatrace/dtctl/releases/tag/v${MIN_DTCTL_VERSION}"
PREREQ_FAILED=true
fi
fi
echo ""
if [[ "$PREREQ_FAILED" == "true" ]]; then
echo "Fix the above errors and re-run setup.sh."
exit 1
fi

# --- Detect tenant from generated MCP configuration --------------------------
EXISTING_TENANT=""
VSCODE_CONFIG="$SCRIPT_DIR/.vscode/mcp.json"
ENV_TENANT=$(normalize_tenant "${DT_ENVIRONMENT:-}" 2>/dev/null || true)
VSCODE_TENANT=$(extract_tenant_from_config "$VSCODE_CONFIG" || true)

if [[ -n "$ENV_TENANT" ]]; then
EXISTING_TENANT="$ENV_TENANT"
elif [[ -n "$VSCODE_TENANT" ]]; then
EXISTING_TENANT="$VSCODE_TENANT"
fi

# --- Tenant URL step (always run to get TENANT_URL for config generation) -----
echo "Enter your Dynatrace environment URL."
echo "Examples:"
echo " abc12345.apps.dynatrace.com"
echo " abc12345.sprint.apps.dynatracelabs.com"
echo ""
if [[ -n "$EXISTING_TENANT" ]]; then
echo "Detected existing tenant: $EXISTING_TENANT"
echo "Press Enter to keep it (e.g. for Platform Token rotation), or type a different tenant to reconfigure."
echo ""
fi
while true; do
read -rp "Tenant URL: " TENANT_INPUT
if [[ -z "$TENANT_INPUT" && -n "$EXISTING_TENANT" ]]; then
TENANT_URL="$EXISTING_TENANT"
break
fi
if TENANT_URL=$(normalize_tenant "$TENANT_INPUT"); then
break
fi
echo "Invalid URL. Must match *.apps.dynatrace.com or *.sprint.apps.dynatracelabs.com"
echo ""
done
echo ""
echo "Tenant URL: $TENANT_URL"

# --- MCP Configuration (always runnable for token rotation) -------------------
echo "Dynatrace Remote MCP Server Configuration"
echo "========================================="
echo ""
echo "Choose a read-only MCP permission profile for your Platform Token:"
echo "  1. Full read-only MCP (recommended)"
echo "     Enables all currently documented MCP analysis and lookup tools."
echo "  2. Core incident analysis"
echo "     Supports the six bundled prompts with a smaller data-access surface."
echo ""
while true; do
read -rp "Permission profile [1]: " MCP_PROFILE_CHOICE
MCP_PROFILE_CHOICE="${MCP_PROFILE_CHOICE:-1}"
case "$MCP_PROFILE_CHOICE" in
1)
MCP_PROFILE_NAME="Full read-only MCP"
MCP_PROFILE_SECTION="Full Read-Only MCP"
break
;;
2)
MCP_PROFILE_NAME="Core incident analysis"
MCP_PROFILE_SECTION="Core Incident Analysis"
break
;;
*)
echo "Enter 1 for Full read-only MCP or 2 for Core incident analysis."
;;
esac
done
echo ""
echo "$MCP_PROFILE_NAME: the Platform Token scopes to grant are listed under"
echo "'$MCP_PROFILE_SECTION' in docs/PERMISSIONS.md (the single source for the scope"
echo "lists, with the date it was last verified against the Dynatrace docs)."
echo ""
echo "  This selection is guidance for creating the token. setup.sh cannot"
echo "  inspect or change the scopes of the token you paste. Effective access"
echo "  also depends on the assigned identity's IAM and Grail policies."
echo ""
echo "To create a token:"
echo "  1. Go to your Dynatrace environment"
echo "  2. Account Management → Identity & access management → Platform tokens"
echo "  3. Click your user profile link (shown in the page description)"
echo "  4. Click 'Generate new token'"
echo "  5. Add the scopes listed under '$MCP_PROFILE_SECTION' in docs/PERMISSIONS.md"
echo "  6. Copy the token — it looks like: dt0s16.ABC12345XYZ.••••••••"
echo ""
echo "Docs: https://docs.dynatrace.com/docs/dynatrace-intelligence/dynatrace-mcp"
echo "Workspace guide: docs/PERMISSIONS.md"
echo ""
echo "Note: a few skills (e.g. dt-obs-ext-monitors) call write/ingest APIs directly"
echo "and need their own separately-scoped token — this profile does not cover them."
echo "See 'Some Skills Need a Separate Write-Scoped Token' in docs/PERMISSIONS.md."
echo ""
# --- Claude Code: where should it get the tenant and token? ------------------
CLAUDE_LOCAL_SETTINGS="$SCRIPT_DIR/.claude/settings.local.json"
CLAUDE_CRED_MODE=""
echo "How should Claude Code get the tenant and token for the MCP server?"
echo "  1. Local settings file (recommended)"
echo "     Written to .claude/settings.local.json (gitignored, mode 600). Works on"
echo "     first launch. The token is stored on disk in that file."
echo "  2. Environment variables"
echo "     Nothing is written. You export DT_ENVIRONMENT and DT_PLATFORM_TOKEN in the"
echo "     shell you launch claude from, every time."
echo ""
while true; do
read -rp "Claude Code credentials [1]: " CLAUDE_MODE_CHOICE
CLAUDE_MODE_CHOICE="${CLAUDE_MODE_CHOICE:-1}"
case "$CLAUDE_MODE_CHOICE" in
1)
if ! command -v jq &>/dev/null; then
echo "  jq is required to merge into .claude/settings.local.json. Install jq or choose 2."
continue
fi
CLAUDE_CRED_MODE="settings"
break
;;
2)
CLAUDE_CRED_MODE="env"
break
;;
*)
echo "Enter 1 for the local settings file or 2 for environment variables."
;;
esac
done
echo ""

# --- VS Code / GitHub Copilot: token is written to a local file --------------
VSCODE_CONFIGURED=false
read -rp "Also configure VS Code / GitHub Copilot? This writes your token to .vscode/mcp.json (mode 600) [y/N]: " CONFIGURE_VSCODE
echo ""

PLATFORM_TOKEN=""
if [[ "$CLAUDE_CRED_MODE" == "settings" || "$CONFIGURE_VSCODE" =~ ^[Yy]$ ]]; then
read -rsp "Paste your Platform Token: " PLATFORM_TOKEN
echo ""
if [[ -z "$PLATFORM_TOKEN" ]]; then
echo "Token cannot be empty. Aborted."
exit 1
fi
echo ""
fi

if [[ "$CLAUDE_CRED_MODE" == "settings" ]]; then
if [[ -f "$CLAUDE_LOCAL_SETTINGS" ]] && ! jq -e . "$CLAUDE_LOCAL_SETTINGS" >/dev/null 2>&1; then
echo " [fail] $CLAUDE_LOCAL_SETTINGS is not valid JSON. Fix or remove it, then re-run setup.sh."
exit 1
fi
if git -C "$SCRIPT_DIR" rev-parse --git-dir >/dev/null 2>&1 \
&& ! git -C "$SCRIPT_DIR" check-ignore -q .claude/settings.local.json; then
echo " [fail] .claude/settings.local.json is not gitignored; refusing to write a token there."
exit 1
fi
mkdir -p "$(dirname "$CLAUDE_LOCAL_SETTINGS")"
CLAUDE_TMP=$(umask 077; mktemp "${CLAUDE_LOCAL_SETTINGS}.XXXXXX")
if { if [[ -f "$CLAUDE_LOCAL_SETTINGS" ]]; then cat "$CLAUDE_LOCAL_SETTINGS"; else echo '{}'; fi; } \
| TENANT_VALUE="$TENANT_URL" TOKEN_VALUE="$PLATFORM_TOKEN" \
jq '.env = ((.env // {}) + {DT_ENVIRONMENT: ("https://" + $ENV.TENANT_VALUE), DT_PLATFORM_TOKEN: $ENV.TOKEN_VALUE})' \
> "$CLAUDE_TMP"; then
mv "$CLAUDE_TMP" "$CLAUDE_LOCAL_SETTINGS"
chmod 600 "$CLAUDE_LOCAL_SETTINGS"
echo " ✓ .claude/settings.local.json (mode 600; existing settings kept)"
else
rm -f "$CLAUDE_TMP"
echo " [fail] Could not update $CLAUDE_LOCAL_SETTINGS"
exit 1
fi
else
echo "Claude Code will read the tenant and token from environment variables."
echo "Add these to your shell profile and launch claude from that shell:"
echo ""
echo "  export DT_ENVIRONMENT=\"https://${TENANT_URL}\""
echo "  export DT_PLATFORM_TOKEN=\"<your Platform Token>\""
echo ""
if [[ "${DT_ENVIRONMENT:-}" == "https://${TENANT_URL}" && -n "${DT_PLATFORM_TOKEN:-}" ]]; then
echo " [ok] DT_ENVIRONMENT and DT_PLATFORM_TOKEN are set in this shell"
else
echo " [info] DT_ENVIRONMENT and/or DT_PLATFORM_TOKEN are not set in this shell yet"
echo "        (an unset token is sent as literal text and fails with 401; an unset tenant makes the URL invalid)"
fi
fi
echo ""

if [[ "$CONFIGURE_VSCODE" =~ ^[Yy]$ ]]; then
if [[ ! -f "$VSCODE_TEMPLATE" ]]; then
echo " [fail] Template not found: $VSCODE_TEMPLATE"
exit 1
fi
cp "$VSCODE_TEMPLATE" "$VSCODE_CONFIG"
TENANT_VALUE="$TENANT_URL" TOKEN_VALUE="$PLATFORM_TOKEN" \
perl -pi -e 's|YOUR_TENANT_DOMAIN|$ENV{TENANT_VALUE}|g; s|YOUR_PLATFORM_TOKEN|$ENV{TOKEN_VALUE}|g' "$VSCODE_CONFIG"
chmod 600 "$VSCODE_CONFIG"
echo " ✓ .vscode/mcp.json (mode 600)"
VSCODE_CONFIGURED=true
fi
echo ""

# --- Next steps ---------------------------------------------------------------
echo "Done. Next steps:"
echo ""
STEP=1
DTCTL_AUTHED=false
if [[ "$DTCTL_STATUS" != "just_installed" ]] && command -v dtctl &>/dev/null && dtctl auth whoami &>/dev/null; then
DTCTL_AUTHED=true
fi
if [[ "$DTCTL_AUTHED" == "true" ]]; then
echo "${STEP}. dtctl is authenticated (dtctl auth whoami succeeded). Confirm with: dtctl doctor"
else
echo "${STEP}. Authenticate dtctl (separate from the MCP Platform Token; it uses browser OAuth):"
if [[ "$DTCTL_STATUS" == "just_installed" ]]; then
echo " (Open a new terminal first — dtctl was just added to your PATH)"
fi
echo " dtctl auth login --context production --environment \"https://${TENANT_URL}\""
echo " Without this, dtctl commands fail with 'token not found'. Then verify: dtctl doctor"
echo " The context defaults to safety level readwrite-all. For analysis only, add --safety-level readonly."
fi
echo ""
STEP=$((STEP + 1))
if [[ "$VSCODE_CONFIGURED" == "true" ]]; then
echo "${STEP}. Launch VS Code and verify the connection:"
echo " code"
echo " Then open Copilot Chat or Claude Code chat and enter:"
echo " /health-check"
echo ""
STEP=$((STEP + 1))
fi
if [[ "$CLAUDE_CLI_STATUS" == "ok" ]]; then
if [[ "$CLAUDE_CRED_MODE" == "settings" ]]; then
echo "${STEP}. Start Claude Code from this directory:"
echo " claude"
echo " Accept the folder trust prompt (project-local settings are ignored until you do),"
echo " then approve the dynatrace-mcp server when asked."
else
echo "${STEP}. Start Claude Code from a shell where DT_ENVIRONMENT and DT_PLATFORM_TOKEN are exported:"
echo " claude"
echo " Approve the dynatrace-mcp server when asked."
fi
echo " Check the connection with: claude mcp list"
echo " If it reports INVALID_CONFIG: 'url' is not a valid URL, DT_ENVIRONMENT is not set"
echo " where claude was launched."
echo " The MCP server and all skills will load automatically."
echo ""
STEP=$((STEP + 1))
fi
echo "For more details, see README.md"
echo ""
