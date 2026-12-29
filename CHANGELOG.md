# Changelog

## [13.0.0] - 2026-12-29

### Changed
- Updated the `dynatrace-for-ai` skills and prompts imports from v11.0.0 (`7b281cf`) to v13.0.0 (`9d98932`), covering v12.0.0. Adds `dt-extension-plan` and `dt-extension-development`, taking the total to 41 including `dtctl`. `dt-obs-problems` gains the Events of the Problem step and log pattern comparison against a baseline. `dt-obs-services` covers messaging, FaaS, and outbound database queries. `dt-obs-frontends` adds Session Replay and symbol files. The four mobile setup skills share one structure. Smaller changes in `dt-dql-essentials`, `dt-sec-insights`, `dt-sec-ioc-hunting`, `dt-sec-contextualization`, `dt-upgrade`, and `dt-app-dashboards`.
- Updated the dtctl skill and the version `setup.sh` installs from v0.49.0 to v0.51.0. The skill is now fetched from `Dynatrace/dtctl` (the old `dynatrace-oss` URL redirected).
- Removed both local patches (`upstream-patches/dtctl-v0.49.0.patch` and `upstream-patches/prompts-claude-agent-aliases.patch`). All imports are now exact upstream copies, and `sync-upstream.sh verify` fails if the lock declares a patch. The patch-handling code is gone from `scripts/sync-upstream.sh`. Upgrading is now a matter of changing the pin.
- The prompts are now unmodified upstream files. `CLAUDE.md` and `.github/copilot-instructions.md` tell non-Copilot clients to read "Root Cause Agent" and "Data Analysis Agent" as the MCP problem and DQL tools. The `dtctl verify query` rule, which the prompts patch used to repeat in each prompt, stays in the Global Rule.
- Each import in `upstream-sources.lock.json` records the release tag it came from (`ref`) next to the commit SHA. `scripts/check-config.sh` fails if `MIN_DTCTL_VERSION` in `setup.sh` and the dtctl skill `ref` name different releases.
- Removed hard-coded dtctl versions from `CLAUDE.md`, `.github/copilot-instructions.md`, `README.md`, and `ARCHITECTURE.md`. They now point to `setup.sh`. Replaced the per-release dtctl notes in `docs/CHEATSHEET.md` with a pointer to the vendored dtctl skill.
- Added `.github/workflows/upstream-drift.yml`. It runs weekly, compares the lock's release tags with the latest upstream releases, and opens or updates one issue when they differ.
- Rewrote the update procedure in `CONTRIBUTING.md` and `ARCHITECTURE.md` for exact imports.

### Notes
- The MCP tool names in `.claude/settings.json` (`query-problems`, `get-problem-by-id`, `get-entity-id`, `find-documents`) are not confirmed against a live MCP connection, and upstream v13 does not reference them. Check them with the server connected.
- `dt-upgrade` still uses `dtctl get hub-extensions --filter`, which v0.48.0 renamed to `--search`. That is upstream content and is not patched here.

## [11.0.0] - 2026-12-07

### Changed
- Updated the `dynatrace-for-ai` skills and prompts imports from `306fb94` (v10.0.0) to upstream v11.0.0 (`7b281cf`). `dt-obs-problems` is rewritten for evidence-driven RCA (routes to the logs, tracing, Kubernetes, hosts, cloud and frontends skills, and treats the automated root-cause entity as a hypothesis). `dt-obs-frontends` starts error investigations from `error.type`. `dt-sec-ioc-hunting` hunts only indicators the user supplies. Smaller changes in `dt-obs-genai`, `dt-platform-costs`, `dt-upgrade`, `dt-sec-semantic-mapping`, `dt-sec-insights`, `dt-dql-essentials`, and `dt-setup-react-native`. The skill count stays at 39 and upstream prompts are unchanged.
- Aligned the dtctl skill with dtctl v0.49.0 (covers v0.46.0 to v0.48.0). Pinned to commit `f095867` with a rebuilt overlay, `upstream-patches/dtctl-v0.49.0.patch`. Upstream edited the same lines the v0.45.0 overlay touched, so the overlay was ported by hand rather than rebased. It adds agent-facing notes for the v0.48.0 breaking changes (blocking `exec workflow`, `--no-wait`, `--search`, duration units, exit codes, one JSON envelope per command), the experimental `--admin-access` and `exec profiling`, and markdown document upload.
- Raised the minimum dtctl version from v0.45.0 to v0.49.0 in `setup.sh`, `CLAUDE.md`, `README.md`, `ARCHITECTURE.md`, `docs/ELI5.md`, `CONTRIBUTING.md`, and `.github/copilot-instructions.md`.
- `docs/CHEATSHEET.md`, `CLAUDE.md`, and `.github/copilot-instructions.md` document that `exec workflow` now waits for the run (`--no-wait` to return immediately), and add notes for v0.46.0 to v0.49.0.
- Replaced the 39 per-skill symlinks in `.claude/skills/` with one directory symlink to `../.agents/skills`. Tested with headless Claude Code: it ignores `.agents/skills/` on its own and loads skills through the link. `scripts/sync-upstream.sh` now creates and verifies that single link; the prompt links in `.claude/commands/` are unchanged.
- Removed hard-coded skill counts from `README.md`, `ARCHITECTURE.md`, and `llms.txt`. The inventory in `upstream-sources.lock.json` is the source of truth.
- Claude Code MCP config is now a checked-in, token-free `.mcp.json` (renamed from `.mcp.json.template`) that reads `${DT_ENVIRONMENT}` and `${DT_PLATFORM_TOKEN}` from the environment, and `.mcp.json` is no longer gitignored. The server name stays `dynatrace-mcp`. `setup.sh` offers two Claude Code credential modes. The default writes `DT_ENVIRONMENT` and `DT_PLATFORM_TOKEN` to `.claude/settings.local.json` (mode 600, refused unless gitignored, merged with `jq`), which Claude Code uses to expand `.mcp.json` without any shell variables. The alternative leaves the values to the user's own environment. This replaced an environment-only design after a first-run test failed with `INVALID_CONFIG: 'url' is not a valid URL`, because `setup.sh` cannot export into the parent shell. The CLAUDE.md and Copilot briefing now forbid asking for or accepting a token in chat. It generates `.vscode/mcp.json` only if you opt in, and now passes the tenant and token to `perl` through the environment instead of interpolating them into the command. The VS Code config keeps its template because VS Code does not clearly document environment-variable references in `.vscode/mcp.json`.
- `setup.sh` next steps now run `dtctl auth whoami` and either confirm dtctl is authenticated or print the `dtctl auth login` command, noting that dtctl auth is separate from the MCP Platform Token. `docs/PERMISSIONS.md` documents that new dtctl contexts default to safety level `readwrite-all` and how to use `readonly`. `CLAUDE.md` and `.github/copilot-instructions.md` gain rules to stop and ask for authentication instead of skipping `dtctl verify query`, and to never ask for a token in chat. Found by a smoke test of a fresh copy of the workspace.
- Consolidated documentation. `docs/ELI5.md` and `docs/OVERVIEW.md` are folded into a shorter `README.md` (purpose, requirements, setup, prompts). `ARCHITECTURE.md` is cut by about half; the skill and prompt tables now live only in `CLAUDE.md` and the README. `CONTRIBUTING.md`, `docs/CHEATSHEET.md`, and `llms.txt` describe the new MCP flow.
- `setup.sh` now installs dtctl by downloading exactly `MIN_DTCTL_VERSION` from its release and verifying the tarball against the release `checksums.txt`, instead of piping the upstream `install.sh` from `main` into `bash`. That script always installs the latest release and verifies nothing, so a fresh setup could have pulled an untested version. The installer supports macOS and Linux and was tested with a real download and with a tampered checksum.
- Added `scripts/check-config.sh` and `.github/workflows/verify.yml` (checkout pinned to a commit SHA). CI runs `sync-upstream.sh verify` and the config check on every pull request. The check requires `.mcp.json` to keep the exact `${DT_ENVIRONMENT}` URL, one server, and the `${DT_PLATFORM_TOKEN}` header, rejects token-shaped strings in tracked files, and requires `CLAUDE.md` and `.github/copilot-instructions.md` to match apart from docs link paths. Each rule was tested against a deliberate violation. The workflow itself has not run on a GitHub runner yet.
- Added `.github/CODEOWNERS` for the files that can redirect or expose a token. It takes effect only when branch protection requires code owner review.
- Added a Known Limitations section to `README.md`: unverified Copilot skill discovery, Windows symlink requirements, and vendored skills that lag dtctl.
- Token scope lists now live only in `docs/PERMISSIONS.md`. `setup.sh` no longer carries its own copies of the Core and Full lists (about 45 lines removed); it keeps the profile menu and points to the matching PERMISSIONS section. The Full profile was compared scope by scope against the current Dynatrace MCP "all tools" list (page updated 2026-11-09) and is identical at 24 scopes, and its verification stamp is now 2026-12-07. The Core profile is this workspace's own subset; Dynatrace's per-tool scope table could not be retrieved, so `PERMISSIONS.md` now says plainly that Core is not independently re-verified. `scripts/check-config.sh` fails if the two section names, or the scopes under them, go missing.

### Notes
- Vendored upstream skills still use pre-v0.48.0 spellings in places (for example `dtctl get hub-extensions --filter` in `dt-upgrade`; v0.48.0 renamed it to `--search`). They are imported with `"policy": "exact"`, so they are not patched here.

## [10.0.0] - 2026-11-02

### Changed
- Updated the `dynatrace-for-ai` skills and prompts imports from v8.0.0 (`ca3a63e`) to upstream commit `306fb94` (v10.0.0, untagged), covering the intermediate v8.0.1 and v9.0.0 releases. 4 skills added (`dt-obs-extensions`, `dt-setup-genai`, `dt-setup-openinference-migration`, `dt-upgrade`), taking the total from 35 to 39 including `dtctl`. Existing skills updated across alerting, hosts, Kubernetes, Azure, problems, tracing, costs, security, and the Flutter and React Native setup skills. Upstream prompts are unchanged.
- Re-registered `dynatrace-for-ai-skills` as `"policy": "exact"` and refreshed the inventory and `aggregateSha256` values in `upstream-sources.lock.json`.
- Updated skill counts and skill tables in `CLAUDE.md`, `.github/copilot-instructions.md`, `README.md`, `ARCHITECTURE.md`, `llms.txt`, and `docs/CHEATSHEET.md`.

### Added
- `dt-upgrade` is included in full, with its Python and TypeScript migrators and scanners (about 9 MB). The workspace is intended to make changes back to the connected tenant, so write-capable skills are in scope.

### Removed
- `upstream-patches/dt-obs-frontends-csp-link-fix.patch`. Upstream fixed the broken `csp-violations.md` link, so the patch now reverse-applies. `CONTRIBUTING.md` no longer lists it as registered.

## [8.1.8] - 2026-10-28

### Added
- Project permission allowlist in `.claude/settings.json`, derived from recent session usage, to cut routine prompts. Read-only Dynatrace MCP tools (`execute-dql`, `query-problems`, `get-problem-by-id`, `create-dql`, `get-entity-id`, `get-dynatrace-vulnerabilities`, `ask-dynatrace-docs`, `find-documents`) and the exact commands `dtctl verify query *`, `dtctl get *`, `dtctl version`, and `bash scripts/sync-upstream.sh verify`. This also keeps the new prompt DQL guardrail (`dtctl verify query`) from prompting on every run.

### Notes
- `execute-dql` is allowlisted, so the 500GB scan-limit guardrail relies on the scoping rules in `CLAUDE.md` rather than a permission prompt. Direct `dtctl query` calls are deliberately not allowlisted and still prompt.

## [8.1.7] - 2026-10-28

### Removed
- `upstream-patches/dtctl-v0.43.0.patch` — superseded by `dtctl-v0.45.0.patch` and no longer referenced by `upstream-sources.lock.json` or `scripts/sync-upstream.sh`.

## [8.1.6] - 2026-10-28

### Changed
- Aligned the dtctl skill with dtctl v0.45.0 (covers the missed v0.44.0 and v0.44.1). Pinned to upstream commit `97f26e0` with a regenerated patch overlay (`upstream-patches/dtctl-v0.45.0.patch`). The upstream skill changed only in `references/troubleshooting.md` (`-vv` now redacts auth headers); the overlay adds agent-facing notes for v0.44.0 (new `storage:profiles:read` and `environment-api:dashboard-3rdgen-migration:execute` OAuth scopes requiring a fresh `dtctl auth login`; GCP preview commands now reject `--dry-run`) and v0.45.0 (development-tier `get actions` / `describe action`, gated behind `DTCTL_DEVELOPMENT=actions`).
- Raised minimum required dtctl version from v0.43.0 to v0.45.0 in `setup.sh`, `CLAUDE.md`, `README.md`, `ARCHITECTURE.md`, `docs/ELI5.md`, `CONTRIBUTING.md`, and `.github/copilot-instructions.md`.
- Updated `upstream-sources.lock.json` to pin dtctl-skill to commit `97f26e0` with the new patch and recomputed `aggregateSha256` via `scripts/sync-upstream.sh sync --refresh-lock`.

- Widened the dtctl routing list in `CLAUDE.md` and `.github/copilot-instructions.md` to cover SLO definitions and evaluation, anomaly detectors, lookups, segments, EdgeConnect, extensions, Davis analyzers, Live Debugger breakpoints, API passthrough, and `dtctl diff`.
- Added v0.39.0 to v0.45.0 agent-mode, query, OAuth-scope, and app-action notes to `docs/CHEATSHEET.md`.
- Regenerated `upstream-patches/prompts-claude-agent-aliases.patch` to insert a DQL guardrail at the top of all six prompts: verify with `dtctl verify query` before running DQL through MCP. Refreshed the prompts `aggregateSha256` in `upstream-sources.lock.json`.

### Added
- `upstream-patches/dtctl-v0.45.0.patch` — registered patch overlay for the v0.45.0 upstream commit (`97f26e0`).

## [8.1.5] - 2026-10-13

### Changed
- Corrected documentation found wrong in a repository audit. `dtctl exec workflow --params` is deprecated and no longer carries workflow input at dtctl v0.43.0; `CLAUDE.md`, `.github/copilot-instructions.md`, `ARCHITECTURE.md` (broken example removed) and `CONTRIBUTING.md` now say to use `--input`. `docs/PERMISSIONS.md` no longer lists the nonexistent `dtctl auth can-i` and now uses `dtctl commands <resource> --required-scopes`. `ARCHITECTURE.md` no longer claims jq is needed for config generation. Removed the invalid "VS Code v0.47.0+" wording from `README.md` and `docs/ELI5.md` and the unsupported Claude Code web/desktop claim from `README.md`.
- Fixed stale references: `llms.txt` skill count (35, adds OneAgent), `CONTRIBUTING.md` upstream commit (`ca3a63e`) and patch example (`dtctl-v0.43.0.patch`), the `README.md` description of `docs/PROMPT_CONTRACTS.md`, and `docs/CHEATSHEET.md` (workflow execution listing flags, removed hard-coded date).

## [8.1.4] - 2026-10-13

### Removed
- `upstream-patches/dtctl-v0.40.0.patch` and `upstream-patches/dtctl-v0.41.0.patch` — superseded by `dtctl-v0.43.0.patch` and no longer referenced by `upstream-sources.lock.json` or `scripts/sync-upstream.sh`.

## [8.1.3] - 2026-10-13

### Changed
- Aligned the dtctl skill with dtctl v0.43.0 (covers the missed v0.42.0). Pinned to upstream commit `0694800` with a regenerated patch overlay (`upstream-patches/dtctl-v0.43.0.patch`). Key additions to agent-facing guidance: v0.42.0 agent-mode query auto-correction, `context.empty_reason`/`context.window`, `--jq` without `-o` returning JSON, trimmed `exec analyzer` output (`--series`, `--precision`), no POST retries on 5xx, and the headless-Linux file token store prompt (`DTCTL_TOKEN_STORAGE`); v0.43.0 breaking removal of the `[#N]` array length marker from `-o toon`, and the opt-in `dtctl usage` scan tally (`config set-context --usage-tracking`). Upstream DQL reference now steers text filters away from `lower()` toward `contains(..., caseSensitive:false)`, `matchesValue`, and `matchesPhrase`. The upstream "Companion skills" section is kept, with the `npx skills add` hint replaced by a note that the skills ship in `.agents/skills/`.
- Raised minimum required dtctl version from v0.41.0 to v0.43.0 in `setup.sh`, `CLAUDE.md`, `ARCHITECTURE.md`, `docs/ELI5.md`, and `.github/copilot-instructions.md`; corrected the stale v0.39.0+ prerequisite in `README.md`.
- Updated `upstream-sources.lock.json` to pin dtctl-skill to commit `0694800` with the new patch and recomputed `aggregateSha256` via `scripts/sync-upstream.sh sync --refresh-lock`.
- The new patch uses `a/dtctl/...` paths (as `dtctl-v0.40.0.patch` did) because `sync-upstream.sh` applies it with `-p1` from `.agents/skills`; the v0.41.0 patch used `skills/dtctl/...` paths and does not apply under the script.

### Added
- `upstream-patches/dtctl-v0.43.0.patch` — registered patch overlay for the v0.43.0 upstream commit (`0694800`), covering SKILL.md, DQL-reference, config-management, troubleshooting, and extensions references.

## [8.1.2] - 2026-10-02

### Changed
- Aligned the dtctl skill with dtctl v0.41.0. Updated the registered patch overlay (`upstream-patches/dtctl-v0.41.0.patch`) against the new upstream commit (`3e845a5`). Key additions to agent-facing guidance: memory-efficient large query streaming (row-by-row decode, peak RSS ~41 MB vs ~1.8 GB in v0.40.0; `context.streamed: true`, `context.measured_bytes` absent for streamed results; buffered formats listed explicitly); new `claim environment-share` command (experimental, requires `document:environment-shares:claim` scope, cross-environment failure documented); approximate result warnings now surfaced in `context.warnings` and `metadata.approximations` on stderr; AWS/Azure/GCP monitoring `enable`/`disable`/`update`/`edit`/`apply` now round-trip all unmodelled fields, fixing the silent GCP `logsConfiguration` reset; `--admin-access` works with OAuth login; `--check-scopes` correctly handles any-of scope sets (token with one valid scope from an OR-group no longer exits 5); `apply --dry-run` on settings resources correctly reports `created` for new objects; `delete|describe|edit|history|restore document <slug-id>` resolves non-UUID as document ID first; `--include-types` warns when output format can't carry type metadata; agent detection deterministic with multiple trigger env vars set.
- Raised minimum required dtctl version from v0.40.0 to v0.41.0 in `setup.sh`, `CLAUDE.md`, `README.md`, `ARCHITECTURE.md`, `docs/ELI5.md`, and `.github/copilot-instructions.md`.
- Updated `upstream-sources.lock.json` to pin dtctl-skill to commit `3e845a5` with the new patch and recomputed `aggregateSha256`.

### Added
- `upstream-patches/dtctl-v0.41.0.patch` — registered patch overlay for the v0.41.0 upstream commit (`3e845a5`), covering SKILL.md and four reference files.

## [8.1.1] - 2026-09-28

### Changed
- Extended `scripts/sync-upstream.sh` to support an optional `patch` field on the `dynatrace-for-ai-prompts` import. `sync_locked()` now applies the patch after copying prompt files; `verify()` now checks that the declared patch file exists. Mirrors the existing skill patch mechanism.
- Replaced Copilot-specific agent aliases (`root_cause_agent`, `Root Cause Agent`, `Data Analysis Agent`) across three upstream prompt files (`investigate-error`, `performance-regression`, `troubleshoot-problem`) with client-neutral equivalents via the new registered patch `upstream-patches/prompts-claude-agent-aliases.patch`. The aliases are preserved in parenthetical disambiguation context; bare alias usage is eliminated.
- Inlined prompt runtime constraints directly into the prompts tables in `CLAUDE.md` and `.github/copilot-instructions.md`. Each of the six slash commands now carries required skills, scope rule, and stop condition inline, replacing the deferred instruction to read `docs/PROMPT_CONTRACTS.md` before executing a prompt.
- Corrected the opening paragraph of `docs/PROMPT_CONTRACTS.md` to accurately describe it as a sync-script validation artifact and contributor reference; removed the inaccurate claim that it provides portable runtime requirements to AI clients at runtime.
- Bumped dtctl minimum version from v0.39.0 to v0.40.0 in `ARCHITECTURE.md` and `.github/copilot-instructions.md`, correcting two references missed in the v8.1.0 release.
- Fixed the pre-existing empty `aggregateSha256` for `dtctl-skill` in `upstream-sources.lock.json` so that `scripts/sync-upstream.sh verify` passes cleanly.
- Added `llms.txt` to the workspace maintenance documentation: `ARCHITECTURE.md` now includes a "Supporting Artifact: llms.txt" paragraph in the Session Briefing Files section, and `CONTRIBUTING.md`'s "Files to Update Together" table now includes `llms.txt` with its update trigger.

### Added
- `upstream-patches/prompts-claude-agent-aliases.patch` — registered patch replacing Copilot-specific agent aliases in the three affected upstream prompt files.

## [8.1.0] - 2026-09-28

### Changed
- Aligned the dtctl skill with dtctl v0.40.0. Updated the registered patch overlay (`upstream-patches/dtctl-v0.40.0.patch`) against the new upstream commit (`efd558d`). Key additions to agent-facing guidance: v0.40.0 agent-mode defaults (token-optimal by default — `-o auto` encoding, `--metadata=minimal`, `--series=summary --precision 4`, `--compact`, `--max-field-chars 500`), with a breaking-changes block documenting that `result.records` may now be a CSV/YAML string under `-o auto` and `result.constant` holds columns removed by `--compact`; `get` list 50-item default with `context.has_more`; updated exit codes (auth_required=3, not_found=4, permission_denied=5); `--dry-run` opt-in per command (`delete`/`restore` implement it, `exec` does not except `exec api`); DQL scope precheck returning `insufficient_scope` before executing; DQL parse errors now exposing `error.position`, `error.snippet`, and `error.suggestions`; `context.empty_reason` for empty-result diagnosis; inline result bounds (`--max-output-bytes`, `--max-output-tokens`, `context.truncated`, `context.next`); new `--series=summary|full|downsample:N` and `--compact` flags; `share --no-notify` to suppress email to recipients; `get --limit` and `get --fields` on all list verbs.
- Raised the minimum required dtctl version from v0.39.0 to v0.40.0 in `CLAUDE.md`, `README.md`, and `docs/ELI5.md`.

### Added
- `upstream-patches/dtctl-v0.40.0.patch` — regenerated registered patch overlay for the v0.40.0 upstream commit (`efd558d`).

### Removed
- Retired the v0.39.0 overlay patch (`upstream-patches/dtctl-v0.39.0.patch`) after replacing it with `upstream-patches/dtctl-v0.40.0.patch`.

## [8.0.0] - 2026-09-22

### Changed
- Synced `.agents/skills/` to `dynatrace-for-ai` v8.0.0 (commit `ca3a63e`). Skill count is now 35 (34 `dynatrace-for-ai` skills + `dtctl`). Several existing skills received content refreshes, most notably `dt-app-dashboards`, `dt-app-notebooks`, `dt-dql-essentials` (new discovery reference), `dt-obs-hosts`, `dt-obs-kubernetes`, and `dt-obs-frontends` (new frontend-backend-linking reference).
- Aligned the dtctl skill with dtctl v0.39.0. Regenerated the registered patch overlay against the new upstream base (the v0.38.0 overlay no longer applied cleanly — upstream's own "Resources & verbs" table changed on the same lines) and merged in the still-needed local corrections: version-pin bump, `dtctl doctor` on init, DQL string-quoting fix, and the full resources/verbs table (now including `api`, `breakpoint`, `hub-extension`, `scheduling-rule`, `translate`, and `enable`/`disable`). Also incorporated verified v0.39.0 changes from the upstream release notes that the patch's existing prose had gotten stale on: the breaking `-A -o toon` envelope change and `--jq` null-handling change (`jq_shape_mismatch` instead of a silent `null`), the `apply --dry-run` create-vs-update resolution fix, `update document --create-snapshot`, `update extension <id> --version` for Extensions 2.0 activation, clearer 403 detail on `lookup`/connections/anomaly-detector, and — most importantly — corrected the "Config Trust Model" reference doc, which previously claimed local `.dtctl.yaml` tokens "still work normally"; v0.39.0's credential sealing (local configs can no longer expand `${VAR}`, carry an inline token, or reach a stored OAuth token) made that claim false.
- Raised the minimum required dtctl version from v0.38.0 to v0.39.0 in `setup.sh`, `CLAUDE.md`, `README.md`, `ARCHITECTURE.md`, `docs/ELI5.md`, `docs/CHEATSHEET.md`, `.github/copilot-instructions.md`, and `CONTRIBUTING.md`.
- Updated skill references in `CLAUDE.md`, `.github/copilot-instructions.md`, `README.md`, `ARCHITECTURE.md`, and `docs/CHEATSHEET.md` to reflect the new skill and the updated total count.

### Added
- `dt-setup-oneagent` — reference-only knowledge for installing/uninstalling Dynatrace OneAgent across VM/server, Kubernetes (Operator + DynaKube), AWS Lambda, Windows hosts, remote Linux/EC2 over SSH, and Azure VMs/VMSS. Returns copy-paste-ready commands rather than executing them.
- `upstream-patches/dtctl-v0.39.0.patch` — regenerated registered patch overlay for the v0.39.0 upstream commit (`65ff0de`).

### Removed
- Retired the v0.38.0 overlay patch (`upstream-patches/dtctl-v0.38.0.patch`) after replacing it with `upstream-patches/dtctl-v0.39.0.patch`.

### Known gaps (not yet documented)
- dtctl v0.39.0 shipped several substantial features not yet reflected in the skill, pending hands-on verification against a live binary before writing agent-facing guidance: command stability tiers (`--min-stability`, `--stability-exception`, `stability_blocked`/`deprecated_surface` envelope errors), `dtctl inventory arrivals` (real-time per-signal arrival state), per-context query limits (`query-limits` config block), and non-interactive OAuth login via client credentials (`DTCTL_CLIENT_ID`/`DTCTL_CLIENT_SECRET`).

## [7.0.0] - 2026-08-17

### Changed
- Synced `.agents/skills/` to `dynatrace-for-ai` v7.0.0 (commit `3287f9d`). Skill count is now 34 (33 `dynatrace-for-ai` skills + `dtctl`). Eleven existing skills received content refreshes: `dt-alerting`, `dt-migration`, `dt-obs-kubernetes`, `dt-obs-problems` (migrated off deprecated `smartscape.affected_entity.*` fields); `dt-platform-costs` (billing/cost-attribution substantially expanded); `dt-sec-insights` (expanded vulnerability and detections reference); `dt-sec-ioc-hunting` (new security-events hunting reference); `dt-dql-essentials` (new string-matching reference); `dt-obs-genai`, `dt-obs-aws`, `dt-obs-ext-monitors` (reference refinements).
- Updated skill references in `CLAUDE.md`, `.github/copilot-instructions.md`, `README.md`, `ARCHITECTURE.md`, and `docs/CHEATSHEET.md` to reflect the new and renamed skills and the updated total count.

### Added
- `dt-obs-network-devices` — SNMP-monitored network device monitoring: Smartscape topology, device/interface metrics (CPU, memory, uptime, throughput, errors), and SNMP trap/syslog analysis.
- `dt-obs-network-flows` — Network flow analysis across OneAgent flows, NetFlow/IPFIX/sFlow, and cloud VPC flow logs: top talkers, communication dependencies, connection health (resets, RTT, timeouts), peer entity mapping.
- `dt-obs-compliance-assistant` — EU DORA compliance posture: compliance score, Critical/Important Function (CIF) health, incident lifecycle, and ICT risk inputs.

### Renamed
- `dt-obs-android` → `dt-setup-android`
- `dt-obs-flutter` → `dt-setup-flutter`
- `dt-obs-ios` → `dt-setup-ios`
- `dt-obs-react-native` → `dt-setup-react-native`

## [6.0.3] - 2026-08-17

### Changed
- Aligned the dtctl skill with dtctl v0.38.0. Extended the registered patch overlay to document: API spec discovery and governed HTTP passthrough (`dtctl get apis [--uncovered] [--ops-count]`, `dtctl describe api <name> [--operation 'METHOD /path'] [--raw]`, `dtctl exec api <path>` — safety verdict derived from the API's own specification, not just the HTTP method; surface is unadvertised and granted by no command profile); `apply --write-id` fix (was a silent no-op before v0.38.0 — now actually rewrites the source file); `apply` stderr hint on create-without-`--write-id`; safety-level gating now applied to all `exec` subcommands including `exec function` (previously `readonly` did not block it); `create extension` HTTP 415 upload fix (now works correctly). Also incorporated the corrected Windows PowerShell DQL quoting guidance from the v0.38.0 upstream (single-quoted argument form strips inner double quotes in PowerShell 5.1; correct form is the piped here-string: `@'...'@ | dtctl query`).
- Raised the minimum required dtctl version from v0.37.0 to v0.38.0 in `setup.sh`, `CLAUDE.md`, `README.md`, `ARCHITECTURE.md`, `docs/ELI5.md`, `docs/CHEATSHEET.md`, `.github/copilot-instructions.md`, and `CONTRIBUTING.md`.

### Added
- `upstream-patches/dtctl-v0.38.0.patch` — updated registered patch overlay for the v0.38.0 upstream commit (`b10e188`).

### Removed
- Retired the v0.37.0 overlay patch (`upstream-patches/dtctl-v0.37.0.patch`) after replacing it with `upstream-patches/dtctl-v0.38.0.patch`.

## [6.0.2] - 2026-08-07

### Changed
- Aligned the dtctl skill with dtctl v0.37.0. Extended the registered patch overlay to cover two releases of new feature documentation: the `translate` verb (`dtctl translate lql-to-dql`, `dtctl translate classic-pipelines`), OpenPipeline verify and preview resources (`dtctl verify openpipeline-matcher`, `dtctl verify openpipeline-dql-processor`, `dtctl exec preview-processor`), `dtctl get snapshots <breakpoint>` (by `filename:line` or stable rule ID), breakpoint log messages (`dtctl update breakpoint --log-message`), custom document `update document` and `apply --type`, `--typed`/`--include-types` query output flags, and the parquet self-describing footer change (DQL type block written under `dtctl.dql.types`, readable via DuckDB's `parquet_kv_metadata()`). Replaced the removed `dtctl get classic-pipelines-translation` reference with `dtctl translate classic-pipelines`, and corrected its required OAuth scope (`settings:objects:read`, not `openpipeline:configurations:read`).
- Raised the minimum required dtctl version from v0.35.0 to v0.37.0 in `setup.sh`, `CLAUDE.md`, `README.md`, `ARCHITECTURE.md`, `docs/ELI5.md`, `docs/CHEATSHEET.md`, `.github/copilot-instructions.md`, and `CONTRIBUTING.md`.

### Removed
- Retired the v0.35.0 overlay patch (`upstream-patches/dtctl-v0.35.0.patch`) after replacing it with `upstream-patches/dtctl-v0.37.0.patch`.

## [6.0.1] - 2026-07-29

### Fixed
- Fixed a broken relative link in `dt-obs-frontends/references/error-tracking.md` (linked to `references/csp-violations.md` from inside `references/`, resolving to a nonexistent nested path) — an upstream bug present as of `dynatrace-for-ai` commit `29ad20b` (v6.0.0). Applied as a registered local patch (`upstream-patches/dt-obs-frontends-csp-link-fix.patch`) rather than a direct edit, since `.agents/skills/` content is normally verified as exact upstream content.

### Changed
- Extended `scripts/sync-upstream.sh` and `upstream-sources.lock.json` to support an optional registered patch on the `dynatrace-for-ai-skills` import (previously only `dtctl-skill` supported this), so local fixes on top of a pinned upstream commit survive both `verify` and `sync` (restore-from-lock). See "Registered Local Patches" in `CONTRIBUTING.md`.

## [6.0.0] - 2026-07-29

### Added
- Synced `.agents/skills/` to `dynatrace-for-ai` v6.0.0 (commit `29ad20b`), adding four new skills: `dt-obs-analytics` (Davis analyzers on dashboards/notebooks — anomaly detection, novelty, correlation), `dt-obs-ext-monitors` (3rd-party test/monitor ingestion into Grail via the platform events ingest API), `dt-sec-contextualization` (map security signals/IoCs to runtime entities across topology levels), and `dt-sec-ioc-hunting` (hunt threat-intel IoCs across logs/spans with a threat-exposure score). Skill count is now 31 (30 `dynatrace-for-ai` skills + `dtctl`).
- Documented that `dt-obs-ext-monitors` requires a separate write-scoped token (`openpipeline:events.custom:ingest`) not covered by either standard MCP permission profile, in a new `docs/PERMISSIONS.md` section, with a pointer from `setup.sh`'s token-creation output and the Troubleshooting checklist.

### Changed
- Renamed `dt-obs-ios-sdk` to `dt-obs-ios` across all skill tables, following the upstream rename (frontmatter `description` is unchanged).
- Refreshed reference docs for `dt-migration`, `dt-sec-insights`, `dt-sec-semantic-mapping`, and `dt-obs-log-semantic-mapping` as part of the v6.0.0 sync (no doc-table or frontmatter changes).

## [5.6.1] - 2026-07-22

### Changed
- Updated the workspace to align with `dtctl` v0.35.0 and raised the minimum required version across setup and user guidance. The gate now guarantees environment inventory, plugin discovery, Live Debugger commands, reliable agent/query/auth behavior, and explicit first-apply ID handling.
- Resynchronized the imported `dtctl` skill to the immutable v0.35.0 release commit and rebased the registered local overlay. The skill now covers `inventory`, `plugin`, breakpoints, snapshot decoding, `inspect --jq`, query metadata, progress handling, and `apply --write-id`/`--id`.
- Corrected DTCTL skill DQL examples to use double-quoted DQL string literals with shell-safe single-quoted query wrappers.

### Removed
- Retired the obsolete v0.34.0 DTCTL overlay after replacing it with the provenance-verified v0.35.0 patch.

## [5.6.0] - 2026-07-21

### Removed
- Removed the local `/daily-standup-notebook` prompt from Copilot and Claude command surfaces. The upstream `dynatrace-for-ai` prompt set contains six investigation prompts and does not include this workflow.

### Changed
- Clarified resource ownership: MCP handles its supported analysis and document lookup tools, domain skills define structure and intent, and dtctl performs notebook, dashboard, workflow, and settings lifecycle operations.
- Updated notebook guidance to follow the upstream `dt-app-notebooks` workflow: validate DQL, download the existing notebook before updates, preview with `dtctl apply --dry-run`, and deploy with `dtctl apply`.
- Replaced the stale flat MCP scope list with selectable Full read-only and Core incident-analysis profiles, documented the separate token, identity IAM, and Grail authorization layers, and made permission failures explicit across setup and agent guidance.
- Stopped `setup.sh` from modifying tracked documentation. Token rotation now offers a tenant default only when both generated MCP configs contain the same valid gateway tenant; fresh setup and ambiguous config state require explicit input.
- Enforced dtctl v0.34.0+ as a true fail-fast prerequisite: declined or failed installation, an unavailable binary, and broken, unparseable, or outdated versions now stop setup before tenant or token collection. Beginner guidance now consistently marks dtctl authentication as required.
- Replaced the universal problems-first rule with incident-first and bounded-query guardrails: logs and spans always require entity and timeframe scope, while bounded metrics, inventory, deployment comparisons, and document queries can run directly.
- Added portable contracts for all six exact upstream prompts, including required skills, capabilities, stopping conditions, and authorization-failure behavior shared by Copilot and Claude Code.
- Added immutable upstream provenance, deterministic drift verification and synchronization, an explicit dtctl overlay, and automatic Claude compatibility-link checks.
- Removed the local AWS skill override and its manual reapplication rule so the `dynatrace-for-ai` skill tree remains exact upstream content.
- Repaired MCP recovery and maintenance instructions so generated credential-bearing configs are rebuilt only by `setup.sh` and are never used as committed sources or staging targets.

## [5.5.0] - 2026-07-16

### Breaking
- **Migrated from the local (stdio/npx) Dynatrace MCP server to the official remote HTTP MCP server.** The local server is being deprecated by Dynatrace; the remote server runs inside the Dynatrace tenant itself and is reached over HTTPS with a Platform Token instead of a local `npx`-launched process.
  - `.vscode/mcp.json` and `.mcp.json` are no longer checked into git. They are now generated, `.gitignore`'d files produced by `setup.sh` from new checked-in `.vscode/mcp.json.template` and `.mcp.json.template` files.
  - MCP server `type` changed from `stdio` to `http`; `url` now points at the tenant's `/platform-reserved/mcp-gateway/v0.1/servers/dynatrace-mcp/mcp` gateway path instead of launching `@dynatrace-oss/dynatrace-mcp-server` via `npx`.
  - Authentication changed from local OAuth browser SSO to a user-generated Platform Token, supplied as a Bearer token in the `Authorization` header.
  - **Node.js is no longer a prerequisite** — it was only required to run the local server via `npx`. Removed from `README.md`, `ARCHITECTURE.md`, and `docs/ELI5.md` prerequisite tables, and from the `setup.sh` prerequisite checks.
- `setup.sh`: token/config generation is no longer gated behind the one-time documentation-substitution idempotency check — re-running `setup.sh` on an already-configured clone now skips doc substitution but still regenerates `.vscode/mcp.json` / `.mcp.json` with a freshly entered Platform Token, to support token rotation without a full re-clone.

### Added
- `.vscode/mcp.json.template` and `.mcp.json.template` — checked-in templates for the remote MCP server config, with tenant URL and Platform Token placeholders.
- `setup.sh` now prints the full list of required and optional Platform Token scopes before prompting for the token: mandatory gateway scopes (`mcp-gateway:servers:invoke`, `mcp-gateway:servers:read`), `app-engine:apps:run`, Grail read scopes (`storage:buckets:read`, `storage:logs:read`, `storage:events:read`, `storage:metrics:read`, `storage:spans:read`, `storage:entities:read`, `storage:bizevents:read`, `storage:security.events:read`, `storage:system:read`), Davis scopes (`davis:analyzers:read`, `davis:analyzers:execute`, `davis-copilot:nl2dql:execute`, `davis-copilot:dql2nl:execute`, `davis-copilot:conversations:execute`), and `document:documents:read`. Scope list last verified 2026-07-16 against `docs.dynatrace.com`'s "Server and server tools" reference.
- Security note in `README.md`: the generated config files hold the Platform Token in plaintext, are `chmod 600`'d, and are scoped to the cloned folder — deleting the folder removes the token completely, but this is not equivalent to OS-keychain protection against non-git backup/sync tools sweeping up the folder.

### Fixed
- **`setup.sh`: doc-substitution idempotency check never actually ran.** The check gated on `CLAUDE.md` containing `YOUR_TENANT_ID`, but `CLAUDE.md` never contained that placeholder (it only names the MCP server, never a URL) — so the check always evaluated "already configured," and `README.md`/`ARCHITECTURE.md`/`docs/ELI5.md`/`docs/CHEATSHEET.md` never actually got the user's tenant substituted in, on any run, including the very first. Fixed by gating on `README.md`, which reliably contains the placeholder pre-substitution.
- **`setup.sh`: idempotency check false-triggered on its own example code.** After the fix above, the check (`grep -q "YOUR_TENANT_ID"`) matched a bare `YOUR_TENANT_ID` inside README's own manual-regeneration example command, causing the opposite failure — it always reported "not yet configured" even after a successful run. Fixed by requiring the full placeholder pattern (`YOUR_TENANT_ID.apps.dynatrace.com` / `YOUR_TENANT_ID.sprint.apps.dynatracelabs.com`), which only matches genuine unsubstituted placeholders, not the bare token used in example code.
- **`setup.sh`: reconfiguring required retyping the full tenant URL, and silently desynced docs from config if it changed.** Re-running `setup.sh` on an already-configured clone now detects and displays the existing tenant; pressing Enter keeps it (for Platform Token rotation without retyping the domain). If a different tenant is entered, the script now explicitly warns that the generated config and the documentation would otherwise describe different tenants, and offers to retarget the documentation to match before proceeding.

### Changed
- `ARCHITECTURE.md`: rewrote the architecture diagram (both VS Code and Claude Code CLI now connect via `HTTPS + Bearer Token` directly to the Dynatrace platform-reserved MCP gateway, no local process in between) and the MCP Server section's authentication description.
- `README.md`: restructured the setup flow to front-load Platform Token creation and its required scopes; rewrote the "MCP Configuration Files" section to describe the template/generated split; updated the file-tree diagram to show `.template` files instead of the old live config files; corrected the described `setup.sh` step order to match actual execution (scopes and token are collected before documentation substitution runs); documented the reconfigure/rotation flow.
- `docs/ELI5.md`, `README.md`: documented that Claude Code CLI requires a one-time, per-clone approval before it will connect to a new project's MCP server (`claude mcp list` shows "Pending approval" until approved in an interactive session) — Claude Code's own trust mechanism, not specific to this workspace, but previously undocumented here.
- `CONTRIBUTING.md`: "Updating MCP Configuration" now describes editing `.vscode/mcp.json.template` (never the generated, gitignored live files).
- `docs/ELI5.md`, `docs/CHEATSHEET.md`, `llms.txt`: reworded stdio-process language ("MCP server starts automatically") and Node.js prerequisite mentions to match the new HTTP model.
- `.gitignore`: added `.vscode/mcp.json` and `.mcp.json` (the generated, secret-bearing files).

## [5.1.0] - 2026-07-13

### Breaking
- Raised the minimum required `dtctl` version from v0.32.0 to **v0.34.0** in `setup.sh`, `README.md`, `ARCHITECTURE.md`, `CLAUDE.md`, and `.github/copilot-instructions.md`.

### Added
- **`dt-obs-genai` skill** — LLM/GenAI observability: golden signals (traffic, errors, latency, saturation), LLM signals (model, provider, tokens), cost/token analytics and usage attribution, agent signals (tool calls, steps, loop detection), conversation/session analytics, guardrails, and evaluation results — reads OpenTelemetry GenAI spans and LLM evaluation bizevents.
- **`dt-obs-log-semantic-mapping` skill** — suggests and validates semantic dictionary mappings for audit log integrations (authentication, authorization, user actions, HTTP traffic) from raw vendor payloads or live ingested events; includes sample mappings for CyberArk, Okta, Azure, GitHub, Sonatype, and HTTP logs.
- **`dt-sec-semantic-mapping` skill** — suggests and validates semantic dictionary mappings for new security integrations (vulnerabilities, detections, compliance) against vendor API samples or live tenant data; includes sample mappings for Dynatrace-native and external security event shapes.
- `.claude/skills/` symlinks added for all 3 new skills.
- All 3 new skills added to the skill tables in `README.md`, `ARCHITECTURE.md`, `CLAUDE.md`, `.github/copilot-instructions.md`, `llms.txt`, `docs/CHEATSHEET.md`.
- `dtctl` skill: documented v0.33.0–v0.34.0 dtctl capabilities —
  - `dtctl commands` now defaults to a compact TOON overview instead of ~52 KB JSON; `--brief`/`--full` retained for more detail
  - Query result agent-mode `result.kind` branching (`records` / `result-file` / `summary-only`) and `--spill=auto|never`, `--spill-to`, `--spill-threshold` flags
  - Live progress bar on long-running queries (stderr), with `--no-progress` to suppress it
  - Scan-limit truncation is now flagged explicitly in agent mode with data-reduction advice, instead of a silent partial/empty result
  - Timeseries metric metadata (display name, description, unit) is now included automatically in agent mode — no longer requires the explicit `--metadata=metrics` flag
  - `describe extension --assets=<types>` (+ `--full` for complete asset content) and `dtctl download extension <name> --version <v>` for extension package/asset inspection without a manual download
  - `DTCTL_CONFIG` environment variable — names an explicit, trusted config file so a prepared workspace's aliases/hooks are honored without touching invocations
  - Command profiles (`--profile query|investigate` on a context, or `DTCTL_PROFILE=...`) — restrict which commands `dtctl commands`/`--help` expose, useful for narrowly-scoped agent embeddings
  - `--validate-only` on `create settings` / `edit settings` / `delete settings` — dry-run against the Settings API
  - Cloud monitoring config `disable`/`enable`/`edit` for AWS/Azure/GCP monitoring configs (in addition to `create`/`update`/`delete`)
- `dtctl` skill: re-applied local-only content that upstream's own token-efficiency rewrite dropped but which is still valid against the current CLI — scope preflighting (`--check-scopes`/`--required-scopes`), `classic-pipelines-translation`, the anomaly-detector round-trip recipe, the `error.details` 400-response note, `--feature-set-metrics` on `describe extension`, and the config-trust model (untrusted local `.dtctl.yaml`). These must be re-applied on every future upstream sync until upstream restores them.

### Changed
- Skill count updated from 24 to 27 across all documentation files.
- Resynced 9 skills from upstream dynatrace-for-ai v5.0.0:
  - `dt-sec-insights` — tightened trigger description and added a CIS-primary standard summary vs. entity security-tab view distinction to `references/compliance.md`, plus refreshed `all-security-events.md`, `common-patterns.md`, `data-model.md`, `mistakes-and-troubleshooting.md`, `vulnerabilities.md`.
  - `dt-platform-costs` — clarified scope boundary against query-optimization questions (routes those to `dt-dql-essentials`); refreshed billing/cost reference files.
  - `dt-dql-essentials` — added a dedicated query-optimization framing (faster/cheaper = less data scanned) and cross-referenced the boundary with `dt-platform-costs`.
  - `dt-app-dashboards`, `dt-app-notebooks` — refreshed "analyzing existing content" guidance.
  - `dt-alerting` — refreshed `references/workflow-notifications.md`.
  - `dt-obs-frontends` — refreshed `references/troubleshooting.md` and `references/user-sessions.md`.
  - `dt-obs-ios-sdk` — refreshed `SKILL.md`.
- `dtctl` skill fully resynced from upstream `dynatrace-oss/dtctl` (main branch, v0.34.0 release commit) — adopts upstream's leaner, more token-efficient `SKILL.md` structure.
- `docs/CHEATSHEET.md`: added quick-reference rows for GenAI observability and semantic mapping questions; dtctl section updated with the TOON-default command catalog, command profiles, `DTCTL_CONFIG`, and scan-limit truncation behavior; "Last Updated" refreshed to July 13, 2026.
- `setup.sh`: updated the dtctl-required-features callout shown on a failed version gate to reflect v0.34.0 capabilities.

### Compatibility
- dynatrace-for-ai v5.0.0

## [5.0.0] - 2026-07-06

### Added
- **`dt-sec-insights` skill** — Security Insights: vulnerabilities (RVA/RAP), MITRE ATT&CK detections, and security posture (KSPM/CSPM/VSPM) via `security.events`.
- **`dt-platform-costs` skill** — DPS billing/usage analysis: cost breakdown, spend ranking, chargeback/showback, and entity-level cost drill-down via `dt.system.events`.
- **Mobile instrumentation skills** — `dt-obs-android`, `dt-obs-flutter`, `dt-obs-ios-sdk`, `dt-obs-react-native`: project-level SDK setup for Android, Flutter, iOS (Swift Package Manager), and React Native/Expo.
- `.claude/skills/` symlinks added for all 6 new skills.
- All 6 new skills added to the skill tables in `README.md`, `ARCHITECTURE.md`, `CLAUDE.md`, `.github/copilot-instructions.md`, `llms.txt`, `docs/CHEATSHEET.md`.
- `CONTRIBUTING.md`: "Skill Content Is Upstream-Owned" section documenting that `.agents/skills/` (excluding `dtctl/`) is overwritten wholesale on sync, and flagging the `dt-obs-aws/SKILL.md` dtctl paragraph as a local override that must survive every future sync.

### Fixed
- `dt-obs-kubernetes/references/pod-debugging.md`: DQL reserved-keyword collision — the `init` field alias collided with a DQL keyword; renamed per upstream's fix.
- `dt-obs-hosts/references/host-metrics.md` and `process-monitoring.md`: replaced deprecated `arrayAvg`/`arrayMax`/`arrayMin`/`arrayFirst`/`arrayLast`/`arrayPercentile` + `union:true` DQL patterns with current `summarize`-based syntax.
- `dt-obs-frontends`: full resync — `SKILL.md` and all references were multiple releases behind upstream (missing mobile/sensitive-field documentation, DQL reference links, key-metrics sections); added the missing `references/characteristics.md`.
- `dt-app-dashboards/references/analyzing.md` and `create-update.md`, `dt-migration/references/examples.md` and `mass-data-filtering-strategy.md`, `dt-obs-aws/references/database-monitoring.md`, `load-balancing-api.md`, and `vpc-networking-security.md`, `dt-obs-problems/references/problem-correlation.md` — resynced from upstream; these had silently fallen behind since the v3.0.0-era sync despite that release's commit message claiming they were current.
- `CLAUDE.md` / `.github/copilot-instructions.md`: the "Tool Priority" rule referenced only `dt-obs-*`/`dt-app-*`/`dt-dql-essentials` skills, leaving `dt-sec-insights`, `dt-platform-costs`, `dt-alerting`, and `dt-js-runtime` undocumented as MCP-first telemetry skills. Replaced the enumerated glob with a principle-based statement so it doesn't go stale as new skill categories are added.

### Changed
- Skill count updated from 18 to 24 across all documentation files.
- `README.md` skill table restructured into upstream's categorized layout (DQL & Query Language, Observability, Security, Mobile Instrumentation, Platform, Migration, CLI).
- `dt-obs-aws/SKILL.md` resynced from upstream; the local-only "Check health alerts when:" dtctl paragraph was preserved (re-applied after sync — it does not exist upstream).
- `docs/CHEATSHEET.md`: added quick-reference rows for security/vulnerability questions, mobile instrumentation, and cost analysis; "Last Updated" refreshed to July 6, 2026.

### Compatibility
- dynatrace-for-ai v4.0.0

## [4.0.0] - 2026-07-02

### Breaking
- Raised the minimum required `dtctl` version from v0.30.0 to **v0.32.0** in `setup.sh`, `README.md`, `ARCHITECTURE.md`, `CLAUDE.md`, and `.github/copilot-instructions.md`.

### Fixed
- `setup.sh`: the dtctl version gate was silently a no-op — `dtctl version | head -1` captured the full banner line (`"dtctl version X.Y.Z"`), and comparing that string with `>` against `"0.30.0"` was always true (any string starting with a letter sorts after one starting with a digit), so it passed even for `"unknown"` when dtctl wasn't found. Replaced with `grep -oE` version extraction and a `version_ge()` helper using `sort -V`, which also fixes incorrect ordering on multi-digit segments (e.g. `0.30.10` vs `0.30.9`) and fails closed on unparseable input instead of failing open.
- `CONTRIBUTING.md`: the dtctl sync commit-message example had the same raw-banner-line bug (`v$(dtctl version | head -1)` would have produced `"vdtctl version 0.32.0"`); now extracts just the version number.

### Added
- `dtctl` skill: documented v0.31.0–v0.32.0 dtctl capabilities —
  - `-o jsonl` / `-o parquet` export formats for `dtctl query`
  - Result-spill for large query results + `dtctl inspect` (`--head`, `--tail`, `--page`, `--schema`, `--stats`, `--sample`, streaming `--jq`) for analyzing spilled results locally without re-scanning Grail
  - `dtctl describe analyzer` / `dtctl verify analyzer`
  - `--check-scopes` and `dtctl commands --required-scopes` for token-scope preflighting
  - `dtctl get classic-pipelines-translation` for Classic → OpenPipeline migration
  - Azure `clientSecret` connection setup and rotation, plus `--issuer` override
  - `--metadata=metrics` for timeseries queries
  - `--feature-set-metrics` on `describe extension`, with its breaking `featureSets` map→array output-shape change flagged
  - `error.details` now included in dtctl's 400 error messages
- `docs/CHEATSHEET.md`: guidance to prefer `dtctl inspect` over re-querying for large results, and `-o jsonl`/`-o parquet` for external-analytics exports.

## [3.0.0] - 2026-06-16

### Breaking
- Raised the minimum required `dtctl` version to **v0.30.0**. `setup.sh` now fails fast on older versions.
- `deploy_notebook.sh` and `notebook-validator.js` removed from `dt-app-notebooks` skill. Notebook deployment now uses `dtctl apply` directly — validation runs automatically before every deploy.

### Added
- **`dt-alerting` skill** — full coverage of Dynatrace alerting lifecycle: anomaly detector configuration, Davis alert event history, problem denoising patterns, and workflow notification setup. Includes three reference files (`anomaly-detectors.md`, `davis-events.md`, `workflow-notifications.md`).
- **`dt-js-runtime` skill** — Dynatrace server-side JavaScript runtime: function contract, SDK catalog, fetch behavior, and platform limits. Includes the full `@dynatrace-sdk/*` package reference tree (119 files across 25 SDK packages).
- `dtctl` skill: `dtctl auth status` documented as the universal connection check replacing `auth whoami` (which returns 403 with non-OAuth tokens).
- `dtctl` skill: `--jq` flag for inline output reshaping — filters and transforms query results without an external `jq` binary; table/csv output is auto-promoted to JSON (v0.30.0+).
- `dtctl` skill: workflow listing now documents `--filter`, `--started-since`/`--started-until`, and `--limit` flags for scoped agent queries (v0.29.0+).
- `dtctl` skill: per-project `.dtctl.yaml` trust model documented — aliases and hooks are ignored unless using global config or `--config` (v0.29.0+).
- `dt-obs-problems` skill: "Absolute Timeframes Require Double Quotes" gotcha section — prevents a common DQL syntax error when using ISO 8601 timestamps.
- `dt-app-dashboards` skill: "Deploy with `dtctl apply`" step added to the create/update workflow.
- `dt-app-notebooks` skill: `assets/ExampleNotebook.json` and `assets/visualization-settings.reference.jsonc` added from upstream.
- `.claude/skills/dt-alerting` and `.claude/skills/dt-js-runtime` symlinks added for Claude Code compatibility.
- Both new skills added to all skill tables: `CLAUDE.md`, `.github/copilot-instructions.md`, `README.md`, `ARCHITECTURE.md`, `docs/CHEATSHEET.md`.

### Changed
- **`dt-obs-frontends` skill refactored** — replaced 21-file CamelCase monolith with 10 upstream kebab-case reference files: `web-performance-analysis.md`, `user-sessions.md`, `error-tracking.md`, `mobile-monitoring.md`, `web-vitals.md`, `slow-page-load-playbook.md`, `csp-violations.md`, `visibility-changes.md`, `troubleshooting.md`, `user-actions.md`.
- **`dt-app-notebooks` skill refactored** — replaced with upstream 7-step mandatory `dtctl apply` workflow. References split into `create-update.md`, `sections.md`, and `analyzing.md`. Stale `deploy_notebook.sh` workflow removed.
- `dt-dql-essentials` skill: error rate formula corrected — `errors[] * 100.0 / total[]` (array indexing required for `makeTimeseries` results).
- `dtctl` skill: DQL reference updated with `smartscapeNodes` migration patterns replacing legacy `dt.entity.*` fetch queries.
- `dtctl` skill: troubleshooting guide auth section overhauled — `auth status` replaces `auth whoami`; token type guidance clarified.
- Skill count updated from 16 to 18 across all documentation files.
- `dtctl` minimum version updated from v0.28.0 to v0.30.0 in `setup.sh`, `README.md`, `ARCHITECTURE.md`, `CONTRIBUTING.md`, `CLAUDE.md`, and `.github/copilot-instructions.md`.
- `CONTRIBUTING.md` dtctl sync guidance generalized — removed v0.28.0 milestone framing; now covers current capabilities including `auth status`, `--jq`, and DQL Smartscape.
- `ARCHITECTURE.md` dtctl section updated — structured workflow input framing no longer pinned to a specific version.
- `docs/CHEATSHEET.md` last updated date refreshed to June 16, 2026.

### Migration Notes
- Upgrade dtctl before using this workspace version:
  `curl -fsSL https://raw.githubusercontent.com/dynatrace-oss/dtctl/main/install.sh | bash`
- If you maintained a local `deploy_notebook.sh` workflow, switch to `dtctl apply -f notebook.json -o yaml`. Validation and local file cleanup are handled automatically.
- Re-sync the `dtctl` skill after upgrading: the skill now documents `auth status`, `--jq`, and Smartscape DQL patterns not present in older versions.



## [2.1.0] - 2026-06-01

### Added
- `dt-app-dashboards` skill now includes `assets/visualization-settings.reference.jsonc` — per-visualization settings reference covering all chart types (line, area, bar, categorical, pie, donut, single value, meter, gauge, table, histogram, honeycomb, maps, heatmap, scatterplot). This file was referenced in `references/tiles.md` but missing, causing the agent to fall back to general knowledge when constructing visualization settings.
- `dt-app-dashboards` skill now includes `assets/ExampleDashboard.json` — a working example dashboard demonstrating line chart with thresholds, donut chart, and single value tile.

### Changed
- Removed `skills-lock.json` — skill versioning is handled by git; the lock file was redundant and went stale on any manual skill edit.
- Removed all guidance to run `npx skills add` from `README.md`, `ARCHITECTURE.md`, and `CONTRIBUTING.md`. Skill updates are now documented as a git workflow (copy upstream files, commit, push).
- Cleared default `allow` permissions from `.claude/settings.json` — end users configure their own permissions after cloning.

## [2.0.2] - 2026-06-01

### Changed
- Updated `setup.sh` Step 2 messaging to be generic about launching VS Code and opening the chat window (supports both Claude Code and GitHub Copilot)
- Clarified Step 3 as optional and better documented the Claude Code CLI workflow with automatic MCP server and skill loading
- Removed unnecessary dtctl version-requirement verbiage from session briefings and simplified version requirement wording in `ARCHITECTURE.md`
- Updated `docs/CHEATSHEET.md` to remove outdated dtctl v0.27 notes and added an explicit CHEATSHEET-first instruction in both `CLAUDE.md` and `.github/copilot-instructions.md`

## [2.0.1] - 2026-05-29

### Changed
- Aligned `.github/copilot-instructions.md` with `CLAUDE.md` for dtctl v0.28.0+ guidance, including workflow execution notes and version requirements.
- Preserved Copilot-specific setup wording: "Run `bash setup.sh` to configure your Dynatrace environment on first use."

## [2.0.0] - 2026-05-26

### Breaking
- Raised the minimum required `dtctl` version to v0.28.0.
- `setup.sh` now fails fast when `dtctl` is v0.27.1 or earlier.
- Workspace guidance now assumes v0.28.0+ workflow execution patterns.

### Changed
- Added and expanded version requirement documentation for the dtctl minimum version and its rationale.
- Documented dtctl v0.28.0 behavior updates, including structured workflow input via `--input`.
- Updated setup and contributor guidance to align skill and CLI version expectations.
- Aligned session briefing and setup docs to the new dtctl baseline.

### Migration Notes
- Upgrade dtctl before running setup:
	`curl -fsSL https://raw.githubusercontent.com/dynatrace-oss/dtctl/main/install.sh | bash`
- Verify the installed version:
	`dtctl version`
- If you maintain local skills, re-sync the dtctl skill after upgrade.

## [1.1.3] - 2026-05-19

### Fixed
- Removed trailing comma after the `dtctl` entry in `skills-lock.json` (line 84) that made the file invalid JSON, causing parse failures in `jq` and any automation that reads skill metadata

## [1.1.2] - 2026-05-18

### Changed
- Updated setup guidance in `README.md` and `docs/ELI5.md` to avoid requiring an unnecessary reload when VS Code is being opened for the first time.
- Clarified the VS Code step to support both paths: open the workspace if not yet open, or use `Developer: Reload Window` if already open.
- Aligned troubleshooting wording so verification now refers to the workspace being opened or refreshed after setup.

## [1.1.1] - 2026-05-13

### Fixed
- Removed invalid `_comment` field from `.vscode/mcp.json` that caused MCP config parse errors
- Cleaned up `.github/copilot-instructions.md` to remove stale references

### Changed
- Removed `dtctl-release` and `pr-review` developer-only skills and their dangling symlinks — these were internal tools never intended for the user-facing workspace
- Clarified MCP config documentation: `.mcp.json` serves Claude Code CLI and non-VS Code clients; `.vscode/mcp.json` serves VS Code

---

## [1.1.0] - 2026-05-13

### Added
- Claude Code CLI as a first-class supported client — run `claude` from the workspace directory to start a session with all skills and MCP server active
- `.claude/commands/` directory with slash command symlinks for Claude Code (CLI and VS Code plugin), mirroring `.github/prompts/`
- Claude Code CLI detection and conditional next-step guidance in `setup.sh`
### Fixed
- Corrected prompt invocation syntax across all documentation — Claude Code uses `/command-name`, not `@command-name`
- MCP server now enabled by default in `.claude/settings.local.json` (previously disabled)
- `setup.sh` "Reload VS Code" step is now conditional — only shown when VS Code is detected
- `.mcp.json` correctly documented as serving Claude Code CLI and other non-VS Code clients

---

## [1.0.0] - 2026-05-12

### Initial release

**Investigation workflows (7 prompts)**
- `/health-check` — routine service health: metrics, problems, deployments, vulnerabilities
- `/daily-standup` — morning report across services with today vs yesterday comparison
- `/daily-standup-notebook` — standup report + Dynatrace notebook creation + dtctl verification
- `/investigate-error` — error-focused investigation from a service name
- `/troubleshoot-problem` — deep 7-step investigation into a specific Dynatrace problem
- `/incident-response` — full triage of all active problems during a live incident
- `/performance-regression` — before vs after deployment comparison with rollback/hotfix recommendation

**Domain skills (16)**
- `dt-obs-problems` — Davis problem analysis, root cause, impact assessment
- `dt-obs-logs` — log querying, filtering, pattern analysis, error classification
- `dt-obs-tracing` — distributed traces, spans, failure detection, log correlation
- `dt-obs-services` — RED metrics, SLA tracking, runtime monitoring (Java, .NET, Node.js, Python, PHP, Go)
- `dt-obs-hosts` — host and process metrics, CPU, memory, disk, containers
- `dt-obs-kubernetes` — pods, workloads, nodes, labels, ingress, PVCs
- `dt-obs-aws` — EC2, RDS, Lambda, ECS/EKS, VPC, cost optimization
- `dt-obs-azure` — Azure VMs, AKS, SQL, storage, networking, serverless, cost optimization
- `dt-obs-gcp` — Compute Engine, GKE, Cloud Run, Pub/Sub, VPC, IAM, resource management
- `dt-obs-frontends` — RUM, Web Vitals, user sessions, mobile crashes
- `dt-obs-predictive-analytics` — forecasting, trend detection, anomaly identification, capacity planning
- `dt-app-dashboards` — dashboard JSON creation and modification
- `dt-app-notebooks` — notebook creation and analytics workflows
- `dt-dql-essentials` — DQL syntax, common pitfalls, query patterns
- `dt-migration` — classic entity DQL → Smartscape migration
- `dtctl` — CLI commands for managing Dynatrace resources from the terminal

**Infrastructure**
- MCP server integration (`dynatrace-mcp`) connecting to your Dynatrace tenant
- Dual AI assistant support: Claude Code and GitHub Copilot
- `setup.sh` single-command onboarding
- VS Code workspace configuration with MCP and extension recommendations

**Documentation**
- `README.md` — setup and reference guide
- `ARCHITECTURE.md` — technical overview of how components connect
- `docs/ELI5.md` — beginner-friendly explanation
- `docs/CHEATSHEET.md` — quick reference for skills and prompts
- `CONTRIBUTING.md` — contribution and update workflow
- `llms.txt` — machine-readable workspace summary

**Compatibility**
- dtctl v0.27.1
- dynatrace-for-ai v2.0.0
