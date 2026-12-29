# Architecture Overview

How this workspace is built and how its components connect. For setup, see [README.md](./README.md).

---

## What This Is

A pre-configured workspace that connects GitHub Copilot or Claude Code to Dynatrace for natural language investigation of production systems, from VS Code or from the terminal via the Claude Code CLI. A slash command replaces manual dashboard navigation and query writing.

An AI assistant without Dynatrace knowledge guesses DQL syntax, uses field names that do not exist, writes queries that hit scan limits, and cannot see live data. This workspace fixes that with domain knowledge (skills), live data access (MCP), and pre-built workflows (prompts), plus dtctl for resource changes.

## Version Requirements

| Component | Minimum | Why |
| --- | --- | --- |
| **dtctl** | see `setup.sh` | Resource lifecycle, environment inventory, and agent-safe query execution. `setup.sh` installs this exact release, and the vendored dtctl skill is pinned to the same tag. |
| **jq** | any | Required by `scripts/sync-upstream.sh` |

The version is set once, in `setup.sh` (`MIN_DTCTL_VERSION`). `scripts/check-config.sh` fails if the dtctl skill in `upstream-sources.lock.json` is pinned to a different release.

---

## Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  Clients                                                                    │
│                                                                             │
│  ┌────────────────────────────────────────────────┐  ┌───────────────────┐  │
│  │                  VS Code                       │  │  Claude Code CLI  │  │
│  │  ┌────────────────┐  ┌──────────────────────┐  │  │  (terminal)       │  │
│  │  │  AI Chat       │  │  Integrated Terminal │  │  │                   │  │
│  │  │  (Copilot or   │  │  dtctl get ...       │  │  │  /health-check    │  │
│  │  │  Claude Code)  │  │  dtctl query "..."   │  │  │  ...and more      │  │
│  │  └───────┬────────┘  └──────────┬───────────┘  │  └─────────┬─────────┘  │
│  │   .vscode/mcp.json              │              │   .mcp.json + settings  │
│  └──────────┼──────────────────────┼──────────────┘            │            │
└─────────────┼──────────────────────┼───────────────────────────┼────────────┘
              │ HTTPS + Bearer Token │ HTTPS + OAuth (dtctl)     │ HTTPS + Bearer
              ▼                      ▼                           ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  Dynatrace Platform: YOUR_TENANT_ID.apps.dynatrace.com                      │
│  Grail (logs, spans, metrics, events) · Davis problem detection ·           │
│  Notebooks, Dashboards, Workflows                                           │
└─────────────────────────────────────────────────────────────────────────────┘
```

Skills (`.agents/skills/`) and prompts load into the assistant in both clients.

---

## The Five Components

### 1. Agent Skills

**Source:** [dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai) and the dtctl repo. **Location:** `.agents/skills/`

Markdown knowledge packages with correct DQL syntax, field names, query patterns, and investigation workflows. They load by progressive disclosure: a catalog of names and descriptions is always loaded (about 100 tokens each), the full `SKILL.md` loads on demand, and `references/` files load only when needed. The skills table is in [CLAUDE.md](./CLAUDE.md).

Claude Code reads skills only from `.claude/skills/`, so that path is a single symlink to `../.agents/skills`. The sync script uses `.agents/skills/` directly. GitHub documents `.github/skills`, `.claude/skills`, and `.agents/skills` as Copilot project locations, but which of them each Copilot surface reads, and whether it follows symlinks, is not stated, so Copilot skill discovery here is unverified.

### 2. MCP Server

**Source:** [dynatrace-mcp](https://github.com/dynatrace-oss/dynatrace-mcp). **Locations:** `.mcp.json` (Claude Code) and `.vscode/mcp.json` (VS Code)

The live data bridge. The assistant calls the MCP server, which runs real API calls and DQL against your tenant. One server is configured:

```
dynatrace-mcp  ->  ${DT_ENVIRONMENT}/platform-reserved/mcp-gateway/v0.1/servers/dynatrace-mcp/mcp
```

Authentication is a Platform Token scoped to specific capabilities. The two clients get it differently:

| Client | Config | Credentials |
| --- | --- | --- |
| Claude Code | `.mcp.json`, checked in | `DT_ENVIRONMENT` and `DT_PLATFORM_TOKEN` from `.claude/settings.local.json` (default, written by `setup.sh`, mode 600, `.gitignore'd) or from your own environment |
| VS Code (Copilot) | `.vscode/mcp.json`, generated and `.gitignore`'d | `setup.sh` writes the tenant and token from `.vscode/mcp.json.template` (mode 600) |

VS Code does not clearly document environment-variable references in `.vscode/mcp.json`, which is why it keeps a generated file.

MCP authorization has three independent layers: the token scope permits an API capability, the identity's IAM permissions limit that identity, and Grail policies restrict buckets, tables, records, and fields. All three must allow a request. dtctl authentication is separate. See [docs/PERMISSIONS.md](./docs/PERMISSIONS.md).

### 3. Prompt Templates

**Source:** [dynatrace-for-ai/prompts](https://github.com/Dynatrace/dynatrace-for-ai/tree/main/prompts). **Locations:** `.github/prompts/` (Copilot) and `.claude/commands/` (Claude Code, symlinks to the Copilot files)

Six investigation workflows saved as slash commands (listed in the README). They combine skills with instructions on what to do, in what order, and with what guardrails:

- Start incidents from Davis Problems to establish affected entities and timeframe
- Scope every log and span query to an entity and a bounded timeframe
- Allow bounded direct queries for metrics, inventory, known entities, deployment comparisons, and documents
- Stop when the evidence does not support deeper investigation
- Load domain skills before writing DQL
- Verify DQL with `dtctl verify query` before running it (a workspace rule in `CLAUDE.md` and `.github/copilot-instructions.md`; the prompts themselves are unmodified upstream files)

Per-prompt contracts are in [docs/PROMPT_CONTRACTS.md](./docs/PROMPT_CONTRACTS.md) and are checked by `sync-upstream.sh`.

### 4. Session Briefing Files

**Locations:** `.github/copilot-instructions.md` (Copilot) and `CLAUDE.md` (Claude Code)

Loaded automatically at the start of every session. They carry the default MCP server, the investigation rule, tool priority (MCP for reads, dtctl for lifecycle), and the prompt and skill directories. They are separate because Copilot reads only `.github/copilot-instructions.md` and Claude Code reads only `CLAUDE.md`. Keep their content in step.

`llms.txt` follows the [llms.txt convention](https://llmstxt.org) as a compact summary for external AI indexers. It is not loaded at runtime. Update it when the workspace description or an operational rule changes materially.

### 5. dtctl CLI

**Source:** [dtctl](https://github.com/Dynatrace/dtctl). **Version:** pinned in `setup.sh`

A kubectl-style CLI that complements MCP with direct resource lifecycle operations. The MCP server does not create notebooks, dashboards, workflows, or settings. dtctl owns those while domain skills define the correct structure.

```bash
dtctl doctor                                  # verify auth and connectivity
dtctl verify query 'fetch dt.davis.problems | limit 5'   # parse check, no scan cost
dtctl get notebook <id> -o json               # fetch for update
dtctl apply -f notebook.json                  # create or update
dtctl exec workflow <id> --input '{"severity":"high"}'   # waits for the run (v0.48.0+); --no-wait to return
```

Use `--input` for workflow input. `--params` is deprecated and no longer carries it. The command reference is in [docs/CHEATSHEET.md](./docs/CHEATSHEET.md). Version-specific behavior is documented in the vendored dtctl skill (`.agents/skills/dtctl/SKILL.md`).

---

## Resource Ownership

The workspace separates analysis knowledge from platform changes so agents do not invent unsupported tool paths.

| Resource | Domain guidance | Read or inspect | Create, update, or execute |
| --- | --- | --- | --- |
| Telemetry and problems | Relevant `dt-obs-*` skill | MCP preferred | Not applicable |
| Notebooks | `dt-app-notebooks` | dtctl; MCP document lookup where applicable | Validate DQL, download first when updating, then `dtctl apply` |
| Dashboards | `dt-app-dashboards` | dtctl; MCP document lookup where applicable | `dtctl apply` |
| Workflows | `dt-alerting` for notification design | `dtctl get` / `dtctl describe` | `dtctl apply`; execute with `--input` |
| Settings | Relevant domain skill | Discover schema and inspect with dtctl | `--validate-only`, obtain approval, then mutate with dtctl |

General workflow and settings lifecycle belongs to the `dtctl` skill. Do not create local replacement skills that duplicate it, and do not substitute one resource type for another because a different tool happens to be available.

---

## Keeping the Workspace Up to Date

Skills, prompts, and the dtctl skill are pinned to immutable upstream commits in `upstream-sources.lock.json`, which also records inventories, deterministic hashes, filename mappings, and the release tag each pin came from. Imports are exact upstream copies; the workspace carries no patches.

```bash
bash scripts/sync-upstream.sh verify   # offline drift and compatibility-link check
bash scripts/sync-upstream.sh sync     # restore content from locked revisions
```

Upstream updates need the release tag and its full commit SHA, plus the `sync --refresh-lock` procedure in [CONTRIBUTING.md](./CONTRIBUTING.md#updating-upstream-content). Imports are staged and validated before installation, and a failure restores the previous trees and lock.

To update dtctl, set `MIN_DTCTL_VERSION` in `setup.sh` and the `dtctl-skill` `ref` and `commit` in the lock to the same release, then follow the contributor procedure. Do not copy the skill directory by hand.

`.github/workflows/upstream-drift.yml` runs weekly and opens an issue when a newer Dynatrace for AI or dtctl release exists than the lock pins.
