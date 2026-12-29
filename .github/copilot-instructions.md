# Dynatrace AI Workspace — Session Briefing

## Environment

|                |                 |
| -------------- | --------------- |
| **MCP server** | `dynatrace-mcp` |

## Global Rule

- Start incident, error, and known-problem investigations with Davis Problems to establish the affected entities and timeframe.
- Never query logs or spans without both an entity scope and a bounded timeframe. Unbounded high-volume searches can hit Dynatrace's 500GB scan limit.
- Bounded metric, inventory, known-entity, deployment-comparison, and document queries do not require a Davis Problem.
- Verify proposed DQL with `dtctl verify query '<dql>'` before executing against Grail — whether via MCP or `dtctl query` directly. It catches parse errors locally without consuming scan budget.
- Never ask for, accept, or repeat a Platform Token or other credential in chat. Credentials come from `DT_ENVIRONMENT` and `DT_PLATFORM_TOKEN` in the environment or from `bash setup.sh`. If the MCP server fails with `INVALID_CONFIG` or a `401`, tell the user to run `bash setup.sh` or set the variables in their own shell.
- dtctl authentication is separate from the MCP Platform Token and `setup.sh` does not perform it. If `dtctl auth whoami` fails, tell the user to run `dtctl auth login`. Do not skip the `dtctl verify query` step because dtctl is unauthenticated: stop and ask the user to authenticate first, or ask whether to run the query unverified.

Consult [docs/CHEATSHEET.md](../docs/CHEATSHEET.md) first for workflow selection and operational guardrails before choosing a prompt, skill, or writing any DQL.

## Tool Priority

**Default to MCP tools and the relevant `dt-*` domain skill** for telemetry reads, problem and RCA analysis, log and trace exploration, supported document lookups, security findings, and cost analysis. Skills load automatically based on relevance — no manual selection needed.

Use the `dtctl` skill for:

- Resource lifecycle: `apply`, `delete`, `share`, `unshare`, `history`, `restore`
- Notebook and dashboard creation or updates; load `dt-app-notebooks` or `dt-app-dashboards` for structure, then deploy with `dtctl apply`
- Workflow execution (`dtctl exec workflow`)
  - Use structured input with `--input '{"key":"value"}'`
  - `--params key=value` is deprecated and no longer carries workflow input
  - The command waits for the run and exits with its result; add `--no-wait` to return immediately (dtctl v0.48.0+)
- Settings discovery and validated mutation (`--validate-only` before create/edit/delete)
- Bulk or scripted operations and CI/CD-style automation
- Validating DQL syntax before execution (`dtctl verify query`)
- Resources and operations MCP does not expose: SLO definitions and evaluation (`get slos`, `exec slo`), anomaly detectors, lookup tables, segments, EdgeConnect, extensions and Hub extensions, Davis analyzers (`exec analyzer`, `verify analyzer`), Live Debugger breakpoints, code-level profiling (`exec profiling`, experimental), and the governed API passthrough (`get apis`, `describe api`, `exec api`)
- Previewing local file changes before apply (`dtctl diff -f <file>`)
- Tasks not exposed via MCP, or when the user explicitly asks for the CLI

When both paths can satisfy a request, prefer MCP.

**Never substitute one resource type for another to fit an available tool.** The current MCP server does not create notebooks, dashboards, workflows, or settings. Route those lifecycle operations to `dtctl` and use the relevant domain skill for structure and intent.

**Treat MCP `401` and `403` responses as authorization failures, never as evidence that no telemetry exists.** Identify the failed capability and missing Platform Token scope, distinguish identity IAM or Grail policy restrictions, and continue only with authorized capabilities. Use [docs/PERMISSIONS.md](../docs/PERMISSIONS.md) as the authoritative permission reference.

## Prompts

Type `/` to run these slash commands:

| Prompt | When to use | Required skills | Scope rule | Stop when |
| --- | --- | --- | --- | --- |
| `/health-check` | Routine service health — metrics, problems, deployments, vulnerabilities | `dt-obs-services`, `dt-obs-problems`, `dt-obs-tracing`, `dt-sec-insights`, `dt-dql-essentials` | Span queries scoped to confirmed service and health window; no broad log search | Metrics and problems show no actionable signal — return summary without escalating to trace analysis |
| `/daily-standup` | Morning report across services — today vs yesterday comparison | `dt-obs-services`, `dt-obs-problems`, `dt-dql-essentials` | Queries limited to confirmed services and comparison windows; no logs or spans unless an issue supplies entity and incident window | Metric changed — report comparison and recommend an investigation prompt; do not drill into traces or logs |
| `/investigate-error` | Error-focused investigation from a service name | `dt-obs-problems`, `dt-obs-logs`, `dt-obs-tracing`, `dt-dql-essentials` | Every log and span query must use the selected problem's entities and timeframe; narrow on scan-limit signals | No relevant problem establishes safe scope — ask for entity and bounded timeframe rather than broad error search |
| `/troubleshoot-problem` | Deep 7-step investigation into a specific Dynatrace problem | `dt-obs-problems`, `dt-obs-logs`, `dt-obs-tracing`, `dt-dql-essentials` | Logs and traces scoped to affected entities from 5 min before problem start through 5 min after end; narrow on scan-limit signals | No problem can be confirmed — stop without broad log queries and request a tighter scope |
| `/incident-response` | Full triage of all active problems during a live incident | `dt-obs-problems`, `dt-obs-logs`, `dt-obs-tracing`, `dt-obs-frontends`, `dt-dql-essentials` | Derive entity IDs and time windows from each selected problem; add only a small correlation buffer before querying logs or spans | Evidence channel is unauthorized or cannot be scoped — skip it; do not lower incident severity on auth failure |
| `/performance-regression` | Before vs after deployment comparison with rollback/hotfix recommendation | `dt-obs-services`, `dt-obs-tracing`, `dt-obs-problems`, `dt-dql-essentials` | All metrics and spans scoped to confirmed service and comparison windows; endpoint analysis only after a documented regression threshold is exceeded | No regression threshold exceeded — return the metric comparison without fetching traces |

The prompts are exact upstream files written for Copilot's agents. In a client without those agents, read "Root Cause Agent" or `root_cause_agent` as the Dynatrace MCP problem tools and "Data Analysis Agent" as the MCP DQL tools (`execute-dql`). The Global Rule still applies: verify every DQL statement with `dtctl verify query` before running it.

## Skills

Domain knowledge skills are installed in `.agents/skills/`. They load automatically when relevant — no manual loading required.

| Skill                         | What It Covers                                                                       |
| ----------------------------- | ------------------------------------------------------------------------------------ |
| `dt-dql-essentials`           | DQL syntax, common pitfalls, query patterns — load before any DQL                    |
| `dt-obs-problems`             | Davis Problems, root cause analysis, impact assessment                               |
| `dt-obs-logs`                 | Log queries, filtering, pattern analysis, error classification                       |
| `dt-obs-tracing`              | Distributed traces, spans, failure detection, log correlation                        |
| `dt-obs-services`             | RED metrics, SLA tracking, messaging, FaaS, outbound database queries, runtime monitoring (Java, .NET, Node.js, Python, PHP, Go) |
| `dt-obs-hosts`                | Host and process metrics, CPU, memory, disk, containers                              |
| `dt-obs-kubernetes`           | Pods, workloads, nodes, labels, ingress, PVCs                                        |
| `dt-obs-aws`                  | EC2, RDS, Lambda, ECS/EKS, VPC, cost optimization — **full feature parity with Azure/GCP** |
| `dt-obs-azure`                | Azure VMs, AKS, SQL, storage, networking, serverless, cost optimization              |
| `dt-obs-gcp`                  | Compute Engine, GKE, Cloud Run, Pub/Sub, VPC, IAM, resource management               |
| `dt-obs-network-devices`      | SNMP-monitored network devices (switches, routers, firewalls, load balancers) — Smartscape topology, device/interface metrics, SNMP trap and syslog analysis |
| `dt-obs-network-flows`        | Network flow analysis across OneAgent flows, NetFlow/IPFIX/sFlow, and cloud VPC flow logs — top talkers, communication dependencies, connection health |
| `dt-obs-frontends`            | RUM, Web Vitals, user sessions, mobile crashes, Session Replay, symbol files          |
| `dt-obs-predictive-analytics` | Forecasting, trend detection, anomaly identification, capacity planning              |
| `dt-obs-genai`                | LLM/GenAI observability — golden signals, token/cost analytics, agent signals, conversation analytics, guardrails, evaluations |
| `dt-obs-log-semantic-mapping` | Suggest and validate semantic dictionary mappings for audit log integrations         |
| `dt-sec-insights`             | Security events — vulnerabilities (RVA/RAP), MITRE ATT&CK detections, posture (KSPM/CSPM/VSPM) |
| `dt-sec-semantic-mapping`     | Suggest and validate semantic dictionary mappings for new security integrations      |
| `dt-sec-contextualization`    | Resolve security signals/IoC matches to runtime entities across topology levels     |
| `dt-sec-ioc-hunting`          | Hunt threat-intel indicators of compromise across logs and spans with a threat-exposure score |
| `dt-obs-compliance-assistant` | EU DORA compliance posture — compliance score, CIF health, incident lifecycle, and ICT risk inputs (vulnerabilities, misconfigurations) |
| `dt-setup-android`            | Instrument Android projects with the Dynatrace Mobile Agent                          |
| `dt-setup-flutter`            | Integrate the Dynatrace Flutter Plugin                                               |
| `dt-setup-ios`                | Set up the Dynatrace iOS SDK via Swift Package Manager                              |
| `dt-setup-react-native`       | Integrate the Dynatrace React Native Plugin (bare RN and Expo)                       |
| `dt-setup-openinference-migration` | Migrate from Traceloop/OpenLLMetry to OpenInference with OTel GenAI semconv enabled |
| `dt-setup-genai`              | Instrument Python/TypeScript GenAI apps to emit OTel gen_ai.* spans (detect, instrument, enrich, validate) |
| `dt-setup-oneagent`           | Reference knowledge for installing/uninstalling OneAgent across VM, Kubernetes, AWS Lambda, Windows, EC2-over-SSH, and Azure |
| `dt-app-dashboards`           | Dashboard JSON creation and modification                                             |
| `dt-app-notebooks`            | Notebook creation and analytics workflows                                            |
| `dt-obs-analytics`            | Analyze dashboards/notebooks with Davis analyzers (anomaly detection, novelty, correlation) |
| `dt-obs-ext-monitors`         | Ingest 3rd-party test/monitor results into Grail via the platform events ingest API  |
| `dt-obs-extensions`           | Extension monitoring configuration status, error codes, and troubleshooting |
| `dt-extension-plan`           | Research a technology and write the plan for an Extensions 2.0 extension             |
| `dt-extension-development`    | Build, sign, deploy, and verify an Extensions 2.0 extension from a plan              |
| `dt-migration`                | Classic entity DQL → Smartscape migration                                            |
| `dt-upgrade`                  | Classic/2nd-gen to 3rd-gen upgrade: readiness, migration actions, cloud integration cutover |
| `dt-alerting`                 | Anomaly detector setup, alert event history, problem denoising, workflow notifications |
| `dt-js-runtime`               | Dynatrace server-side JS runtime — function contract, SDK catalog, fetch, limits     |
| `dt-platform-costs`           | DPS billing/usage analysis — cost breakdown, spend ranking, chargeback, drill-down    |
| `dtctl`                       | CLI commands for managing Dynatrace resources (version pinned in `setup.sh`)         |
