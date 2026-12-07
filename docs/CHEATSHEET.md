# Dynatrace AI Workspace — Cheat Sheet

**Use this to pick the right workflow, not write DQL.**

---

## When to use which workflow

| Situation | Start here | What you get back |
|-----------|------------|-------------------|
| Something is broken right now | `/incident-response` | All active problems prioritized by business impact, with mitigation steps and a shareable incident report |
| You have a specific problem ID | `/troubleshoot-problem` | 7-step RCA: scoped logs → error classification → trace timeline → root cause hypothesis |
| Error rates spiked after a deploy | `/performance-regression` | Before/after metrics comparison, bottleneck span, and a rollback or hotfix recommendation |
| Investigating error noise from a service | `/investigate-error [service-name]` | Top 3 error patterns with example logs, related traces, and remediation suggestions |
| Routine service health check | `/health-check [service-name]` | RED metrics, active problems, recent deployments, top slow endpoints, vulnerabilities |
| Morning catch-up across all services | `/daily-standup` | Per-service health status, today vs yesterday comparison, and action items |

---

## Workflow chaining

Most investigations follow this escalation path:

```
/daily-standup           → spot anomalies
  → /health-check        → confirm which service
    → /investigate-error → find the root cause
      → /troubleshoot-problem → deep-dive a specific problem
```

For live incidents, skip straight to `/incident-response` — it triages all active problems at once.

For deploys that went wrong, use `/performance-regression` — it compares before/after and recommends rollback or hotfix.

---

## Skills — what they unlock

Skills are loaded automatically when relevant. You can also ask for one directly.

| Ask about... | Skill used |
|---|---|
| Service error rates, latency, throughput | `dt-obs-services` |
| Kubernetes pods, workloads, crash loops | `dt-obs-kubernetes` |
| Host CPU, memory, disk, processes | `dt-obs-hosts` |
| Frontend performance, Web Vitals, RUM | `dt-obs-frontends` |
| Distributed traces, request flows | `dt-obs-tracing` |
| Log search and pattern analysis | `dt-obs-logs` |
| Problem RCA and impact scope | `dt-obs-problems` |
| AWS resources and infrastructure | `dt-obs-aws` |
| Azure resources and infrastructure | `dt-obs-azure` |
| GCP resources and infrastructure | `dt-obs-gcp` |
| Forecasting, capacity planning, anomaly detection | `dt-obs-predictive-analytics` |
| Vulnerabilities, MITRE ATT&CK detections, compliance posture | `dt-sec-insights` |
| LLM/GenAI cost, latency, tokens, agent or conversation analytics | `dt-obs-genai` |
| Mapping vendor audit logs to the Dynatrace semantic dictionary | `dt-obs-log-semantic-mapping` |
| Mapping new security vendor data to the Dynatrace semantic dictionary | `dt-sec-semantic-mapping` |
| Mapping security findings/IoCs to runtime entities across topology levels | `dt-sec-contextualization` |
| Hunting threat-intel IoCs across logs/spans with a threat-exposure score | `dt-sec-ioc-hunting` |
| EU DORA compliance posture, CIF health, ICT risk | `dt-obs-compliance-assistant` |
| Network device monitoring (SNMP switches, routers, firewalls, load balancers) | `dt-obs-network-devices` |
| Network flow analysis (top talkers, connection health, VPC flows, NetFlow) | `dt-obs-network-flows` |
| Instrumenting a mobile app (Android / iOS / Flutter / React Native) | `dt-setup-android` / `dt-setup-ios` / `dt-setup-flutter` / `dt-setup-react-native` |
| Installing or uninstalling OneAgent (VM, Kubernetes, Lambda, Windows, EC2-over-SSH, Azure) | `dt-setup-oneagent` |
| Dashboards — create or modify | `dt-app-dashboards` |
| Notebooks — create or modify | `dt-app-notebooks` |
| Analyzing a dashboard/notebook with Davis (anomalies, novelty, correlation) | `dt-obs-analytics` |
| Ingesting 3rd-party test/monitor results into Grail | `dt-obs-ext-monitors` |
| Migrating classic entity DQL to Smartscape | `dt-migration` |
| Upgrading a tenant from classic/2nd-gen to 3rd-gen (readiness, migration, cloud integrations) | `dt-upgrade` |
| Extension monitoring status and error troubleshooting | `dt-obs-extensions` |
| Instrumenting a GenAI/LLM app, or migrating Traceloop to OpenInference | `dt-setup-genai` / `dt-setup-openinference-migration` |
| Alerting, anomaly detectors, problem notifications | `dt-alerting` |
| Dynatrace JS runtime functions and SDKs | `dt-js-runtime` |
| DPS billing, cost breakdown, chargeback | `dt-platform-costs` |
| Terminal / CLI operations | `dtctl` |
| Writing any DQL query | `dt-dql-essentials` (always load first) |

---

## Resource lifecycle

MCP is preferred for supported live analysis and document lookup. It does not create or update notebooks, dashboards, workflows, or settings.

| Resource | Route |
|---|---|
| Notebook | Load `dt-app-notebooks`, validate every DQL query, download first when updating, then deploy with `dtctl apply` |
| Dashboard | Load `dt-app-dashboards`, then deploy with `dtctl apply` |
| Workflow | Use `dt-alerting` for notification design; use dtctl to inspect, apply, execute, and view history or logs |
| Settings | Load the relevant domain skill, discover the schema with dtctl, run `--validate-only`, obtain approval, then mutate |

## MCP permissions

Use **Full read-only MCP** by default. Choose **Core incident analysis** only when an administrator requires a smaller permission surface; it excludes RUM, business events, platform costs, document and lookup-file access, query helpers, product help, and Davis analyzers. A `401` or `403` is an authorization failure, not a no-data result. Check the Platform Token scope, assigned identity IAM permissions, and Grail policies using [PERMISSIONS.md](./PERMISSIONS.md).

---

## dtctl — terminal companion

`dtctl` is the CLI-side of this workspace (all dtctl examples below are terminal commands). Use it when you want to verify, query, or manage resources from the terminal rather than through chat.

| Task | Command |
|------|---------|
| Verify connection | `dtctl doctor` |
| Run a DQL query | `dtctl query --client-context "workspace-quick-check" 'fetch dt.davis.problems \| filter event.status == "ACTIVE"'` |
| Verify DQL syntax only | `dtctl verify query --client-context "workspace-quick-check" 'fetch dt.davis.problems \| limit 5'` |
| List workflows | `dtctl get workflows` |
| Execute a workflow (waits for the result; v0.48.0+) | `dtctl exec workflow <id> --input '{"key":"value"}'` (add `--no-wait` to return immediately) |
| List notebooks | `dtctl get notebooks` |
| Fetch a notebook for update | `dtctl get notebook <id> -o json --plain > notebook.json` |
| Preview a notebook deployment | `dtctl apply -f notebook.json --dry-run` |
| Validate a settings mutation | `dtctl create settings ... --validate-only` |
| Include extra document metadata | `dtctl get documents --add-fields "originExtensionId,labels,shareInfo.isShared"` |
| Switch environments | `dtctl config use-context production` / `dtctl config use-context sprint` |

- Filter/reshape command output in-place: `dtctl query ... -o json --jq '<jq expr>'` (v0.30.0+) — no external jq required; table/csv output is auto-promoted to JSON.

- Large query results (v0.32.0+): dtctl spills big results to a local file and returns a summary instead of the full payload. Use `dtctl inspect <file> --schema|--stats|--sample|--page|--jq` to dig into that same result — this is a *local* operation, it does not re-scan Grail. If you need a different slice of data already fetched, reach for `inspect`, not another query.

- Large exports (v0.31.0+): `dtctl query ... -o jsonl` or `-o parquet` for results headed to external analytics tooling (DuckDB/pandas), not for agent consumption.

- Workflow execution listing (`get workflow-executions`): use `--filter`, `--started-since`/`--started-until`, and `--limit` (v0.29.0+) so agents request scoped lists and avoid large payloads.

- Config trust: per-project `.dtctl.yaml` is treated as untrusted by default; aliases and pre/post-apply hooks are ignored unless using global config, `--config`, or the `DTCTL_CONFIG` (v0.34.0+) environment variable. Agents should rely on explicit contexts or flags unless `DTCTL_CONFIG` points at a workspace you control.

- Command catalog: `dtctl commands` defaults to a compact TOON overview (v0.34.0+, previously JSON) — cheaper on agent context. Use `--brief` for scopes/flag types or `--full` for the exhaustive catalog.

- API discovery and passthrough (v0.38.0+): `dtctl get apis [--uncovered]` shows what the environment publishes vs what dtctl wraps natively; `dtctl describe api <name> [--operation 'METHOD /path']` projects the spec down to an operation index or a single ready-to-run invocation; `dtctl exec api <path>` is a governed HTTP passthrough whose safety verdict comes from the spec, not just the HTTP method. Only visible in `dtctl commands --full` — not granted by any command profile.

- Restricting the exposed surface: a command profile (`--profile query|investigate` on a context, or `DTCTL_PROFILE=...`, v0.34.0+) trims which commands `dtctl commands`/`--help` advertise and hard-blocks the rest — useful for a narrowly-scoped agent, but client-side only (not a security boundary).

- Scan-limit feedback: agent mode now flags DQL scan-limit truncation explicitly with data-reduction advice (v0.33.0+) instead of returning a silent partial/empty result — treat it as "narrow the query," not "no data."

- Environment inventory: run `dtctl inventory -o json` before exploratory DQL to discover fetchable objects, buckets, entity types, and supported capabilities. It is read-only and budgeted; use `--budget-queries`, `--budget-seconds`, and `--scan-limit-gbytes` to tune discovery.

- Agent/query correctness: dtctl preserves auto-detected agent envelopes with explicit `-o json`, exposes query cost and ID under top-level `metadata`, polls long-running queries reliably, and reports authentication failures consistently. DQL string values still require double quotes; in bash/zsh, single-quote the whole query: `dtctl query 'fetch logs | filter status == "ERROR"'`.

- Extensibility and debugging: `dtctl plugin list` discovers kubectl-style `dtctl-*` plugins, while `create|get|describe|update|delete breakpoint` and `query --decode-snapshots` support Live Debugger investigations. Breakpoints require OAuth.

- Repeatable apply: use `dtctl apply -f resource.yaml --write-id` on first creation so subsequent applies update the same resource; use `--id <existing-id>` when recovering an unstamped file.

- Agent-mode output (v0.39.0-v0.40.0, breaking for parsers): `-A -o toon` keeps the full envelope, so read `result.records` instead of parsing stdout. Under the default `-o auto`, `result.records` can be a CSV or YAML string; check `context.format` first. Rows drop nulls and constant columns (merge `result.constant` back), numbers are rounded, timeseries are summarised, and `get` lists cap at 50 (check `context.has_more` or pass `--limit 0`). A `--jq` filter that resolves to `null` now exits 1 with `jq_shape_mismatch`. `--dry-run` is rejected (exit 2) by commands that do not implement it, and API failures exit 3 (auth required), 4 (not found), or 5 (permission denied). Pin `-o json` when structural parsing matters.

- Query behaviour (v0.41.0-v0.43.0): very large results stream with a low memory footprint (`context.streamed`), approximate results carry `context.warnings` and `metadata.approximations`, a failed agent-mode query returns a corrected rewrite, empty results carry `context.empty_reason` and `context.window`, and `-o toon` no longer prints a `[#N]` row count (count rows or read `context.total`). `dtctl usage` is an opt-in local tally of bytes scanned (`dtctl config set-context <name> --usage-tracking`) and is the user's decision to enable.

- OAuth scopes (v0.44.0): `dtctl auth login` now requests `storage:profiles:read` and `environment-api:dashboard-3rdgen-migration:execute`. Existing OAuth sessions must run `dtctl auth login` again to pick them up; platform tokens are unaffected.

- App actions (v0.45.0, development tier): `dtctl get actions` and `dtctl describe action <app-id>:<action-name>` list the actions installed apps declare. They are off by default; enable with `DTCTL_DEVELOPMENT=actions` or `dtctl config set development.actions on`, and only when the user asks.

- Breaking changes (v0.48.0): `exec workflow` waits for the run and exits with its result (`--no-wait` for the old behavior; `--wait` is gone). Command-line mistakes exit 2, and exit 1 means the command ran and failed. Durations take units (`--timeout 5m`, not `300`). Substring search on `get workflows|users|groups|hub-extensions` is `--search`, not `--filter`. Cloud flags are kebab-case (`--role-arn`, `--feature-sets`, `--client-secret`, `--locations`). `diff -o json-patch` is `diff --format json-patch`. `-o yaml` uses the JSON field names. Agent mode prints one JSON envelope on every command (use `--no-agent` for plain values). Set `DTCTL_NO_DEPRECATED=1` to find deprecated flags in your scripts (`--name` as a cloud-monitoring selector is removed in v0.50.0).

- New in v0.46.0 to v0.49.0: `exec profiling hotspots|memory <PROCESS-xxx>` for code-level hotspots (experimental, window at most 2h); `share document --environment link|public`; `--admin-access` for workflows and settings owned by other users (experimental; use only when the user asks); `.md` files upload as markdown documents; `exec function --sdk-major-versions`; `inventory --max-result-bytes`; `get runtime-type-definitions`. A cancelled query now exits non-zero, a config file that fails to load is never overwritten, and logging in again keeps a context's safety level.

- Claude Code plugin (v0.49.0+): each release ships `dtctl-plugin.zip` (`https://github.com/Dynatrace/dtctl/releases/latest/download/dtctl-plugin.zip`) with the binary and skill. This workspace installs dtctl via `setup.sh` and vendors the skill instead.

The AI workflows and dtctl point at the same environment — use MCP for supported investigation and dtctl for resource lifecycle operations and verification.

---

## When workflows stop short

These are expected behaviours, not errors:

| What you see | Why | What to do |
|---|---|---|
| "No active problems found" | No problems in last 7 days | Widen to recently closed problems, or check you're on the right environment |
| "No regression threshold exceeded" | `/performance-regression` found no signal | Trust the result — or re-run with a narrower timeframe if you suspect a specific window |
| "Could not correlate to a local file" | `/performance-regression` found the bottleneck span but no matching code | The slow code may be in a dependency or a service not in this workspace |
| Query returns 0 results | Filters too tight, or wrong entity | Verify the service name with `/health-check` first |
| 500GB scan limit hit | Log query too broad | A workflow should have scoped it — if writing your own query, add entity filter + tighter timeframe |

---

## Key rules

**Start incidents, errors, and known-problem investigations with Davis Problems.**
Use the problem record to establish affected entities and the investigation window.

**Never run open-ended log or span searches.**
Always provide an entity and bounded timeframe. During incidents, use the problem window with a small buffer such as ±5 minutes. Routine bounded metric, inventory, known-entity, deployment-comparison, and document queries do not need a problem first.

**Let the workflow drive DQL. Don't write queries from scratch.**
Ask: *"What were the error patterns during the last problem on [service]?"* — not *"Write a DQL query for..."*

**Verify DQL syntax before executing against Grail.**
Use `dtctl verify query '<dql>'` first — whether the query will run via MCP or `dtctl query` directly. It catches parse errors locally without consuming scan budget.

---

## Useful natural language prompts

These work well when you're not sure which workflow to reach for:

- *"Are there any active problems right now?"*
- *"What happened to [service] in the last hour?"*
- *"Show me the slowest endpoints for [service] since the last deployment"*
- *"Create a notebook summarising today's incidents"*
- *"What's the root cause of problem [ID]?"*
- *"Compare [service] performance before and after [deploy time]"*

---

## Session targeting

MCP server: `dynatrace-mcp` → `https://YOUR_TENANT_ID.apps.dynatrace.com/platform-reserved/mcp-gateway/v0.1/servers/dynatrace-mcp/mcp`

Run `bash setup.sh` on first use to configure your tenant and see the Platform Token scopes to grant.

**Claude Code:** the checked-in `.mcp.json` reads `DT_ENVIRONMENT` (with `https://`) and `DT_PLATFORM_TOKEN`. `setup.sh` stores them in the gitignored `.claude/settings.local.json` by default, or you can export them in your shell. Re-run `setup.sh` to rotate. `INVALID_CONFIG: 'url' is not a valid URL` means `DT_ENVIRONMENT` is not set where `claude` started. Never paste a token into the chat.

**VS Code / Copilot:** `setup.sh` generates `.vscode/mcp.json` (`.gitignore`'d; never commit) from the template. Re-run it to rotate the token or change tenants.

---

**MCP server:** dynatrace-mcp (remote HTTP)