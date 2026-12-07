---
name: dtctl
description: Investigate incidents, debug performance issues, analyze logs, and manage observability resources in Dynatrace using the dtctl CLI. Use this skill whenever the user asks about error rates, latency spikes, service health, crash-looping pods, web vitals, SLO status, open problems, root cause analysis, log patterns, trace analysis, or building dashboards — even if they don't mention Dynatrace by name. Also covers DQL queries, workflow management, notebook and dashboard creation, settings configuration, and any operations against a Dynatrace environment.
---

# Dynatrace Control with dtctl

Operate `dtctl`, the kubectl-style CLI for Dynatrace. Pattern: `dtctl <verb> <resource> [flags]`.

This skill targets dtctl v0.49.0 or newer. Confirm with `dtctl version`.

## Initialization

Run once to establish context, permissions, and the command catalog:

```bash
dtctl version                           # the binary on PATH (a stale one can shadow a newer install)
dtctl doctor                            # config, context, token, connectivity, auth
dtctl commands                          # compact overview: verbs, resources, subcommands (TOON default)
# dtctl commands --brief                 # + mutating/access/scopes + flag types
# dtctl commands --full                  # exhaustive catalog: descriptions, flag defaults, global flags
dtctl config current-context            # active context
dtctl config describe-context "$(dtctl config current-context --no-agent)" --plain  # env URL + safety level
dtctl auth status --plain               # token type (OAuth vs API/platform) + safety level
dtctl inventory                         # what data exists HERE: fetchable objects, buckets, entity census, capabilities
```

Safety levels: `readonly`, `readwrite-mine`, `readwrite-all`, `dangerously-unrestricted`.

`dtctl commands` answers "what can I run?"; `dtctl inventory` answers "what is there to query?" — run it before exploratory DQL. It partitions catalog objects into fetchable vs query-only (never `fetch metrics` or `fetch smartscape.*`), and reports capabilities as present, absent (with the evidence checked — cite it instead of re-probing), or unknown (no verdict; not evidence of absence). Org-specific capability definitions: `--definitions file.yaml`.

Don't use `dtctl auth whoami` to test connectivity — it needs an OAuth token with `app-engine:apps:run` and returns a spurious 403 for plain API or read-scoped tokens even when reads work. Confirm with a real `get`/`query`.

## DQL (required reading)

Before writing, modifying, or running any DQL (`dtctl query`, `dtctl wait query`, query files), consult `references/DQL-reference.md` and follow it over any assumption or memory.

```bash
dtctl query 'fetch logs | filter status == "ERROR" | limit 100' -o json --plain
dtctl query -f query.dql --set host=h-123 --set timerange=2h -o json --plain   # Go-template vars
dtctl wait query 'fetch spans | filter test_id == "test-123"' --for=count=1 --timeout 5m
dtctl query "timeseries avg(dt.host.cpu.usage)" -o chart --plain
```

Billable `fetch` (logs, events, bizevents, spans) bills by bytes scanned and dashboard tiles re-bill on every refresh — read "Scan Cost" in `references/DQL-reference.md` before emitting DQL, and treat a PARTIAL or sampled result as incomplete.

`query` preflights a DQL statement's storage scopes before sending — if the token lacks access it returns `insufficient_scope` naming the missing scopes and what the token *can* read, so agents don't fan out into repeated `NOT_AUTHORIZED_FOR_TABLE` errors. DQL parse errors now include `error.position`, a caret-marked `error.snippet`, and `error.suggestions` with a corrected query for common traps. A cancelled query now fails (non-zero exit) instead of exiting 0.

Long-running queries show a live progress bar on stderr; add `--no-progress` to suppress it (e.g. when piping stderr somewhere unexpected).

dtctl not installed/working? See [references/troubleshooting.md](references/troubleshooting.md).

## Companion skills (Dynatrace for AI)

This skill covers operating dtctl. The [Dynatrace for AI](https://github.com/Dynatrace/dynatrace-for-ai) skill pack adds the domain knowledge: `dt-dql-essentials` (DQL syntax, pitfalls, query optimization), `dt-obs-*` (logs, problems, services, tracing, hosts, kubernetes, frontends, aws/azure/gcp), and `dt-app-dashboards` / `dt-app-notebooks`. When they are loaded, use them for what to query and dtctl to run it. In this workspace they ship in `.agents/skills/`, so they are normally already loaded; if one is missing, tell the user rather than installing it unasked.

## Resources & verbs

Resources and aliases are discoverable via `dtctl commands` (run at init). They include: analyzer, anomaly-detector, api, app, aws/azure/gcp connection & monitoring, breakpoint, bucket, copilot-skill, dashboard, document, edgeconnect, environment, extension, extension-config, function, group, hub-extension, intent, license, license-settings, lookup, notebook, notification, scheduling-rule, sdk-version, segment, settings, settings-schema, slo, slo-template, trash, user, workflow, workflow-execution, and workflow task result. **Use IDs, not names** — names may be ambiguous and fail.

| Verb | Example |
|------|---------|
| get / describe | `dtctl get workflows --mine` · `dtctl describe workflow <id-or-name>` · `--limit` and `--fields col1,col2` work on all list verbs; defaults to 50 items (`context.has_more` tells if more exist; `--limit 0` for all) · substring search on workflows, users, groups and hub-extensions is `--search foo` (v0.48.0 renamed it from `--filter`) |
| create / update | `dtctl create breakpoint path/File.java:42` · `dtctl update breakpoint <id> --enabled=false` · `dtctl update extension <id> --version <v>` (activates that version as the environment-wide active one) |
| apply / edit / delete | `dtctl apply -f wf.yaml --set env=prod --write-id` · `dtctl delete workflow <id>` |
| enable / disable | `dtctl enable aws monitoring --name prod` · `dtctl disable azure monitoring --name prod` (`--name` as a selector is deprecated and removal is planned for v0.50.0; prefer the ID) |
| exec | `dtctl exec function <id> --payload '{...}'` · `dtctl exec analyzer <id> --input '{...}'` · `dtctl exec preview-processor --config-id <id>` · `dtctl exec api /path [-X METHOD] [-d BODY\|@file\|@-] [--dry-run]` (also workflow, copilot). `exec workflow` waits for the run to finish and its exit code is the run's result (0 success, 1 error or cancelled); add `--no-wait` to return immediately (v0.48.0; `--wait` is gone). Durations take units: `--timeout 5m`, not `--timeout 300`. |
| exec profiling | `dtctl exec profiling hotspots PROCESS-xxx` · `dtctl exec profiling allocations PROCESS-xxx` (allocation pressure, not live heap; survived bytes are bytes × GCs survived, not a size). Reach for it when the question is *why* code is slow, busy, blocked or growing: hot methods, lock/IO waits behind low CPU, a slow endpoint (`--leaf-type service`), background CPU, a memory leak suspect. Metrics show *that*; profiling shows *which code*. (Experimental code-level profiling of a process, not a SERVICE: map a service to its processes first; folded stacks with per-stack running/lock/io/wait; `--view functions` ranks functions by self/total time summed over all stacks (use it for "which function is hot"), `--focus <function>` shows its callers and callees; optional `--leaf-type total\|service\|background`, `--app-only`, `--limit`, `--default-timeframe-start 'now()-1d'`; window at most 2h; `-o json` gives the same rows) |
| query / wait | `dtctl query "fetch logs \| limit 10"` · `dtctl wait query ... --for=any` |
| inspect | `dtctl inspect <file> --head 20` · `--jq 'select(.status == 500)'`, `--tail`, `--page --offset N --limit M`, `--fields a,b`, `--schema`, `--stats`, `--sample N`, `--list` (local spilled-file access — no Grail re-query) |
| logs / history / restore | `dtctl logs workflow-execution <id>` · `dtctl history dashboard <id>` · `dtctl restore dashboard <id> 3` (version is positional; snapshots exist only if the update passed `--create-snapshot`) |
| share / unshare | `dtctl share dashboard <id> --user a@example.com` · `--no-notify` suppresses email to all recipients (including group members) · `dtctl share document <id> --environment link` (environment share link) or `--environment public` (visible to everyone in the environment; confirm with the user first) |
| claim | `dtctl claim environment-share <share-id \| share-url>` — claims a shared document from a `#share=` link; prints document ID and type; requires `document:environment-shares:claim` scope (`readwrite-mine`+); `--dry-run` supported; fails with an error if the share URL belongs to a different environment; `[Experimental]` |
| find / open | `dtctl find intents --data trace.id=abc` · `dtctl open intent <app/intent> --data k=v` |
| diff / verify | `dtctl diff -f wf.yaml` (`--format json-patch`, renamed from `-o json-patch` in v0.48.0) · `dtctl verify query 'fetch logs' --fail-on-warn` · `dtctl verify analyzer <id> -f in.json` · `dtctl verify openpipeline-matcher '<dql>'` · `dtctl verify openpipeline-dql-processor '<script>'` |
| translate | `dtctl translate lql-to-dql 'log.source="x"'` · `dtctl translate classic-pipelines logs` |

Davis analyzers: before running one, `dtctl describe analyzer <id>` shows its required/optional inputs and result schema (add `--doc` for full docs, `-o json` for the raw schemas); `dtctl verify analyzer <id> -f in.json` validates an input without executing (exit 0 valid / 1 invalid).

## Output for agents

`--agent`/`-A` is auto-detected in AI environments (implies `--plain`; opt out with `--no-agent`). Explicit `-o json` preserves auto-detected agent mode; explicit non-JSON output opts out. Agent mode wraps output in `{ok, result, context}` (errors: `{ok:false, error:{code,message,status_code}}`, where `context` carries `total`, `has_more`, `suggestions`, and `warnings` — an array of advisory strings such as approximate-result notices). Since v0.48.0 every command, including `ctx token`, `ctx current` and `version`, prints one JSON envelope in agent mode; add `--no-agent` for the plain value, and streaming flags (`--watch`, `--live`, `--follow`, `--stream`) are unavailable. Exit codes: 0 ok, 1 command ran and failed, 2 usage error (bad or conflicting flags, wrong argument count), 3 `auth_required`, 4 `not_found`, 5 `permission_denied`. Since v0.49.0 error codes follow the error's type rather than words in its message. Query cost/performance metadata such as scanned bytes and query ID is emitted under the envelope's top-level `metadata` key; `metadata.approximations` lists any result approximations (also emitted as `Warning: …` on stderr). When a large result streams row-by-row to disk, `context.streamed: true` is set and `context.measured_bytes` is absent (bytes are unknown until the stream completes).

```bash
-o toon          # token-efficient structured output — prefer for agents
-o json|yaml|csv # other machine formats
-o jsonl|parquet # streaming / columnar export for large results (pipe to a file, query with DuckDB)
-o chart|sparkline|barchart   # time series
-o table|wide    # human-readable (table is the default)
--jq '.[].id'    # filter structured output (json|yaml|toon; other formats auto-promote to json)
--typed          # cast scalar columns to native types: long/duration→number, boolean→real bool; safe for jq arithmetic; opt-in
--include-types  # add DQL declared type block for all columns (including nulls); in agent mode comes back as result.types; implied by --typed; warns when the output format can't carry type metadata (e.g. -o csv)
--series=summary # (agent default) min/max/avg/last + sparkline; --series=full for raw arrays; --series=downsample:N for up to N extreme-preserving points
--compact        # (agent default) drop nulls; move all-constant columns → result.constant; --compact=false to opt out
--max-field-chars 500   # (agent default) clip strings; 0 for full values
--max-output-bytes SIZE # bound the whole inline result (keeps leading rows that fit)
--max-output-tokens N   # same bound in tokens
```

**Breaking in v0.39.0:** `-A -o toon` now keeps the full agent envelope at every result size — rows sit inside it as a TOON string under `result.records` (`encoding: "toon"`), instead of a bare TOON document once the result was small enough to skip spilling. Read `result.records`, don't parse stdout as TOON. Also, a `--jq` filter that resolves to `null` (a jq-valid but shape-mismatched filter) now exits 1 with `jq_shape_mismatch` instead of silently returning `null` with exit 0 — a filter that legitimately matches nothing still returns `[]`. If you treated a `null` result as "no data", check for `[]` instead.

**Breaking in v0.40.0 (agent mode only):** Agent-mode defaults changed. The sharpest edge: under `-o auto` (now the default), `result.records` may be a CSV or YAML **string** instead of an array — check `context.format` (`"csv"` / `"yaml"` / `"json"`) before parsing. Rows also lose constant columns and nulls by default (`--compact`); merge `result.constant` back to reconstruct full rows. Numbers are rounded (`--precision 4`) and timeseries summarised (`--series=summary`). `get` lists cap at 50 by default — check `context.has_more`, or pass `--limit 0`. To restore all previous agent output exactly: `-o json -M=all --series=full --precision 0 --compact=false --max-field-chars 0` for `query`, `--limit 0` for `get`. Also, `--dry-run` is now opt-in per command — commands that don't implement it reject the flag (exit 2); `delete` and `restore` now implement it properly, `exec` does not (except `exec api`). API failures now return exit 3 (`auth_required`), 4 (`not_found`), or 5 (`permission_denied`) instead of generic exit 1.

**v0.41.0 notes (no breaking changes):** Approximate results now surface warnings in `context.warnings` and as `Warning: Result is approximate: …` on stderr; `metadata.approximations` carries the structured list. `enable`/`disable`/`update`/`edit`/`apply` on AWS, Azure, and GCP monitoring configs now round-trip every unmodelled field — previously `logsConfiguration` and other unknown fields were silently dropped on every write, disabling GCP log ingestion without error. `--admin-access` now works correctly with OAuth login. `delete|describe|edit|history|restore document <slug-id>` resolve a non-UUID as a document ID first (previously only slug lookup was attempted). Agent detection is deterministic when multiple trigger environment variables are set.

**v0.42.0 notes (no breaking changes):** In agent mode a failed DQL query returns a rewritten version that runs, empty results carry `context.empty_reason` (e.g. `value_not_found`) and `context.window`, and duration columns are labelled as nanoseconds. `--jq` without `-o` now returns JSON instead of an auto-chosen CSV/YAML. `exec analyzer` output drops echoed input and nulls and summarizes series by default; tune with `--series` and `--precision` (default 4 digits). POST requests are no longer retried on 502/504/dropped connections.

**Breaking in v0.43.0 (`-o toon` only):** TOON array headers no longer carry the `[#N]` length marker. Do not parse the row count from the header; count rows or read `context.total`. New `dtctl usage` prints a local tally of DQL bytes scanned (today, 7d, 30d; `--all-contexts`; `usage reset`). It is off by default and enabled per context with `dtctl config set-context <name> --usage-tracking` (`--global` applies it to all contexts). Query text and credentials are never stored. Enabling it is the user's decision, not the agent's.

**v0.44.0 notes (no breaking changes):** `dtctl auth login` now requests `storage:profiles:read` (code-level profiling data; `readonly`, `readwrite-all`, `dangerously-unrestricted`) and `environment-api:dashboard-3rdgen-migration:execute` (classic-to-3rd-gen dashboard conversion; every safety level). Existing OAuth sessions need a fresh `dtctl auth login` to pick them up; platform tokens are unaffected. The migration endpoint only returns the converted dashboard, so storing it still needs document write scopes. The `* gcp *` preview commands now run the root pre-run checks, so `--dry-run` is rejected (exit 2) and `--jq` is normalised like the AWS commands.

**v0.45.0 notes (no breaking changes):** New `dtctl get actions [--name <text>] [--app <app-id>] [--filter '<filter>']` and `dtctl describe action <app-id>:<action-name>` list and inspect actions declared by installed apps (App Registry `/actions` API, early adopter). Both are development-tier and registered only when `DTCTL_DEVELOPMENT=actions` is set or `dtctl config set development.actions on` has been run; do not enable it unprompted. v0.44.1 and v0.45.0 are Go toolchain and dependency updates only.

**v0.46.0 notes (no breaking changes):** `dtctl exec function -f script.js --sdk-major-versions '{"@dynatrace-sdk/adhoc-utils":"1"}'` pins SDK package major versions for ad-hoc execution (inline JSON, `@file` or `@-`; requires `--code` or `-f`). `dtctl inventory --max-result-bytes N` caps each discovery probe's result size (`0` = platform default). `exec slo` now needs only `slo:slos:read`.

**v0.47.0 notes (no breaking changes):** New experimental `dtctl exec profiling hotspots|memory <PROCESS-xxx>` (see the verb table). `share` and `unshare` can open a document to the whole environment (`--environment link|public`). Help and shell completion no longer leak commands a profile masks.

**Breaking in v0.48.0:** The cleanup release, so most renamed flags and commands stop with exit 2 and an error naming the new spelling. Four changes run without an error: (1) `exec workflow` waits for the run to finish and exits with the run's result (`--no-wait` restores the old behavior; `--wait` is removed); (2) command-line mistakes exit 2 and exit 1 now means the command ran and failed; (3) `-o yaml` uses the JSON field names (`bucketName`, not `bucketname`; old YAML files still `apply`); (4) agent mode prints one JSON envelope on every command (use `--no-agent` for plain values). Renames: cloud flags are kebab-case (`--roleArn` becomes `--role-arn`, `--featureSets` becomes `--feature-sets`, `--clientSecret` becomes `--client-secret`, `--locationFiltering` becomes `--locations`); durations take units (`--timeout 5m`); `--filter foo` becomes `--search foo` on `get workflows|users|groups|hub-extensions`; `diff -o json-patch` becomes `diff --format json-patch`; `DTCTL_EXPERIMENTAL_ACCOUNT` and `_SERVE` become `DTCTL_DEVELOPMENT=account,serve`. Input is validated before the API call (unknown `--type`/`--state`/`--trigger` values list the valid ones; a filter or `--limit` combined with an ID is rejected). Logging in again keeps the context's safety level. `${VAR}` references stay references when `ctx`, `config set` or `auth login` rewrite the config. Profiles allow only what they list. New experimental `--admin-access` for workflows. Deprecated but working: `--name` as a selector on cloud monitoring commands (removal planned for v0.50.0) and `get trash --deleted-after|--deleted-before` (use `--deleted-since|--deleted-until`). Set `DTCTL_NO_DEPRECATED=1` to find deprecated usage in scripts.

**v0.49.0 notes:** Three changes run without an error: a cancelled query now fails instead of exiting 0; agent error codes follow the error's type rather than words in its message (a missing context is `context_error`, a client-side deadline is `timeout`, an extension 403 is `permission_denied` with exit 3); a config file that fails to load is never overwritten. New experimental `--admin-access` for settings (`get|describe|edit|delete settings` and `apply`; needs `settings:objects:admin`, which `readwrite-all` and `dangerously-unrestricted` logins now request). Markdown documents upload as written. `dtctl get runtime-type-definitions --package-name <pkg> --major-version <n>` prints the TypeScript `.d.ts` of an SDK package available to app functions. Each release also ships `dtctl-plugin.zip`, a Claude Code plugin bundling the binary and this skill.

Parquet output is self-describing: the full DQL type block (including null-only columns Grail omits) is written into the file footer under `dtctl.dql.types`. Readable via DuckDB's `parquet_kv_metadata()` for full schema recovery without re-querying.

Agent mode now defaults to `-o auto` encoding (flat uniform rows → CSV, nested documents → YAML; `context.format` names the choice). Pin `-o json` for structural parsing or to keep `result.records` as an array. Combine `--jq` to cut tokens further.

### Query results: branch on `result.kind`

In agent mode `dtctl query` defaults to `--spill=auto`: large results spill to a local file and return a summary instead of dumping rows into context. Never assume `result` is an array — branch on `result.kind`:

| `result.kind` | Meaning → action |
|---|---|
| `records` | rows inline under `result.records`; under `-o auto` this may be a CSV or YAML **string** — check `context.format` (`"csv"` / `"yaml"` / `"json"`) before parsing. `result.constant` holds all-constant columns removed by `--compact`; merge it back to reconstruct full rows. |
| `result-file` | spilled: manifest with `path`, `format`, `rows`, `bytes`, column stats, `sample_rows` → interrogate the file with `dtctl inspect <path>` (below), **don't re-query** |
| `summary-only` | rows couldn't be written — manifest minus `path` → use stats/sample, or follow the cause-aware `context.suggestions` (`--spill=never` + a bound, or `--spill-to <path>`) |

Treat an unknown `kind` as opaque and fall back to `context` (`decided`, `total`, `warnings`, `suggestions`). Sampled results put stats in a `sample_stats` block (`basis: "sample"`) — not population truth.

```bash
dtctl query "fetch logs | limit 1000000" --agent     # auto-spills if large
dtctl query "fetch logs" --spill=never               # force every row inline
dtctl query "fetch logs" --spill-to ./out.jsonl      # explicit path: jsonl|json|csv|parquet
dtctl query "fetch logs" --spill=auto --spill-threshold 100KB
```

Spilled results stream row-by-row to disk (peak RSS ~41 MB regardless of result size, down from ~1.8 GB in v0.40.0). Formats that still buffer the full result: `table`, `csv`, `parquet`, `yaml`, `toon`, `--jq`, `--typed`, and live-watch mode. `context.streamed: true` signals the streaming path; `context.measured_bytes` is absent when streaming.

Inline results are bounded by default too: strings are clipped to 500 chars (end in `…(+N chars)`; `--max-field-chars 0` for full values). `--max-output-tokens N` / `--max-output-bytes SIZE` returns only the rows that fit. When `context.truncated` is true the result is incomplete: `truncated_fields` lists clipped fields, and `returned` < `total` means rows were dropped — run `context.next` (a `dtctl inspect` command) to continue without re-querying. An empty result reports a diagnosis in `context.empty_reason`: `field_not_in_sample` (a filtered or grouped field doesn't occur in the data) or `metric_not_in_window` (the metric key has no data in the window).

### Inspect a spilled file (no Grail re-query)

`dtctl inspect <file>` reads the rows the summary left out — bounded, streaming, agent-context-friendly — so you never re-run the Grail scan. Pick exactly one primitive per call:

```bash
dtctl inspect <path> --head 20                          # first N rows (the manifest never carried rows)
dtctl inspect <path> --tail 10                          # last N rows
dtctl inspect <path> --page --offset 1000 --limit 50    # a window deep in the result (file order)
dtctl inspect <path> --head 20 --fields timestamp,content  # project columns (composable)
dtctl inspect <path> --jq 'select(.status == 500)' --head 20  # first 20 matches from a full-file filter
dtctl inspect <path> --sample 20                        # random N-row sample — for profiling, not sequential reading
dtctl inspect <path> --schema                           # re-derive columns + types + null counts
dtctl inspect <path> --stats                            # re-derive the per-column profile (or --stats=col,col)
dtctl inspect --list                                    # lost the path? enumerate spilled files in this context
```

`inspect --jq` is a streaming, per-record jq filter over the whole file. It composes with one row window (`--head`/`--tail`/`--page`) and `--fields`, but not with `--schema`, `--stats`, or `--sample`; its program must emit objects. `inspect` is not a query engine — there is no SQL or `GROUP BY`. For aggregates, push the work back into DQL (`… | summarize …`); for complex local analysis, hand the file to your preferred local analytics tooling. An oversized result re-spills to a new file rather than flooding context, and `inspect` refuses files from another context/tenant.

## Log pattern analysis (token-frugal)

For free-text log triage, don't dump raw `content` — extract the taxonomy server-side, then drill:
1. `dtctl exec analyzer dt.statistics.clustering.LogPatternExtractor --input '{"logQuery":"<DQL>","numberOfExamples":2}'` → DPL templates + match counts. `logQuery` is a **plain DQL string** (not an object) yielding `timestamp`+`content`. Projects well with `--jq` to `{patternExpression, numberOfMatches}`.
2. Lift a `patternExpression` verbatim into `parse content, "..."` (rename captures `f_1`→meaningful), then `summarize … by:{field}` to extract/count at row scale. Unmatched lines yield null captures.
3. Need raw rows? Drill with `fetch … --agent` and let it spill (above), then read them with `dtctl inspect <path> --head/--page` (above).

## Apply & templates

`dtctl apply` creates when no ID is known and updates when the file contains an `id`; as of v0.39.0, `--dry-run` resolves create-vs-update through the same lookup as a real apply (a 404 on lookup is the only thing that means create). `--dry-run` is opt-in per command: `delete` and `restore` implement it (resolve target, print what they would do, no mutating request); `apply` does not implement dry-run itself, so use `dtctl diff -f <file>` to preview; `exec` has no dry-run except `exec api`. Passing `--dry-run` to a command that doesn't support it is a usage error (exit 2). Exception: `apply` for the `settings` resource type does implement `--dry-run` and reports `created` when the settings object does not yet exist. On the first apply, use `--write-id` to stamp the generated ID into the source file; use `--id <existing-id>` to target a known resource or recover a first apply that omitted `--write-id`. When creating without `--write-id`, dtctl prints a stderr hint suggesting how to make future runs update instead of create. Use `--type <type>` to force a file to be applied as a specific custom document type, bypassing content detection. Key order in JSON and YAML is preserved through `apply`, `create` and `edit` (v0.48.0). YAML/DQL files support Go templates filled via `--set`:

```yaml
title: "{{.environment}} Deployment"
cron: "{{.schedule | default "0 0 * * *"}}"
```
`dtctl apply -f file.yaml --set environment=prod --set schedule="0 6 * * *"`

For custom document types, prefer `dtctl update document -f <file> [--type <type>] [--id <id>] [--create-snapshot]` over `apply` when updating an existing document: it fails instead of silently creating when the target ID is missing, so a typo in the ID never spawns a stray document. `--create-snapshot` is opt-in (a plain update still overwrites content in place). Use `--label key=value` (repeatable) on `create document` or via `apply` to set document labels. Since v0.49.0 `create document`, `update document` and `apply` upload a `.md` file as markdown (`Content-Type: text/markdown`), named after the first `# heading` unless `--name` is given; updating a non-markdown document from a `.md` file is refused.

A variable with no `--set` and no `default` is an error, and so is a `--set` the template does not use.

## Live Debugger

Breakpoints require OAuth authentication. Scope workspace filters carefully because changing them re-scopes all existing breakpoints in that workspace.

```bash
dtctl create breakpoint com/example/Service.java:42 --filters k8s.namespace.name:prod
dtctl get breakpoints                                    # includes LOG MESSAGE column
dtctl describe breakpoint <id>                           # shows condition and log message
dtctl update breakpoint <id> --condition "userId != null"
dtctl update breakpoint <id> --log-message "{frame.line}: {x}"  # {variable} placeholders; backend prefixes stripped in display
dtctl get snapshots <breakpoint>                         # by filename:line or stable rule ID; no immutableId lookup needed
dtctl query "fetch application.snapshots | limit 10" --decode-snapshots=simplified
dtctl delete breakpoint <id>
```

`dtctl get snapshots` supports `--decode-snapshots`, `-o json/yaml`, timeframe flags, and `--max-result-records`.

## Dashboards

Create/update: `dtctl apply -f dashboard.yaml`. Export for reference: `dtctl get dashboard <id> -o yaml --plain`. Full schema + visualizationSettings: [references/resources/dashboards.md](references/resources/dashboards.md).

```yaml
name: "Dashboard Name"
type: dashboard
content:
  settings:
    defaultTimeframe: { enabled: true, value: { from: now()-2h, to: now() } }
  layouts:
    "1": { x: 0, "y": 0, w: 12, h: 6 }    # 24-col grid (full=24); quote "y" (YAML bool)
  tiles:
    "1":
      title: "Tile"
      type: data                          # data | markdown
      query: "fetch logs | limit 10"
      visualization: lineChart            # singleValue|lineChart|areaChart|barChart|pieChart|table|honeycomb|scatterplot
      davis: { enabled: false, davisVisualization: { isAvailable: true } }
```

Gotchas: set `davis.enabled: false` on data tiles; `makeTimeseries` for log/span series, `timeseries` for metrics; `id` present → update, absent → create; the `version` warning on create is benign.

## Permissions & safety

- Verify before mutating: append `--check-scopes` to the exact command. It prints the required vs. granted token scopes and exits without running it: `ok`, `insufficient_scope` (exit 5), or `unknown` when dtctl can't verify: the token's scopes aren't readable (API/platform token, no context), or the command's scopes depend on its input (`apply`; `exec api` when the environment's API spec gives no scope for the path). Then preview with `--dry-run` where the command's `--help` lists it, or have the API validate a settings object without saving: `dtctl create settings -f <file> --schema <id> --scope <scope> --validate-only`. None of these applies the safety level. Scopes: [TOKEN_SCOPES.md](https://github.com/Dynatrace/dtctl/blob/main/docs/TOKEN_SCOPES.md).
- Preflight scopes before a mutating command instead of discovering a gap via a mid-task 403: `dtctl <verb> <resource> --check-scopes` (doesn't execute) and `dtctl commands "<verb> <resource>" --required-scopes` (least-privilege scope union for a command). In agent mode, mutating commands auto-preflight and return a structured `insufficient_scope` envelope instead of a raw 403.
- `--admin-access` (experimental) reads and changes workflows (v0.48.0, needs `automation:workflows:admin`) and settings objects (v0.49.0, needs `settings:objects:admin`) owned by other users. It widens what the agent can touch, so use it only when the user asks.
- Logging in again keeps a context's safety level (v0.48.0); pass `--safety-level` to change it.
- Restrict the exposed command surface itself with a command profile (`--profile query` on a context, or `DTCTL_PROFILE=query`), useful when embedding dtctl for a narrowly-scoped agent. See [references/config-management.md](references/config-management.md).
- Destructive ops may be blocked by safety level — switch with `dtctl config use-context <name>`, or raise the level when creating the context.
- Prefer `get`/`describe` first; `--mine` scopes to resources you own; `--plain` for all machine consumption.

## Credentials & teardown

Credentials are dtctl's business: read and remove them only through dtctl.

```bash
dtctl config delete-context <name> --delete-credentials  # context + its credential
dtctl config delete-credentials <token-ref>              # credential alone (shared, or context already gone)
dtctl auth status --plain                                # presence check — never prints the token
```

**Never invoke OS keychain tooling** — `security` (macOS), `secret-tool`
(Linux), `cmdkey` (Windows) — for any purpose, cleanup included. Their delete
verbs miss most of what a credential occupies; their read verbs print secrets,
and `security dump-keychain` covers *every* keychain on the machine, not just
dtctl's. **Never verify a deletion by reading the secret back** — a teardown
step that prints a token has leaked exactly what it was told to destroy.

## More

[troubleshooting](references/troubleshooting.md) · [multi-tenant config](references/config-management.md) · [DQL](references/DQL-reference.md) · [notebooks](references/resources/notebooks.md) · [extensions](references/resources/extensions.md) · `dtctl --help`, `dtctl <command> --help`
