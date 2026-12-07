# Contributing to the Dynatrace AI Workspace

This document explains how to update pinned skills and prompts, registered overlays, documentation, and MCP templates in this workspace.

---

## Updating Upstream Content

Skills are domain knowledge files sourced from [Dynatrace/dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai) and [dynatrace-oss/dtctl](https://github.com/dynatrace-oss/dtctl).

`upstream-sources.lock.json` is the source of truth for repository URLs, immutable commit SHAs, source/destination mappings, inventories, content hashes, and registered patches. Never copy individual files into an imported tree.

Verify the current checkout offline:

```bash
bash scripts/sync-upstream.sh verify
```

Restore every import from its locked revision:

```bash
bash scripts/sync-upstream.sh sync
```

To update an upstream source:

1. Resolve and review the new upstream revision, then place its full 40-character commit SHA in `upstream-sources.lock.json`. Never pin a branch or moving tag.
2. Update source/destination mappings when upstream renamed a file. Update an existing file under `upstream-patches/` only when its documented local behavior is still required and applies cleanly to the new revision.
3. Run `bash scripts/sync-upstream.sh sync --refresh-lock`. The command fetches into a temporary directory, applies registered patches, refreshes inventory and hashes, rebuilds Claude compatibility links, and verifies the result before replacing tracked imports. A failed install restores the prior trees and lock.
4. Review the complete diff, especially added/removed files and patch changes. Run `bash scripts/sync-upstream.sh verify` again before staging.

### Skill Content Is Upstream-Owned

Files under `.agents/skills/` are synchronized as complete imported roots. The `dynatrace-for-ai` skill tree is exact upstream content, unless a registered patch overrides it (see below). The separately sourced `dtctl` skill may contain only the overlay declared in the lock and stored under `upstream-patches/`. Unregistered edits fail verification and must not be committed.

### Registered Local Patches

`dynatrace-for-ai-skills` defaults to `"policy": "exact"` with no patch. When a local fix is needed on top of a pinned upstream commit, switch it to `"policy": "patched"` and add a `"patch"` field pointing at a file under `upstream-patches/`; the sync script applies it to the fetched tree (via `patch -p1 --forward`) before the aggregate hash is computed, exactly like the `dtctl-skill` overlay. This is the only sanctioned way to carry a local fix on top of upstream content — hand-editing a file under `.agents/skills/` without a registered patch will fail `sync-upstream.sh verify` and be silently overwritten (and `sync` with no `--refresh-lock` will fail its integrity check) on the next sync.

No skills patch is currently registered. The former `dt-obs-frontends-csp-link-fix.patch` was removed after the broken `csp-violations.md` link was fixed upstream (present in v10.0.0, `306fb94`); the `dynatrace-for-ai-skills` import is back to `"policy": "exact"`.

To register a new patch:

1. Make the desired local edit against a copy of the pristine fetched content, then generate a unified diff rooted at the skill's path relative to `.agents/skills/` (e.g. `diff -ruN a/<skill>/<file> b/<skill>/<file>`), matching the format already used by `upstream-patches/dtctl-v0.49.0.patch`.
2. Save it under `upstream-patches/` and set the `patch` field on the `dynatrace-for-ai-skills` import in `upstream-sources.lock.json`.
3. Run `bash scripts/sync-upstream.sh sync --refresh-lock` to apply it and recompute the hash, then `bash scripts/sync-upstream.sh sync` (no flag) to confirm the restore path still succeeds.

---

## Syncing dtctl after Upgrades

**Important:** When you upgrade dtctl, the dtctl skill must be updated to match.

Raising `MIN_DTCTL_VERSION` in `setup.sh` also changes what `setup.sh` installs: it downloads exactly that release and verifies it against the release `checksums.txt`, instead of using the upstream `install.sh`, which always installs the latest release and does not verify the download. Confirm the new release publishes `checksums.txt` and the `dtctl_<version>_<os>_<arch>.tar.gz` assets before merging.

### Why This Matters

The dtctl skill is versioned alongside the dtctl binary. If your binary is newer than the skill, the skill may reference flags or resource types that don't exist yet, and vice versa. Always sync after upgrading.

### When to Sync

After upgrading dtctl:

```bash
dtctl version
```

If the version differs from the locked dtctl source, update the `dtctl-skill` commit and overlay through the lock-refresh procedure above. Do not copy the skill manually.

### What the Skill Documents

The skill covers all current dtctl capabilities including:

- **Structured workflow input:** `--input` flag with JSON payloads (`--params` is deprecated and no longer carries workflow input)
- **AWS provider support:** Feature parity with Azure/GCP for cloud integrations
- **Auth status check:** `dtctl auth status` works for all token types (replaces `auth whoami` which fails with non-OAuth tokens)
- **DQL Smartscape:** `smartscapeNodes` patterns for entity queries

Make sure examples in the skill match the installed version.

---

## Updating MCP Configuration

The Claude Code config is `.mcp.json`, checked in and token-free: it references `${DT_ENVIRONMENT}` and `${DT_PLATFORM_TOKEN}`. The VS Code config uses a template, `.vscode/mcp.json.template`, which `setup.sh` copies to `.vscode/mcp.json` with the tenant and token substituted. The generated `.vscode/mcp.json` is `.gitignore`'d and contains user credentials, so never commit it.

When updating the MCP server structure (e.g., changing the gateway URL path, adding a new server, changing header names):

1. Edit `.mcp.json` for Claude Code and `.vscode/mcp.json.template` for VS Code. Keep the server name `dynatrace-mcp`, because `.claude/settings.json` allowlists tools as `mcp__dynatrace-mcp__*`.
2. Keep the two files equivalent (the VS Code file uses a `servers` key and Claude Code uses `mcpServers`).
3. Commit only `.mcp.json` and the template. `.mcp.json` must keep using `${DT_ENVIRONMENT}` and `${DT_PLATFORM_TOKEN}` and never contain a literal token.

**Do not commit the generated `.vscode/mcp.json`.** It is git-ignored because it contains a real tenant URL and Platform Token. Users regenerate it by running `setup.sh`.

**Do not substitute tenant hostnames into tracked documentation or templates during setup.** Product docs and source templates must remain tenant-neutral.

To verify your changes work before committing, test locally:
1. For VS Code, re-run `setup.sh` to regenerate `.vscode/mcp.json` from the modified template; for Claude Code, export the two variables
2. Test the MCP connection in VS Code or with `claude mcp list`
3. Verify `git status` shows only the files you edited (the generated `.vscode/mcp.json` must not appear)

---

## Updating Prompts

Prompts are exact mapped imports in `.github/prompts/` and symlinked in `.claude/commands/` for Claude Code compatibility. Do not edit prompt bytes locally. Cross-client runtime requirements belong in `docs/PROMPT_CONTRACTS.md` and are checked one-to-one against the locked prompt inventory.

When upstream adds, removes, renames, or modifies a prompt:

1. Update the prompt commit and source/destination mappings in `upstream-sources.lock.json`.
2. Update `docs/PROMPT_CONTRACTS.md` so every mapped prompt has exactly one complete contract.
3. Run `bash scripts/sync-upstream.sh sync --refresh-lock` and review prompt and symlink changes.
4. Test locally:
   - In VS Code with GitHub Copilot: `/your-command`
   - In Claude Code CLI: `claude` then `/your-command`

### Prompt Best Practices

- **Start incident workflows with problems.** Never encourage log or span searches without an entity and bounded timeframe; bounded metric and inventory workflows do not require a problem.
- **Keep prompt bytes upstream-owned.** Put portable capability requirements in `docs/PROMPT_CONTRACTS.md`, not client-specific prompt frontmatter.
- **Name the real lifecycle tool.** Artifact prompts must route notebook, dashboard, workflow, and settings mutations through dtctl rather than imply unsupported MCP capabilities.
- **Keep resource types distinct.** Never substitute a notebook, dashboard, workflow, or settings object for another resource type to fit an available tool.
- **Document version requirements.** If a prompt uses dtctl features from v0.30.0+, add a note at the top.
- **Test with real data.** Run the prompt against your test environment before committing.

---

## Updating Documentation

Each document has one primary responsibility. Link to the owner instead of copying detailed procedures or scope lists into multiple files.

| File | Owns |
| --- | --- |
| `README.md` | User setup, quick start, and the user-facing skill/prompt catalog |
| `docs/CHEATSHEET.md` | Operational workflow routing and concise guardrails |
| `ARCHITECTURE.md` | Component boundaries, data flow, and resource ownership |
| `docs/PERMISSIONS.md` | MCP authorization profiles, layers, and troubleshooting |
| `docs/PROMPT_CONTRACTS.md` | Portable per-prompt runtime requirements and degradation behavior |
| `upstream-sources.lock.json` and `scripts/sync-upstream.sh` | Source provenance, inventory, hashes, overlays, and synchronization |
| `CLAUDE.md` and `.github/copilot-instructions.md` | Startup-critical client routing only |

### Files to Update Together

When making changes that affect multiple docs:

| File | Loaded By | When to Update |
| --- | --- | --- |
| `ARCHITECTURE.md` | Developers, contributors | Architecture changes, new components |
| `CLAUDE.md` | Claude Code (CLI and VS Code plugin) | Session defaults, tool priority, new prompts |
| `.github/copilot-instructions.md` | GitHub Copilot | Session defaults, tool priority, new prompts |
| `README.md` | Setup flow, new users | Purpose, prerequisites, setup, quick start |
| `docs/CHEATSHEET.md` | Active users | Workflow reference, command quick lookup |
| `llms.txt` | AI indexers and discovery tools | Skill or prompt count changes, operational rule updates, or core workspace description changes |

Example: If you add a new prompt, update:
1. The prompt file in `.github/prompts/`
2. Symlink it in `.claude/commands/`
3. Add to the "Prompts" table in both `CLAUDE.md` and `.github/copilot-instructions.md`
4. Add to `docs/CHEATSHEET.md` under the appropriate workflow section

---

## Testing Changes Before Commit

1. **Skills:** Run a health-check prompt to verify skills load
   ```bash
   claude
   /health-check
   ```

2. **Prompts:** Test in both Claude Code and GitHub Copilot (if available)
   ```bash
   claude
   /your-new-command
   ```

3. **dtctl:** After upgrading, verify version and re-sync skill
   ```bash
   dtctl version
   dtctl get workflows  # Verify CLI works
   ```

4. **Documentation:** Open `ARCHITECTURE.md`, `CLAUDE.md`, and `README.md` in your editor and verify all links work and content is accurate

5. **Repository checks:** Run both offline checks. CI (`.github/workflows/verify.yml`) runs the same two commands on every pull request
   ```bash
   bash scripts/sync-upstream.sh verify   # pinned content, hashes, and links
   bash scripts/check-config.sh           # `.mcp.json` shape, token leaks, instruction-file parity
   ```
   `check-config.sh` fails if `.mcp.json` points anywhere other than `${DT_ENVIRONMENT}`, adds a server or header, contains a literal token, or if `CLAUDE.md` and `.github/copilot-instructions.md` differ beyond docs link paths. `.github/CODEOWNERS` marks the files that can redirect or expose a token, and takes effect only when branch protection requires code owner review.

---

## Git Workflow

1. Create a branch:
   ```bash
   git checkout -b feat/description-of-change
   ```

2. Make changes in `.agents/skills/`, `.github/prompts/`, docs, etc.

3. Test locally (see "Testing Changes Before Commit" above)

4. Commit with clear messages:
   ```bash
   git add .agents/skills/
   git commit -m "Update skills to v$(date +%Y-%m-%d)"
   
   git add CLAUDE.md .github/copilot-instructions.md
   git commit -m "Add /new-prompt to session briefings"
   ```

5. Push and create a pull request:
   ```bash
   git push -u origin feat/description-of-change
   ```

---

## Questions?

For issues with skills, prompts, or MCP setup:

- **dtctl or MCP:** See [github.com/dynatrace-oss/dtctl](https://github.com/dynatrace-oss/dtctl) or [github.com/dynatrace-oss/dynatrace-mcp](https://github.com/dynatrace-oss/dynatrace-mcp)
- **Skills source:** See [github.com/Dynatrace/dynatrace-for-ai](https://github.com/Dynatrace/dynatrace-for-ai)
- **This workspace:** Open an issue in [github.com/virtualrussel/dynatrace-ai-dtctl-workspace](https://github.com/virtualrussel/dynatrace-ai-dtctl-workspace)
