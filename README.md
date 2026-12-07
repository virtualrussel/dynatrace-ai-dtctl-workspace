# dynatrace-ai-dtctl-workspace

[![Dynatrace](https://img.shields.io/badge/Dynatrace-Intelligence-1284C5?logo=dynatrace&logoColor=white)](https://www.dynatrace.com)
[![GitHub release](https://img.shields.io/github/v/release/virtualrussel/dynatrace-ai-dtctl-workspace?color=blueviolet)](https://github.com/virtualrussel/dynatrace-ai-dtctl-workspace/releases/latest)
[![Commits since release](https://img.shields.io/github/commits-since/virtualrussel/dynatrace-ai-dtctl-workspace/latest)](https://github.com/virtualrussel/dynatrace-ai-dtctl-workspace/commits/main)

An AI-powered observability workspace for Dynatrace that combines GitHub Copilot or Claude AI, the Dynatrace MCP server, dtctl, and the [dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai) skills framework to accelerate incident triage, root cause analysis, and day-to-day observability workflows.

Ask natural language questions about your Dynatrace environment and get accurate, production-aware answers, backed by verified domain knowledge, live API access, and pre-built investigation workflows.

---

## Why This Exists

Most teams already have the telemetry but still lose time during incidents. They are unsure where to start, DQL syntax and field names are easy to get wrong, investigations vary person to person, and the context lives in a few experts' heads. An AI assistant without Dynatrace knowledge makes this worse: it guesses field names (`log.level` instead of `loglevel`), writes queries that hit scan limits, and cannot see your data.

This workspace closes that gap with four parts that work together:

| Part | Role | Where |
|---|---|---|
| Prompts | The workflow: what to do, in what order, with what guardrails | `.github/prompts/` |
| Skills | The domain knowledge: correct DQL, fields, and patterns | `.agents/skills/` |
| MCP server | Live, read-only access to your Dynatrace data | `.mcp.json`, `.vscode/mcp.json` |
| dtctl | Resource lifecycle (notebooks, dashboards, workflows, settings) and DQL verification | terminal |

When you run `/troubleshoot-problem`, the assistant starts from a concrete Davis problem, loads the relevant skills, gathers evidence in sequence, and returns likely root causes, impact, and next actions. The same investigation path runs the same way for anyone on the team. The output can also feed adjacent systems, for example a ServiceNow incident enriched with findings from `/troubleshoot-problem`.

---

## Requirements

| Tool | Purpose |
|---|---|
| [Claude Code](https://claude.ai/code) or [GitHub Copilot](https://github.com/features/copilot) in [VS Code](https://code.visualstudio.com/) | The AI assistant. Use one or both. Claude Code also runs standalone in a terminal. |
| [dtctl](https://github.com/dynatrace-oss/dtctl) v0.49.0+ | Dynatrace CLI. `setup.sh` checks the version and offers to install it. |
| A Dynatrace environment | `https://YOUR_TENANT_ID.apps.dynatrace.com`, with permission to create a Platform Token |
| `jq` | Needed by `scripts/sync-upstream.sh` |

---

## Setup

### 1. Clone and run setup

```bash
git clone https://github.com/virtualrussel/dynatrace-ai-dtctl-workspace.git
cd dynatrace-ai-dtctl-workspace
bash setup.sh
```

`setup.sh` checks prerequisites (dtctl, jq, Claude CLI), asks for your tenant URL (`*.apps.dynatrace.com` or `*.sprint.apps.dynatracelabs.com`), lets you choose a **Full read-only MCP** (recommended) or **Core incident analysis** permission profile, and points you to that profile's Platform Token scopes. [docs/PERMISSIONS.md](./docs/PERMISSIONS.md) is the single source for the scope lists and what each profile enables.

**Create a Platform Token:** in your tenant go to **Account Management**, **Identity & access management**, **Platform tokens**, then click the user profile link in the page description (not a "create" button) and **Generate new token**. Add the scopes listed in [docs/PERMISSIONS.md](./docs/PERMISSIONS.md) for your profile and copy the token.

### 2. Connect your assistant

**Claude Code** reads the tenant and token from `DT_ENVIRONMENT` and `DT_PLATFORM_TOKEN`, which the checked-in `.mcp.json` references. `setup.sh` offers two ways to supply them:

- **Local settings (default):** `setup.sh` prompts for the token once and writes both values to `.claude/settings.local.json` (mode `600`, `.gitignore`'d). Nothing else to configure, and the values apply only inside this workspace. Requires `jq`.
- **Environment variables:** export them yourself from your shell profile, then start `claude` from the workspace directory. No token is written to the workspace.

```bash
export DT_ENVIRONMENT="https://YOUR_TENANT_ID.apps.dynatrace.com"
export DT_PLATFORM_TOKEN="<your Platform Token>"
```

Enter the token only at the `setup.sh` prompt or in your own shell, never in a chat with the assistant. If `claude mcp list` shows `INVALID_CONFIG: 'url' is not a valid URL`, `DT_ENVIRONMENT` is not set where `claude` started. An unset `DT_PLATFORM_TOKEN` is sent as literal text and fails with a `401`. A fresh clone shows `dynatrace-mcp` as "Pending approval" in `claude mcp list` until you approve it once in an interactive `claude` session. That is Claude Code's own trust step for any new project's `.mcp.json`.

**GitHub Copilot (VS Code)** reads `.vscode/mcp.json`, which `setup.sh` generates from `.vscode/mcp.json.template` if you answer yes to the VS Code prompt. That file holds your token, is mode `600`, and is `.gitignore`'d. Install the extensions, then open the folder (or run **Developer: Reload Window** if it is already open):

```bash
code --install-extension github.copilot --install-extension anthropic.claude-code
```

To rotate a token, re-run `bash setup.sh` (or change `DT_PLATFORM_TOKEN` if you use environment variables). Never hand-edit the generated `.vscode/mcp.json`; change the template and regenerate.

### 3. Authenticate dtctl

```bash
# Desktop with a keyring: OAuth login
dtctl auth login --context production --environment "https://YOUR_TENANT_ID.apps.dynatrace.com"

# Codespaces, CI, or a keyring error: token-based
dtctl config set-context production --environment "https://YOUR_TENANT_ID.apps.dynatrace.com" --token-ref production-token
dtctl config set-credentials production-token --token <YOUR_PLATFORM_TOKEN>

dtctl doctor
```

When `dtctl doctor` passes, you are connected.

### 4. Verify

In your assistant, run `/health-check`, or ask:

```
Using the dynatrace-mcp server, list the top 5 services by request volume in the last hour
```

A table of services means you are live. If you get nothing or an error, check that `dtctl doctor` passes and, for Claude Code, run `claude mcp list`. A `401` or `403` is an authorization failure, not proof that no telemetry exists. Use [docs/PERMISSIONS.md](./docs/PERMISSIONS.md) to check token scopes, identity IAM, and Grail policies.

---

## Prompts

Slash commands for pre-built investigations. All clients use `/command-name`.

| Prompt | When to use |
|---|---|
| `/health-check` | Routine service health: performance, problems, deployments, vulnerabilities |
| `/daily-standup` | Morning report across services, today vs yesterday |
| `/investigate-error` | "Something is wrong with this service" |
| `/troubleshoot-problem` | Deep 7-step investigation of a specific Dynatrace problem |
| `/incident-response` | Triage of all active problems, ranked by business impact |
| `/performance-regression` | Did my deployment cause a slowdown? Before vs after |

Prompts chain as an investigation deepens: `/daily-standup`, then `/health-check`, then `/investigate-error`, then `/troubleshoot-problem`. For live incidents, go straight to `/incident-response`. [docs/CHEATSHEET.md](./docs/CHEATSHEET.md) has the full workflow picker, dtctl reference, and operational rules.

**The investigation rule:** start incident, error, and known-problem investigations with Davis Problems, so the affected entities and timeframe come from evidence. Log and span queries always need an entity scope and a bounded timeframe, or they can hit the 500GB scan limit. Routine bounded metric, inventory, deployment-comparison, and document queries need no problem first.

---

## Skills

Skills teach the assistant how Dynatrace works. They load automatically when relevant, in three tiers: a catalog of names and descriptions (about 100 tokens each), the full `SKILL.md` on demand, and `references/` files only when needed. The complete list with descriptions is the skills table in [CLAUDE.md](./CLAUDE.md). The inventory pinned to upstream is in `upstream-sources.lock.json`.

Without skills, the assistant guesses, for example `event.status == "OPEN"` (it does not exist) instead of `"ACTIVE"`. The skills encode those corrections before it writes a query.

---

## Resource Lifecycle

The MCP server provides live analysis and document lookup. It does not create or update notebooks, dashboards, workflows, or settings. Skills provide the structure, and dtctl performs the change. See [ARCHITECTURE.md](./ARCHITECTURE.md#resource-ownership) for the routing table.

---

## Keeping Up to Date

Skills, prompts, and the dtctl skill are pinned to immutable upstream commits in `upstream-sources.lock.json`.

```bash
bash scripts/sync-upstream.sh verify   # offline drift and link check
bash scripts/sync-upstream.sh sync     # restore content from the locked revisions
```

Maintainers updating an upstream revision should follow [CONTRIBUTING.md](./CONTRIBUTING.md). Never stage `.vscode/mcp.json`; it contains a token.

---

## Known Limitations

- **Copilot skill discovery is unverified.** GitHub lists `.github/skills`, `.claude/skills`, and `.agents/skills` as Copilot project locations, but which one each Copilot surface reads, and whether it follows symlinks, is not documented. Skills here live in `.agents/skills/` and are reached by Claude Code through a symlink.
- **Windows needs symlink support.** The repo tracks seven symlinks (`.claude/skills` and the six files in `.claude/commands`). On Windows, use WSL, or enable Developer Mode and run `git config core.symlinks true` before cloning, otherwise they check out as plain text files and Claude Code finds no skills or commands. `setup.sh` is bash-only, and its automatic dtctl install supports macOS and Linux.
- **Some vendored skills lag dtctl.** Skills are imported unmodified, so a few use pre-v0.48.0 dtctl syntax (for example `dtctl get hub-extensions --filter` in `dt-upgrade`, now `--search`). The dtctl skill and `docs/CHEATSHEET.md` have the current spellings.

---

## Related Resources

- [ARCHITECTURE.md](./ARCHITECTURE.md): how the components connect
- [docs/PERMISSIONS.md](./docs/PERMISSIONS.md): MCP permission profiles and authorization troubleshooting
- [docs/CHEATSHEET.md](./docs/CHEATSHEET.md): workflow picker and operational quick reference
- [dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai): skills and prompts source
- [dtctl](https://github.com/dynatrace-oss/dtctl): Dynatrace CLI for humans and AI agents
- [Dynatrace MCP Server](https://docs.dynatrace.com/docs/shortlink/dynatrace-mcp-server): official docs
- [Agent Skills spec](https://agentskills.io): the open standard the skills follow

---

## License

Skills and prompts sourced from [dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai) and [dtctl](https://github.com/dynatrace-oss/dtctl) are Apache-2.0 licensed.
