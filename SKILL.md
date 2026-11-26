---
name: cass
description: "Coding Agent Session Search - unified CLI/TUI to index and search local coding agent history from Claude Code, Codex, Gemini, Cursor, Aider, ChatGPT, Pi-Agent, Factory, and more. Purpose-built for AI agent consumption with robot mode."
---

# CASS - Coding Agent Session Search

Unified, high-performance CLI/TUI to index and search your local coding agent history. Aggregates sessions from **34 agents** (0.11.0), including Codex, Claude Code, Gemini CLI, Cline, OpenCode, Amp, Cursor, ChatGPT, Aider, Pi-Agent, Factory (Droid), OpenHands, Antigravity, Grok Build, Devin, Goose, Kiro, Muse, Shelley, Codebuff, and Continue.

> This file is a snapshot. `cass` documents itself at runtime and that is always
> authoritative: `cass triage --json`, `cass capabilities --json`,
> `cass robot-docs guide`. When this file and the binary disagree, believe the binary.

## CRITICAL: Robot Mode Required for AI Agents

**NEVER run bare `cass`** - it launches an interactive TUI that blocks your session!

```bash
# WRONG - blocks terminal
cass

# CORRECT - JSON output for agents
cass search "query" --robot
cass search "query" --json  # alias
```

**Always use `--robot` or `--json` flags for machine-readable output.**

---

## Quick Reference for AI Agents

### Bounded History Retrieval

For a quick project-history question, start with one scoped query. The flag set
below was verified on cass 0.9.0 and is unchanged through 0.11.0; check `cass --version` and `cass search --help`
once per installed version. If `--no-maintenance` is unsupported, stop and report
the version mismatch; silently removing it permits maintenance.

```bash
# Specific terms, one workspace, recent history, small cited result set
cass search "performance regression" --workspace /path/to/project --days 7 \
  --mode lexical --no-maintenance --robot --robot-meta --fields minimal \
  --limit 5 --max-tokens 2000 --timeout 2000

# Expand only a useful hit: pass its source_path and its line_number UNCHANGED
# as --message-index (plus conversation_id when present)
cass view /path/to/session.jsonl --message-index 42 --conversation-id 1234 \
  -C 3 --json --timeout 2000
```

**Since 0.9.0 a hit's `line_number` is a canonical message ordinal, not a file
line.** Follow hits with `--message-index`; `-n`/`--line` now means a physical
JSONL file line only and will point at the wrong record if you feed it a hit.

`--timeout` is in milliseconds; `--max-tokens` is an approximate output budget,
not a CPU or memory limit. Apply a caller-side wall-clock deadline as well (for
example, GNU `timeout 10s` before the command). Exit 124 from that wrapper is an
incomplete attempt; its interrupted stdout may not be valid JSON. In JSON search
output, inspect `budget.timed_out` even after exit 0: empty timed-out hits do not
prove that no history exists.

`view -C 3` limits surrounding lines, not bytes or tokens; a single JSONL record
can be large. Check its output size before adding excerpts to a prompt.

Hybrid remains the product default. Explicit lexical mode keeps this workflow
out of semantic inference; `--no-maintenance` prevents index repair, catch-up,
and daemon auto-spawn. If it returns `maintenance-required`, report that blocker
and stop this retrieval attempt. Do not turn a summary request into an index,
repair, model-install, wildcard-aggregate, or repeated health/status workflow.
Use readiness commands when diagnosing readiness; review their proposed actions
before starting a separate mutating task. Broaden dates or terms deliberately
after a completed query; choose semantic/hybrid only when conceptual retrieval
is needed and its cost is acceptable. Preserve source/line citations in summaries.

### Pre-Flight Check

`cass triage --json` is the safest first command from zero context. It reports
readiness and hands back a `next_command` you can execute verbatim, plus
`recommended_commands[]` with a `safety` label and a `success_signal` for each.

```bash
# One-shot triage: readiness + next_command + workflows + schema pointers
cass triage --json

# Narrower surfaces
cass health          # exit 0=healthy, 1=unhealthy, <50ms
cass status --json   # index freshness, db stats, recommended action

# If the index is missing or stale
cass index --full --json --no-progress-events
```

`cass --json` and `cass --robot` with no subcommand also resolve to triage.

### Essential Commands

```bash
# Cited evidence bundle for an agent handoff (answer pack)
cass pack "why did auth fail" --json --max-evidence 3

# Find the current session for this workspace
cass sessions --current --json

# List recent sessions for a specific project
cass sessions --workspace "$(pwd)" --json --limit 5

# Common agent flow: find current session, then export it
cass export-html "$(cass sessions --current --json | jq -r '.sessions[0].path')" --json

# Search with JSON output
cass search "authentication error" --robot --limit 5

# Search with metadata (elapsed_ms, cache stats, freshness)
cass search "error" --robot --robot-meta

# Minimal payload (source_path, line_number, agent, source_id, conversation_id)
cass search "bug" --robot --fields minimal

# View a search hit (pass line_number unchanged as --message-index)
cass view /path/to/session.jsonl --message-index 42 --json

# Expand messages around a search hit
cass expand /path/to/session.jsonl --message-index 42 -C 5 --json

# Capabilities discovery
cass capabilities --json

# Full API schema
cass introspect --json

# LLM-optimized documentation
cass robot-docs guide
cass robot-docs commands
cass robot-docs schemas
cass robot-docs examples
cass robot-docs exit-codes
```

---

## Why Use CASS

### Cross-Agent Knowledge Transfer

Your coding agents create scattered knowledge:
- Claude Code sessions in `~/.claude/projects`
- Codex sessions in `~/.codex/sessions`
- Cursor state in SQLite databases
- Aider history in markdown files

CASS **unifies all of this** into a single searchable index. When you're stuck on a problem, search across ALL your past agent sessions to find relevant solutions.

### Use Cases

```bash
# "I solved this before..."
cass search "TypeError: Cannot read property" --robot --days 30

# Cross-agent learning (what has ANY agent said about X?)
cass search "authentication" --robot --workspace /path/to/project

# Agent-to-agent handoff
cass search "database migration" --robot --fields summary

# Daily review
cass timeline --today --json
```

---

## Command Reference

### Indexing

```bash
# Full rebuild of DB and search index
cass index --full

# Incremental update (since last scan)
cass index

# Watch mode: auto-reindex on file changes
cass index --watch

# Force rebuild even if schema unchanged
cass index --full --force-rebuild

# Safe retries with idempotency key (24h TTL)
cass index --full --idempotency-key "build-$(date +%Y%m%d)"

# JSON output with stats
cass index --full --json

# Low-priority background run (nice 15 / ionice idle), as used by auto-refresh
cass index --background --json

# Semantic vectors (+ optional HNSW for --approximate queries)
cass index --semantic --build-hnsw --json

# Reclaim merge-retired lexical segment files (no rescan) and exit
cass index --gc --json

# Idempotent lexical reconcile of ONE conversation (partial-prefix recovery)
cass index --reconcile-conversation 1234 --json

# 0.11.0+: single-core, low-memory lexical rebuild for a wedged or
# memory-starved archive (explicit CASS_TANTIVY_REBUILD_* values still win)
cass index --full --rebuild-profile bounded --json
```

`cass index --json` echoes the preset under `rebuild_profile` (each knob with its
source, `profile` or `env`). A source cass cannot read is listed under
`indexing_stats.connector_diagnostics` (`unsupported-store-format`,
`unreadable-source`) instead of looking empty.

### Search

```bash
# Basic search (JSON output required for agents!)
cass search "query" --robot

# With filters
cass search "error" --robot --agent claude --days 7
cass search "bug" --robot --workspace /path/to/project
cass search "panic" --robot --today

# Time filters
cass search "auth" --robot --since 2024-01-01 --until 2024-01-31
cass search "test" --robot --yesterday
cass search "fix" --robot --week

# Wildcards
cass search "auth*" --robot          # prefix: authentication, authorize
cass search "*tion" --robot          # suffix: authentication, exception
cass search "*config*" --robot       # substring: misconfigured

# Token budget management (critical for LLMs!)
cass search "error" --robot --fields minimal              # path, line, agent, source_id, conversation_id
cass search "error" --robot --fields summary              # adds title, score
cass search "error" --robot --max-content-length 500      # truncate fields
cass search "error" --robot --max-tokens 2000             # soft budget (~4 chars/token)
cass search "error" --robot --limit 5                     # cap results

# Pagination (cursor-based)
cass search "TODO" --robot --robot-meta --limit 20
# Use _meta.next_cursor from response:
cass search "TODO" --robot --robot-meta --limit 20 --cursor "eyJ..."

# Match highlighting
cass search "authentication error" --robot --highlight

# Query analysis/debugging
cass search "auth*" --robot --explain    # parsed query, cost estimates
cass search "auth error" --robot --dry-run  # validate without executing

# Aggregations (server-side counts)
cass search "error" --robot --aggregate agent,workspace,date

# Request correlation
cass search "bug" --robot --request-id "req-12345"

# Source filtering (for multi-machine setups)
cass search "auth" --robot --source laptop
cass search "error" --robot --source remote

# Traceability (for debugging agent pipelines)
cass search "error" --robot --trace-file /tmp/cass-trace.json

# Freshness control
cass search "bug" --robot --refresh           # incremental index first (alias --catch-up)
cass search "bug" --robot --no-maintenance    # strict read-only: no repair, catch-up, daemon spawn

# Semantic options
cass search "login flow" --robot --mode semantic --approximate   # HNSW (needs --build-hnsw)
```

### Session Analysis

```bash
# Export conversation to markdown/HTML/JSON
cass export /path/to/session.jsonl --format markdown -o conversation.md
cass export /path/to/session.jsonl --format html -o conversation.html
cass export /path/to/session.jsonl --format json --include-tools
# 0.11.0+: export / export-html redact recognized credentials by default (policy
# reported on stderr; export-html JSON gains a `privacy` object).
# --include-secrets keeps them and marks the output sensitive.

# Expand context around a search hit (5 messages before and after)
cass expand /path/to/session.jsonl --message-index 42 -C 5 --json
cass expand /path/to/session.jsonl --message-index 42 --conversation-id 1234 --json

# View a search hit, or a physical JSONL file line with -n
cass view /path/to/session.jsonl --message-index 42 --json
cass view /path/to/session.jsonl -n 42 --json     # raw file line, NOT a hit

# Activity timeline (no --days flag; use --since). Since 0.11.0 timeline and
# sessions accept the same time forms as search (see Flexible Time Input);
# before that, an unrecognized value silently fell back to 7 days.
cass timeline --today --json --group-by hour
cass timeline --since 7d --json --agent claude
cass timeline --since -24h --until today --json

# Find related sessions for a file
cass context /path/to/source.ts --json
```

### Status & Diagnostics

```bash
# Readiness diagnosis, when needed; not a prerequisite for every query
cass health --json
cass health --json --binary-only   # exit code reflects only the executable; readiness still reported
cass selftest --json               # verify the binary without touching the archive

# Full status snapshot
cass status --json
cass state --json  # alias
# 0.11.0+: status/health report `pending.lexical_replay` (true = a watcher still
# owes ingestion/publication; the lexical index is then `stale` with a reason)

# Statistics
cass stats --json
cass stats --by-source  # for multi-machine

# One-shot triage: readiness + next_command + accepted recoveries
cass triage --json

# Diagnose install/asset problems. Read-only without --fix; with --fix it applies
# only repairs whose dry-run plans are proven safe. Quarantined assets are never
# deleted silently.
cass doctor --json
cass doctor --json --fix

# Full diagnostics + quarantine inventory
cass diag --verbose
cass diag --json --quarantine

# On-disk footprint by component (DB, WAL, lexical index, raw mirror, semantic, quarantine)
cass storage --json

# Redacted, share-safe support/recovery evidence bundle
cass support-bundle --json
```

---

## Swarm Operations (Read-Only)

`cass swarm` is a **read-only** coordination surface over Beads, Agent Mail, git,
build state, and cass evidence. Nothing here mutates, claims, or reserves — the
work packet is explicitly advisory. It appears in the binary's own
`--robot-help` quickstart, so agents are expected to use it.

```bash
cass swarm status --json            # Beads/Agent Mail/git/build/cass snapshot
cass swarm work-packet --json       # Advisory claim packet; does NOT claim or reserve
cass swarm dependency-drift --json  # Pinned sibling pin/drift sentinel
cass swarm lint --json              # Coordination hygiene, no mutation
cass swarm privacy-preview --json   # Exposure preview before index/export/support capture
cass swarm context-pack --json      # Smallest useful bead-scoped pack under a token budget
cass swarm dashboard --json         # Operations dashboard model (--html: offline report to stdout)
```

Full subcommand set: `status`, `work-packet`, `lint`, `evidence`, `proof-debt`,
`failure-patterns`, `dependency-drift`, `resource-plan`, `privacy-preview`,
`context-pack`, `workflow-analytics`, `replay-fixture`, `macros`,
`repro-capsule`, `dashboard`.

---

## Guided Operations

`cass guide` is an intent-to-command planner and gated runner. It maps an operator
intent to an exact safe command plan — steps, prerequisites, proof gates,
forbidden shortcuts, cost/risk, privacy notes, stop conditions. **Dry-run is the
default** and fully read-only; it never launches a bare TUI.

```bash
cass guide --json                       # list known intents
cass guide investigate-search-miss --json
cass guide rebuild index --json         # multiple words are joined
cass guide fix-ci --fixture facts.json --json   # deterministic preflight facts
```

`--apply` (alias `--run`) enters gated apply mode: read-only proof adapters run
automatically, but **every mutating step needs its own `--confirm-step N`**
(confirmation never carries across steps). Further gates: `--confirm-fact`,
`--accept-privacy-tier redacted|sensitive`, `--accept-cost-risk medium|high`,
`--allow-rch`, `--confirm-stop-conditions-clear`. Macro strings are never passed
to a shell. Agents should stay in dry-run unless the operator asked for the change.
Since 0.11.0 `repair-assets --apply` really rebuilds the lexical index and
`onboard-source --apply` really runs an incremental index (0.10.0 only reported
those steps), so an applied plan may already have changed the archive when a
later step fails.

| Intent | Purpose |
|--------|---------|
| `investigate-search-miss` | Diagnose a search returning no hits |
| `fix-ci` | Find the first failing gate, reproduce, minimal fix |
| `prepare-release` | Verification gauntlet, channel verify, changelog/tag plan |
| `repair-assets` | Classify stale/corrupt derived assets, rebuild only the stale |
| `onboard-source` | Privacy preview, dry-sync a new source, then index |
| `export-session` | Exposure preview, key/recipient policy, redacted encrypted export |
| `support-capsule` | Exposure preview, redacted evidence, share-safe capsule |

Response schema is `cass.guide.plan.v1`.

---

## Onboarding & Lessons

```bash
# First-run source onboarding + readiness wizard (read-only, never a bare TUI)
cass onboarding --json

# Durable lessons mined from local evidence (commits, beads, proofs)
cass lessons list --json
cass lessons search "semantic backfill" --json
cass lessons view <lesson-id> --json
```

---

## Archive Maintenance

All of these default to **dry-run**; `--apply` commits.

```bash
# Collapse pre-existing duplicate conversation rows (external_id twins)
cass dedup --json            # dry-run
cass dedup --json --apply

# Prune an indexed subset by source-path glob, then rebuild derived assets
cass forget --source-glob "**/subagents/*.jsonl" --json            # dry-run
cass forget --source-glob "**/subagents/*.jsonl" --json --apply
```

The forget dry-run returns `{schema_version, pattern, dry_run,
conversations_matched, messages_matched, conversations_deleted,
sample_source_paths, applied, db_path}`, plus `sample_sessions` since 0.11.0 (up
to 20 session identities with workspace and last-message time). If the follow-up
lexical rebuild fails, forget exits 5 with `err.kind="lexical-rebuild"`; since
0.11.0 retrying the same `forget --apply` finishes the pending rebuild even when
the selector now matches nothing. `forget` and `upgrade` only run when spelled
exactly; typo correction never reroutes into them.

**0.11.0 selectors and exclusions** (archive schema 23 adds a
`forgotten_conversations` table):

```bash
# Selectors combine with AND; still dry-run by default
cass forget --source-glob "**/scratch/**" --workspace-glob "/work/scratch/**" --older-than 90d --json

# What is currently excluded? (read-only; cannot be combined with --apply)
cass forget --list --json
cass forget --list --agent opencode --json

# Release an exclusion: preview, apply, then a plain `cass index` restores it
cass forget --reinclude --source-path /exact/stored/path.jsonl --json
cass forget --reinclude --source-path /exact/stored/path.jsonl --json --apply
cass index --json
```

- **Retention policy:** a forgotten session in a *shared* store (one file or DB
  holding many sessions) stays forgotten permanently — edits, appends and
  `cass index --full` do not bring it back; only `--reinclude` does. An ordinary
  single-session file is re-included when its size/mtime changes.
- `--list` / `--reinclude` take identity selectors: `--source-glob` or
  `--source-path` (exact, no glob), `--source-id`, `--agent`, `--external-id`.
  `--workspace-glob` and `--older-than` are deletion-only.
- The `--reinclude --apply` JSON reports `conversations_restored: 0`,
  `reindex_required` and a `next_command_argv`; run plain `cass index`, not
  `--full`. A release overlapping a path-wide legacy stamp refuses to apply.
- There is no automatic age-based pruning; `--older-than` only acts when you run it.

### Ingest Quarantine

Conversations whose parse/persist failed repeatedly are quarantined instead of
blocking the whole index run. Inspect and retry them explicitly:

```bash
cass quarantine list --json          # id, schema version, attempt count, reason, age
cass quarantine retry --json         # dry-run: which entries are retry-eligible
cass quarantine retry --json --apply # reparse each exact source; clear only after persistence succeeds
cass quarantine retry --json --max-attempts 3   # cap per-entry retry attempts
cass quarantine clear --json         # dry-run
cass quarantine clear --json --filter <conversation-id-substring> --apply
```

`retry` never touches "irreducible" same-schema-version entries unless you pass
`--force-irreducible`. `list --json` reports `circuit_breaker_active` and a
`recommended_action`.

### Raw-Mirror Retention

cass keeps a checksum-verified raw mirror of every ingested source file
(`data/raw-mirror/v1`). It is the recovery authority when the archive DB is
damaged, so pruning is operator-controlled and dry-run by default:

```bash
cass mirror prune --older-than 90d --json                 # plan only
cass mirror prune --max-size 2g --json                    # oldest first until under budget
cass mirror prune --older-than 90d --provider claude_code --json
cass mirror prune --older-than 90d --keep-tag important --json
cass mirror prune --older-than 90d --json --apply         # only --apply deletes

# 0.11.0+: keep the newest N captures of every source file out of reach of
# --older-than / --max-size. This is the form doctor now recommends.
cass mirror prune --keep-latest 1 --safety-hold-down 6h --json
```

An age or size rule alone retires the oldest captures first, which can be the
only copy of a session its provider has since deleted — prefer `--keep-latest`.

Set `CASS_RAW_MIRROR=0` to disable raw-mirror capture entirely (no recovery
authority for later corruption — only do this deliberately).

### Doctor Recovery Surfaces

All mutating forms support `--dry-run` and require `--yes`:

```bash
cass doctor check --json                                    # bounded read-only truth surface
cass doctor --recover-from-archive ./recovered --json       # rebuild source JSONL from archive's preserved events
cass doctor --rebuild-canonical-fts --dry-run --json        # inspect/repair the derived FTS5 shadow
cass doctor --repair-leaked-pages --dry-run --json          # free "page N is never used" pages; backs up first
cass doctor --cleanup-interrupted-artifacts --yes --json    # quarantine stale raw-mirror staging (never deletes)
cass doctor backups list --json                             # restore points made before repairs
```

`--safety-hold-down` (default `7d`) refuses to drop blobs referenced by captures
newer than that. `--source-path <glob>` narrows by original path.

---

## Session Resume

Resolve a session path into a ready-to-run resume command for its native harness
(Claude Code, Codex, OpenCode, Pi Agent, Oh My Pi, Gemini, Antigravity). Prints
one argv token per line by default.

```bash
cass resume /path/to/session.jsonl              # argv tokens, one per line
cass resume /path/to/session.jsonl --json       # machine-readable
cass resume /path/to/session.jsonl --shell      # shell-quoted, for eval
cass resume /path/to/session.jsonl --exec       # exec directly, replaces process
cass resume /path/to/session.jsonl --agent codex  # override detected harness
```

---

## Release & Distribution

```bash
# Check for / install a newer cass release (checksum-verified installer)
cass upgrade --check    # exits 0 up-to-date, 1 when outdated. No install.
cass upgrade --yes      # install without asking
cass upgrade --force --check   # bypass the 1-hour check cadence

# Verify release channels (GitHub, Homebrew, Scoop, crates.io, installer)
cass release-verify --from observations.json                    # offline, robot-safe
cass release-verify --live --expected-version 0.11.0            # network opt-in; version required
```

`cass upgrade` without flags prompts y/N — agents must pass `--check` or `--yes`.

### Binary Self-Test & Upgrade Rehearsal

```bash
# Verify this executable without touching the configured archive
# (package-install / binary-promotion gate). Reports version + contract_version.
cass selftest --json

# Dry-run the fleet-safe upgrade journey: per-host plan, archive-risk preflight,
# gated upgrade actions and the bounded post-upgrade checks each must clear
cass fleet upgrade-rehearsal --json
cass fleet upgrade-rehearsal --json --verify                  # also run the local check battery
cass fleet upgrade-rehearsal --json --live --source <name>    # opt-in SSH probe of one remote source
cass fleet upgrade-rehearsal --json --target-version 0.11.0
```

> **Upgrading to 0.11.0:**
> - The archive schema moves 22 → 23; 0.10.0 can still open and search a
>   migrated archive.
> - The first `cass index` re-reads every source once (new ingest contract and
>   connector changes), so existing Gemini, Cline and Copilot CLI sessions change
>   then. The first `cass index --semantic` is a full pass.
> - Robot-mode argument errors changed shape (see Structured Error Handling).
> - macOS: run `cass schedule install` again to pick up the unthrottled job type.

> **Windows, 0.8.0:** `cass selftest` printed its JSON (`status: "ok"`) and then
> panicked on thread teardown, exiting **127**. 0.9.0 adds runtime-teardown
> handling; re-check the exit code on your build before trusting it.

> **Upgrading from ≤0.6.24 (GH #434/#503):** archives written by those versions
> may carry a legacy catalog for the *derived* `fts_messages` FTS5 shadow
> (`sqlite_master is missing implicit autoindex slot 1 for table
> fts_messages_config`). The strict open refuses it; `cass status` says the
> conversations and messages are intact. **Since 0.11.0 doctor repairs this in
> place:** inspect with `cass doctor --rebuild-canonical-fts --dry-run --json`,
> then rerun with `--yes` to drop and rebuild the derived shadow without touching
> canonical rows. On 0.9.0/0.10.0 the engine could not do that — there, keep the
> archive as it is, do not run `cass doctor --fix`, and upgrade first.

---

## Encrypted Static Export (Pages)

```bash
cass pages --export-only ./out --agents claude_code --since -30d
cass pages --export-only ./out --share-profile public   # public | team | personal redaction
cass pages --verify ./out        # for CI/CD
cass pages key list --archive ./out --json   # key slots: list | add-password | add-recovery | revoke | rotate
```

`--share-profile` defaults to `public` for plaintext exports and `team` when
encrypted. Credentials are never rewritten — the secret scan rejects them.

---

## Logical Archive (Backup / Restore)

`cass archive` exports a bounded, versioned logical snapshot of the canonical
archive to a NEW private JSONL file, verifies it without opening a database, and
restores it into a NEW database — it never replaces a live archive. Every
operation touching session text requires `--include-private`.

```bash
cass archive export --output ./cass-backup.jsonl --archive-id laptop-main --include-private
cass archive verify ./cass-backup.jsonl
cass archive search ./cass-backup.jsonl --contains "auth error" --limit 25 --include-private
cass archive view ./cass-backup.jsonl --message-id 4711 --content-sha256 <sha> -C 2 --include-private
cass archive import ./cass-backup.jsonl --output ./restored/agent_search.db \
  --archive-id laptop-main --include-private [--rebuild-index] [--allow-compatible-schema]
```

`archive search` is a case-sensitive literal substring match over the verified
backup, not indexed query syntax. Exit codes: 2 usage/unacknowledged, 5 integrity
failure, 7 busy, 14 I/O, 9 other.

---

## Persistent Search Service (`cass serve`)

Keeps one lexical reader open across many searches (JSON lines over stdio, or
MCP). Exactly one location and `--stdio` are required; it never opens the
canonical DB with `--data-dir` and has no network listener. See
`docs/SEARCH_SERVICE.md`.

```bash
cass serve --stdio --data-dir /path/to/cass-data           # JSON-lines protocol
cass serve --stdio --index /path/to/published-lexical-index
cass serve --stdio --mcp --data-dir /path/to/cass-data     # MCP server over stdio
```

---

## Import (ChatGPT Web Export)

Split a ChatGPT `conversations.json` export into per-conversation files that the
ChatGPT connector indexes without needing app encryption keys:

```bash
cass import chatgpt ~/Downloads/conversations.json --json
cass import chatgpt ~/Downloads/conversations.json --output-dir ~/chatgpt-export --json
cass index   # then index the imported conversations
```

JSON shape: `{"success", "total", "imported", "skipped", "output_dir", "scan_root"}`.
Default output dir: ChatGPT app-support dir (macOS) or `~/.local/share/cass/chatgpt/`.

---

## Aggregation & Analytics

Aggregate search results server-side to get counts and distributions without transferring full result data:

Aggregations reduce output volume, not necessarily scan work. They are not the
first step for a quick history question; use the scoped retrieval recipe above.

```bash
# Count results by agent
cass search "error" --robot --aggregate agent
# → { "aggregations": { "agent": { "buckets": [{"key": "claude_code", "count": 45}, ...] } } }

# Multi-field aggregation
cass search "bug" --robot --aggregate agent,workspace,date

# Combine with filters
cass search "TODO" --agent claude --robot --aggregate workspace
```

| Aggregation Field | Description |
|-------------------|-------------|
| `agent` | Group by agent type (claude_code, codex, cursor, etc.) |
| `workspace` | Group by workspace/project path |
| `date` | Group by date (YYYY-MM-DD) |
| `match_type` | Group by match quality (exact, prefix, suffix, substring, wildcard, implicit_wildcard) |

### `cass analytics` — a separate subsystem

Do not confuse `--aggregate` (counts over one search's result set) with the
`analytics` subcommand (token/tool/model rollup tables over the whole archive).

```bash
cass analytics status --json    # row counts, freshness, coverage, drift warnings
cass analytics tokens --days 7 --group-by day --json
cass analytics tools --json     # per-tool invocation counts and derived metrics
cass analytics models --json    # top models by usage and coverage
cass analytics incidents --json # recurrent incident categories mined under strict caps
cass analytics rebuild --json   # rebuild rollups (writes); --track a (default) | b | all
cass analytics validate --json  # rollup invariants, raw-vs-aggregate drift
cass analytics validate --fix --json   # safe repair of fixable Track A issues (writes)
```

`rebuild` and `validate --fix` write; everything else is read-only.
See also `cass robot-docs analytics`.

Top 10 buckets returned per field, with `other_count` for remaining items.

---

## Remote Sources (Multi-Machine Search)

Search across sessions from multiple machines via SSH/rsync.

### Setup Wizard (Recommended)

```bash
cass sources setup
```

The wizard:
1. Discovers SSH hosts from `~/.ssh/config`
2. Probes each for agent data and cass installation
3. Optionally installs cass on remotes
4. Indexes sessions on remotes
5. Configures `sources.toml`
6. Syncs data locally

```bash
cass sources setup --hosts css,csd,yto  # Specific hosts only
cass sources setup --dry-run             # Preview without changes
cass sources setup --resume              # Resume interrupted setup
```

### Manual Setup

```bash
# Add a remote machine
cass sources add user@laptop.local --preset macos-defaults
cass sources add dev@workstation --path ~/.claude/projects --path ~/.codex/sessions

# List sources
cass sources list --json

# Sync sessions
cass sources sync                       # all remote sources (same as --all)
cass sources sync --source laptop --verbose
cass sources sync --all --dry-run --json
cass sources sync --all --no-index      # transfer only, skip re-index

# Re-ingest an already-synced mirror without re-running rsync
cass sources reingest --json
cass sources reingest --source laptop --full --json

# Auto-discover SSH hosts from ~/.ssh/config
cass sources discover --json

# Persisted per-agent indexing exclusions
cass sources agents list --json
cass sources agents exclude cursor --keep-indexed-data   # without the flag, indexed data is dropped too
cass sources agents include cursor

# Check connectivity. 0.11.0+ also validates sources.toml itself (missing
# rsync/scp, interrupted setup, leftover temp files) as `config_validation`;
# validation errors exit 1.
cass sources doctor
cass sources doctor --source laptop --json

# Path mappings (rewrite remote paths to local)
cass sources mappings list laptop
cass sources mappings add laptop --from /home/user/projects --to /Users/me/projects
cass sources mappings test laptop /home/user/projects/myapp/src/main.rs

# Remove source
cass sources remove laptop --purge -y
```

Configuration stored in `~/.config/cass/sources.toml` (Linux) or `~/Library/Application Support/cass/sources.toml` (macOS).

---

## Robot Mode Deep Dive

### Self-Documenting API

CASS teaches agents how to use itself:

```bash
# Quick capability check
cass capabilities --json
# Returns: features, connectors, limits

# Full API schema
cass introspect --json
# Returns: all commands, arguments, response shapes

# Topic-based docs (LLM-optimized)
cass robot-docs commands   # all commands and flags
cass robot-docs schemas    # response JSON schemas
cass robot-docs examples   # copy-paste invocations
cass robot-docs exit-codes # error handling / err.kind taxonomy
cass robot-docs guide      # quick-start walkthrough
cass robot-docs env        # environment variables
cass robot-docs paths      # data/config paths
cass robot-docs contracts  # stdout/stderr and no-implicit-TUI contract
cass robot-docs wrap       # output wrapping behavior
cass robot-docs sources    # remote sources guide
cass robot-docs analytics  # analytics surfaces
cass robot-docs doctor     # `cass doctor` agent handbook
cass robot-docs recipes    # canonical recovery + workflow recipes
```

All 13 topics, matching the `RobotTopic` enum in `src/lib.rs`. `cass robot-docs
--help` is the authority. Note that `cass --robot-help` prints a shorter
`Topics:` line that omits `analytics`, `doctor`, and `recipes` — that summary is
incomplete, not a narrower contract.

### Forgiving Syntax (Agent-Friendly)

CASS auto-corrects common mistakes:

| What you type | What CASS understands |
|---------------|----------------------|
| `cass serach "error"` | `cass search "error"` (typo corrected) |
| `cass -robot -limit=5` | `cass --robot --limit=5` (single-dash fixed) |
| `cass --Robot --LIMIT 5` | `cass --robot --limit 5` (case normalized) |
| `cass find "auth"` | `cass search "auth"` (alias resolved) |
| `cass --limt 5` | `cass --limit 5` (Levenshtein <=2) |

> **Do not rely on typo correction.** It can resolve to the wrong command:
> `cass tirage --json` returns the payload of `storage` on stdout with exit 0
> (still true in 0.9.0; the only signal is a `note: auto-corrected: … 'tirage'
> to 'storage'` line on stderr, which JSON consumers usually discard). An
> unknown positional is assumed to be a `search` query rather than an error.
> Since 0.9.0 an exactly spelled subcommand is never rerouted (`status --jsn`
> stays `status`), and `forget`/`upgrade` only run when spelled exactly.
> Type subcommands exactly. See beads `coding_agent_session_search-ptj5c` and
> `coding_agent_session_search-liisg`.

**Command Aliases:**
- `find`, `query`, `q`, `lookup`, `grep` → `search`
- `ls`, `list`, `info`, `summary` → `stats`
- `st`, `state` → `status`
- `reindex`, `idx`, `rebuild` → `index`
- `show`, `get`, `read` → `view`
- `docs`, `help-robot`, `robotdocs` → `robot-docs`

### Output Formats

```bash
# Pretty-printed JSON (default)
cass search "error" --robot

# Streaming JSONL (header + one hit per line)
cass search "error" --robot-format jsonl

# Compact single-line JSON
cass search "error" --robot-format compact

# Session paths only, one per line (feeds --sessions-from)
cass search "error" --robot-format sessions

# Token-Optimized Object Notation (fewer tokens than JSON)
cass search "error" --robot-format toon

# With performance metadata
cass search "error" --robot --robot-meta
```

`--robot-format` accepts exactly these five: `json`, `jsonl`, `compact`,
`sessions`, `toon`. It is a global flag, available on every robot-capable
subcommand — not just `search`. `CASS_OUTPUT_FORMAT` sets the same default via
the environment.

**Design principle:** stdout = JSON only; diagnostics go to stderr.

### Token Budget Management

LLMs have context limits. Control output size:

| Flag | Effect |
|------|--------|
| `--fields minimal` | `source_path`, `line_number`, `agent`, `source_id`, `conversation_id` |
| `--fields summary` | minimal + `title`, `score` |
| `--fields score,title,snippet` | Custom field selection |
| `--max-content-length 500` | Truncate long fields (UTF-8 safe) |
| `--max-tokens 2000` | Soft budget (~4 chars/token) |
| `--limit 5` | Cap number of results |

Truncated fields include `*_truncated: true` indicator.

---

## Structured Error Handling

In robot/JSON mode, errors are JSON with actionable hints, written to
**stderr** (stdout stays data-only — capture both streams):

```json
{
  "error": {
    "code": 3,
    "kind": "missing-db",
    "message": "Database not found at ~/.local/share/coding-agent-search/agent_search.db. Run 'cass index --full' first.",
    "hint": "Run 'cass index --full' to create the database.",
    "retryable": true
  }
}
```

`err.kind` values are kebab-case (`missing-db`, `missing-index`, `usage`,
`timeout`, `lock-busy`, `semantic-unavailable`, …). Some command paths emit a
flat shape instead: `{success: false, error: "<msg>", code, kind, retryable,
hint, recommended_action}` — handle both.

**Argument errors changed in 0.11.0.** A bad flag or argument with `--json` /
`--robot` used to print a top-level `status: "error"`, a string `error` and
`kind: "argument_parsing"`. It now uses the standard envelope —
`{"error": {"code": 2, "kind": "usage", "message", "hint", "retryable": false}}`
— with `detail`, `examples`, `hints`, `common_mistakes` and `flag_syntax` inside
`error`. Scripts reading the old top-level fields must be updated.

### Exit Codes

| Code | Meaning | Action |
|------|---------|--------|
| 0 | Success | Parse stdout |
| 1 | Health check failed | Inspect the reported condition; no automatic rebuild |
| 2 | Usage error | Fix syntax (hint provided) |
| 3 | Index/DB missing | Report missing assets; indexing is a separate mutating task |
| 4 | Network error | Check connectivity |
| 5 | Data/maintenance failure | Read error kind; preserve the archive and report the blocker |
| 6 | Incompatible version | Update cass |
| 7 | Lock/busy | Retry later |
| 8 | Partial result | Report incomplete coverage; do not silently retry |
| 9 | Unknown error | Check `retryable` flag |
| 10–15 | config / timeout / source / ssh / mapping / semantic-unavailable | Branch on `err.kind` |
| 20–24 | model / io / download | Branch on `err.kind` |

**Codes >= 10 are domain-specific. Branch on `err.kind` (kebab-case), not on the
number.** Canonical list: `cass robot-docs exit-codes`.

**Do not measure the exit code through a pipe.** `cass … | tail` reports the exit
status of `tail`, not of cass — a failed command then looks like a success.

```bash
cass search "q" --robot >/tmp/out.json; rc=$?    # correct
cass search "q" --robot | tail -5; echo $?       # WRONG: this is tail's status
```

Codes are command-specific: consult `cass robot-docs exit-codes` and the JSON
error kind. Search budget expiry can return exit 0 with `budget.timed_out=true`;
session-path output instead uses exit 10 for timeout.

---

## Search Modes

Three search modes, selectable with `--mode` flag:

| Mode | Algorithm | Best For |
|------|-----------|----------|
| **lexical** | BM25 full-text | Exact term matching, bounded history recipes |
| **semantic** | Vector similarity | Conceptual queries, "find similar" |
| **hybrid** (default) | Reciprocal Rank Fusion | Lexical retrieval with semantic refinement when ready |

The `--mode` flag calls the default `hybrid-preferred`: lexical is the required
fast path, semantic refinement joins when its assets are ready.

```bash
cass search "authentication" --mode lexical --robot
cass search "how to handle user login" --mode semantic --robot
cass search "auth error handling" --mode hybrid --robot
```

**Hybrid** combines lexical and semantic using RRF:
```
RRF_score = Σ 1 / (60 + rank_i)
```

**Lexical fail-open.** When semantic assets are missing or still catching up,
search silently returns lexical-only results. Do not assume you got semantic
matches — verify with `--robot-meta`.

The relevant fields sit directly on `_meta` (there is no `_meta.search` object):

| Field | Meaning |
|-------|---------|
| `_meta.search_mode` | The mode actually realized |
| `_meta.requested_search_mode` | What you asked for |
| `_meta.mode_defaulted` | True when no `--mode` was given |
| `_meta.fallback_tier` / `_meta.fallback_reason` | Non-null when a fallback fired |
| `_meta.semantic_refinement` / `_meta.refinement_level` | Whether semantic refinement joined |
| `_meta.semantic_fallback_reason` | Why semantic was skipped |
| `_meta.lexical_degrade_reason` | e.g. `query_fuel_exhausted`: the lexical leg hit its per-query work ceiling and was dropped from a hybrid search |
| `_meta.index_freshness.auto_refresh` | Read-triggered catch-up: `outcome` = `spawned`, `disabled`, `index_run_active`, `cooldown`, `guard_busy`, `spawn_failed`; `trigger` is `source-scan-overdue` when a healthy index was refreshed only because the last source scan was old (0.11.0+) |
| `_meta.wildcard_fallback_skipped` | Why the automatic `*term*` retry did not run |
| `_meta.effective` | What actually ran: DB path, resolved time window, parsed filters, argv auto-corrections, plus `query_structure` (operand grouping, e.g. `a OR (b AND c)`) and `query_recoveries` (0.10.0+; `cass pack --json` carries the same object) |

A search filtered with `--workspace` that finds nothing also returns
`zero_result_diagnosis` (0.10.0+): the verdict, ranked candidate workspace paths
and a suggested rerun. `--workspace` matches exactly, so a trailing slash, a case
difference or a moved checkout otherwise reads like "nothing matches".

```bash
cass search "q" --robot --robot-meta >/tmp/o.json
jq '._meta | {search_mode, requested_search_mode, fallback_reason}' /tmp/o.json
```

A duplicate of this block also appears at
`_meta.cursor_manifest.semantic_fallback`, which additionally spells the field
`realized_search_mode`. Both are generated from the same state.

**Cross-check against `_meta.state.semantic`.** `available`, `fallback_mode`, and
`quality_tier_published` there describe the asset state for the *current* DB
fingerprint. If the archive grew since the last backfill,
`state.semantic.available` can be `false` while the top-level mode fields still
report `hybrid` — trust `state.semantic` when the two disagree, and rerun
`cass index --semantic`.

---

## Pipeline Mode (Chained Search)

Chain searches by piping session paths:

```bash
# Find sessions mentioning "auth", then search within those for "token"
cass search "authentication" --robot-format sessions | \
  cass search "refresh token" --sessions-from - --robot

# Build a filtered corpus from today's work (a query argument is required)
cass search "error" --today --robot-format sessions > today_sessions.txt
cass search "bug fix" --sessions-from today_sessions.txt --robot
```

Use cases:
- **Drill-down**: Broad search → narrow within results
- **Cross-reference**: Find sessions with term A, then find term B within them
- **Corpus building**: Save session lists for repeated searches

---

## Query Language

### Basic Queries

| Query | Matches |
|-------|---------|
| `error` | Messages containing "error" (case-insensitive) |
| `python error` | Both "python" AND "error" |
| `"authentication failed"` | Exact phrase |

### Boolean Operators

| Operator | Example | Meaning |
|----------|---------|---------|
| `AND` | `python AND error` | Both terms required (default) |
| `OR` | `error OR warning` | Either term matches |
| `NOT` | `error NOT test` | First term, excluding second |
| `-` | `error -test` | Shorthand for NOT |

```bash
# Complex boolean query
cass search "authentication AND (error OR failure) NOT test" --robot

# Exclude test files
cass search "bug fix -test -spec" --robot

# Either error type
cass search "TypeError OR ValueError" --robot
```

### Wildcard Patterns

| Pattern | Type | Performance |
|---------|------|-------------|
| `auth*` | Prefix | Fast (edge n-grams) |
| `*tion` | Suffix | Slower (term-dictionary expansion) |
| `*config*` | Substring | Slowest (term-dictionary expansion) |
| `f*o` | Wildcard | Slow |

Suffix/substring patterns expand over the term dictionary, capped at 16,384
matching terms; a pattern that expands further fails instead of scanning.

### Match Types

Results include `match_type` (quality factor used by Match Quality ranking):

| Type | Meaning | Quality |
|------|---------|---------|
| `exact` | No wildcard; exact term or edge n-gram prefix | 1.0 |
| `prefix` | Trailing wildcard (`foo*`) | 0.9 |
| `suffix` | Leading wildcard (`*foo`) | 0.8 |
| `substring` | Both sides (`*foo*`) | 0.7 |
| `wildcard` | Inner wildcard (`f*o`) | 0.65 |
| `implicit_wildcard` | Automatic fallback when exact results were sparse | 0.6 |

### Automatic Wildcard Fallback

When an exact query returns <3 results, CASS retries with `*term*`:
- `auth` → `*auth*`, results tagged `match_type: implicit_wildcard`
- `_meta.wildcard_fallback: true` when it fired
- Skipped on archives above 10,000 docs (`CASS_AUTOMATIC_WILDCARD_FALLBACK_MAX_DOCS`);
  `_meta.wildcard_fallback_skipped` then says why (`index_over_automatic_limit`,
  `automatic_retry_disabled`, `long_query_term`)

### Flexible Time Input

CASS accepts a wide variety of time/date formats:

| Format | Examples |
|--------|----------|
| **Relative** | `-7d`, `-24h`, `-30m`, `-1w`, `7d`, `2 weeks ago` |
| **Keywords** | `now`, `today`, `yesterday` |
| **ISO 8601** | `2024-11-25`, `2024/11/25`, `2024-11-25T14:30:00Z` |
| **US Dates** | `11/25/2024`, `11-25-2024` |
| **Unix Timestamp** | `1732579200` (seconds; values ≥ 10^11 are read as milliseconds) |

A date-only `--until` covers that whole day. On `search`/`pack`, an unparseable
`--since`/`--until` or an inverted window is a usage error (exit 2, `kind=usage`),
not a silently empty result. Since 0.11.0 `timeline` and `sessions` accept the
same forms and reject an unreadable value with exit 2 before opening the archive.

---

## Ranking Modes

**TUI only** — cycle with `F12` / `Alt+R`. There is no `--ranking` CLI flag;
robot/CLI search returns hits in engine relevance order.

| Mode | Ordering | Best For |
|------|----------|----------|
| **Recent Heavy** | `0.3·relevance + 0.7·recency` | "What was I working on?" |
| **Balanced** | `0.5·relevance + 0.5·recency` | General search |
| **Relevance Heavy** | `0.8·relevance + 0.2·recency` | "Best explanation of X" |
| **Match Quality** | Match class first (exact → prefix → suffix → substring → wildcard → implicit), then the 0.8/0.2 blend | Precise technical searches |
| **Date Newest** | `created_at` descending, undated last | Recent activity |
| **Date Oldest** | `created_at` ascending, undated last | "When did I first..." |

### Score Components

- **relevance**: the engine (BM25) score min-max normalized over the hits the TUI
  has loaded (1.0 = best loaded hit)
- **recency**: `0.5 ^ (age_days / 14)` — 1.0 now, ~0.71 after a week, ~0.23
  after a month, 0.0 for undated hits

Modes only reorder hits already loaded in the TUI; sorting is stable.

---

## Supported Agents (34 Connectors)

`cass capabilities --json | jq .connectors` is the canonical, machine-readable
inventory — it is generated from the runtime registry and cannot drift. **Run it
rather than trusting the count in this heading.**

`codex`, `claude_code`, `gemini`, `clawdbot`, `vibe`, `opencode`, `amp`,
`cline`, `aider`, `cursor`, `chatgpt`, `pi_agent`, `omp`, `factory`, `openclaw`,
`continue`, `antigravity`, `pi_durable`, `prime_agent`, `kimi`, `kiro`, `muse`,
`openhands`, `copilot`, `copilot_cli`, `qwen`, `grok`, `devin`, `grok_bot`,
`codebuff`, `goose`, `crush`, `hermes`, `shelley`.

> **Version skew:** 0.6.22 shipped 22 connectors, 0.8.0 shipped 31, 0.9.0 and
> 0.10.0 ship 32 (`codebuff`), 0.11.0 ships 34 (`continue`, `pi_durable`). Check
> `capabilities --json` against the binary you are actually running.

> **Changed in 0.11.0:** Copilot CLI sessions are indexed only under
> `copilot_cli` (no longer also under `copilot`). Qwen Code's native JSONL
> sessions, Cline's native task directories, `pi_agent_rust` SQLite sessions and
> Codex `.jsonl.zst` sessions are now indexed. Gemini histories are replayed the
> way Gemini CLI writes them (earlier versions of a reply are no longer separate
> messages). An invalid `CASS_EXCLUDE_PATHS` entry is now an error rather than
> "no exclusions".

| Agent | Location | Format |
|-------|----------|--------|
| **Claude Code** | `~/.claude/projects` | JSONL |
| **Codex** | `~/.codex/sessions` | JSONL (Rollout) |
| **Gemini CLI** | `~/.gemini/tmp` | JSON |
| **Cline** | VS Code global storage | Task directories |
| **OpenCode** | `.opencode` directories | SQLite |
| **Amp** | `~/.local/share/amp` + VS Code | Mixed |
| **Cursor** | Cursor User storage | SQLite (state.vscdb) |
| **ChatGPT** | `~/Library/Application Support/com.openai.chat` | JSON (v1 unencrypted) |
| **Aider** | `~/.aider.chat.history.md` + per-project | Markdown |
| **Pi-Agent** | `~/.pi/agent/sessions` | JSONL with thinking |
| **Factory (Droid)** | `~/.factory/sessions` | JSONL by workspace |
| **GitHub Copilot Chat** | VS Code global storage | JSON / SQLite |
| **GitHub Copilot CLI** | `~/.copilot/session-state` | JSONL |
| **OpenClaw** | `~/.openclaw` | JSONL |
| **ClawdBot** | `~/.clawdbot` | JSONL |
| **Vibe** | `~/.vibe/logs/session` | JSONL |
| **Crush** | `~/.crush/crush.db` | SQLite |
| **Hermes** | `~/.hermes/state.db` (+ project-local `.hermes/state.db`) | SQLite |
| **Kimi Code** | `$KIMI_CODE_HOME/sessions` (default `~/.kimi-code`; legacy `~/.kimi/sessions`) | `wire.jsonl` |
| **Qwen Code** | `~/.qwen/tmp` | JSON / JSONL |
| **OpenHands** | `~/.openhands/conversations` | JSON event stream |
| **Antigravity** | `~/.gemini/antigravity-cli` (CLI) + `~/.gemini/antigravity` (IDE) | JSONL / SQLite |
| **Grok Build** | `$GROK_HOME/sessions` (default `~/.grok/sessions`) | ACP updates JSONL |
| **Grok Bot** | desktop app chat replica (`CASS_GROK_BOT_DATA_ROOT`) | local replica |
| **Prime Agent** | `~/.prime/agent/sessions` | JSONL |
| **Oh My Pi** | `~/.omp/agent/sessions` (+ profiles, `CASS_OMP_DATA_ROOT`) | pi-family JSONL |
| **Goose** | `~/.local/share/goose/sessions/sessions.db` (legacy `~/.goose/sessions/*.jsonl`) | SQLite / JSONL |
| **Devin CLI** | `~/.local/share/devin/cli/sessions.db` (`CASS_DEVIN_DATA_ROOT`) | SQLite |
| **Shelley** | `~/.config/shelley/shelley.db` (`CASS_SHELLEY_DB`) | SQLite |
| **Kiro CLI** | `~/.kiro/sessions/cli` | JSONL + JSON snapshot |
| **Muse Code** | `~/.local/share/muse/sessions` (`CASS_MUSE_DATA_ROOT`) | JSONL |
| **Codebuff / Freebuff** | `~/.config/manicode/projects/*/chats` (`CASS_CODEBUFF_DATA_ROOT`) | JSON |
| **Continue** | `~/.continue/sessions` (`CONTINUE_GLOBAL_DIR`) | one JSON snapshot per session |
| **Pi Durable** | `<agent dir>/experimental/durable-sessions/<cwd-hash>/<ms>-<uuid>/session.sqlite` (agent dir: `PI_CODING_AGENT_DIR` or `~/.pi/agent`) | SQLite / JSONL commit log; not raw-mirrored |

**Note:** ChatGPT v2/v3 are AES-256-GCM encrypted (keychain access required). Legacy v1 unencrypted conversations are indexed automatically.

---

## TUI Features (for Humans)

Launch with `cass` (no flags):

Launch flags: `cass tui --inline [--ui-height 12 --anchor bottom]` (UI anchored
in the terminal, scrollback preserved),
`--refresh` (catch-up index first), `--record-macro <file>` / `--play-macro <file>`,
`--reset-state`. On first run with no index, the TUI indexes by itself.

### Keyboard Shortcuts

**The query box has focus: plain letters, digits, `?`, Space and `/` are typed
into the query.** Commands live on Ctrl/Alt/F-keys. `F1` or `Alt+?` shows the
authoritative in-app key map.

**Navigation:**
- `Up/Down`: Move selection
- `Tab` / `Shift+Tab`: Cycle focus (query ↔ results ↔ detail)
- `Alt+h/j/k/l`: Directional pane navigation; `Alt+1..9`: jump to pane
- `Enter`: Open detail modal (Messages tab); submits the query when no hit is selected
- `Esc`: Close/back; `Esc`/`F10` quit
- `Home/End`, `Ctrl+←/→`: Move the query caret (not the result selection)
- `Ctrl+W/U/K/L`: Delete word / kill left / kill right / clear query
- `Ctrl+Z` / `Ctrl+Shift+Z`: Undo / redo query edits
- `Ctrl+R`, `Ctrl+N` / `Ctrl+Shift+N`: Query history

**Filtering:**
- `F3`: Agent filter; `Shift+F3`: clear agent filter
- `F4`: Workspace filter; `Shift+F4`: clear all filters
- `F5/F6`: Time from/to; `Shift+F5`: cycle All → Today → Past 7d → Past 30d
- `Ctrl+Del`: Clear all filters
- `F11`: Cycle source filter (all/local/remote); `Shift+F11`: source menu

**Modes:**
- `Alt+S`: Search mode (Hybrid → Lexical → Semantic)
- `F9`: Match mode (standard ⇄ prefix)
- `F12` / `Alt+R`: Ranking mode (see Ranking Modes)
- `Alt+F`: Grouping (agent → conversation → workspace → flat)
- `F2` / `Alt+T`: Next theme; `Shift+F2` / `Alt+Shift+T`: previous theme
- `F7`: Context window size (S/M/L/XL); `Ctrl+Space`: peek XL
- `Ctrl+D`: Density; `Ctrl+B`: border style; `Ctrl+S`: stats bar; `Alt+D`: preview pane

**Selection & Actions:**
- `Ctrl+X`: Toggle selection; `Ctrl+A`: select all; `Alt+B`: bulk actions menu
- `Ctrl+Enter`: Add to queue; `Ctrl+O`: open all queued
- `F8` / `Alt+O`: Open hit in `$EDITOR`
- `Alt+Y`: Copy snippet; `Ctrl+Y`: copy path; `Ctrl+Shift+C`: copy content; `Ctrl+Shift+Y`: copy query
- `Ctrl+E`: HTML export modal; `Ctrl+Shift+E`: quick Markdown export
- `Alt+E`: Bookmark the selected result (0.11.0+; also in the command palette)
- `Alt+/`: Find within the detail pane; `n/N` cycle hits (detail context only)

**Surfaces & Palette:**
- `Ctrl+P`: Command palette
- `Alt+A`: Analytics; `Ctrl+Shift+S`: Sources manager; `Ctrl+Shift+I`: inspector
- `Alt+M`: Start/stop macro recording
- `Ctrl+1..9`: Save view to slot; `Shift+1..9`: load view

**Global:**
- `F1` / `Alt+?`: Toggle help
- `Ctrl+Shift+R`: Refresh index in background
- `Ctrl+Shift+Del`: Reset all TUI state

### Detail Pane Tabs

Six tabs, cycled with `Tab` while the detail pane has focus: **Messages**,
**Snippets**, **Raw**, **Json**, **Analytics**, **Export**. Inside a conversation,
`{` / `}` jump between messages and `[` / `]` between user messages.

### Context Window Sizing

| Size | Characters | Use Case |
|------|------------|----------|
| **Small** | ~200 | Quick scanning |
| **Medium** | ~400 | Default balanced view |
| **Large** | ~800 | Longer passages |
| **XLarge** | ~1600 | Full context, code review |

**Peek Mode** (`Ctrl+Space`): Temporarily expand to XL without changing default.

---

## Theme Presets

19 built-in themes, cycled with `F2` / `Alt+T` (back: `Shift+F2`), in this order:

Tokyo Night (default; config alias `dark`), Daylight (alias `light`),
Catppuccin, Dracula, Nord, Solarized Dark, Solarized Light, Monokai,
Gruvbox Dark, One Dark, Rose Pine, Everforest, Kanagawa, Ayu Mirage, Nightfox,
Cyberpunk Aurora, Synthwave84, High Contrast, Colorblind.

(The in-app help still says "18 themes"; the code has 19.)

All themes validated against WCAG contrast requirements (4.5:1 minimum for text).

### Role-Aware Message Styling

| Role | Visual Treatment |
|------|------------------|
| **User** | Blue-tinted background, bold |
| **Assistant** | Green-tinted background |
| **System** | Gray/muted background |
| **Tool** | Orange-tinted background |

---

## Saved Views

Save filter configurations to 9 slots for instant recall.

**What Gets Saved:**
- Active filters (agent, workspace, time range, source filter)
- Current ranking mode and grouping
- The search query

**Keyboard:**
- `Ctrl+1` through `Ctrl+9`: Save current view
- `Shift+1` through `Shift+9`: Load view from slot
- Plain `1`–`9` are typed into the query

**Via Command Palette:** `Ctrl+P` → "Save/Load view"

Views persist in `tui_state.json` across sessions.

---

## Density Modes

Control lines per search result. Cycle with `Ctrl+D`:

| Mode | Lines | Layout |
|------|-------|--------|
| **Compact** | 2 | title, meta + inline snippet |
| **Cozy** | 5 | title, meta, location, 2 snippet lines (default) |
| **Spacious** | 6 | title, meta, location, 3 snippet lines |

---

## Bookmark System

Save important results with notes and tags. Bookmarks are primarily a **CLI
feature**. Since 0.11.0 the TUI can add one: `Alt+E` (or "Bookmark selected
result" in the command palette) saves the selected hit to the same store
`cass bookmarks list` reads; repeating it reports "Already bookmarked". Before
0.11.0 the TUI had no bookmark key.

**Bookmark Structure:**
- `title`: Short description
- `source_path`, `line_number`, `agent`, `workspace`
- `note`: Your annotations
- `tags`: Comma-separated labels
- `snippet`: Extracted content

Storage: `~/.local/share/coding-agent-search/bookmarks.db` (SQLite;
`%APPDATA%\coding-agent-search\coding-agent-search\data\bookmarks.db` on Windows)

**CLI (0.8.0+)** — agents can persist findings across sessions without the TUI:

```bash
cass bookmarks add /path/to/session.jsonl --line 42 \
  --title "auth retry fix" --note "root cause of 401 loop" \
  --tags rust,auth --agent claude_code --workspace /repo --json

cass bookmarks list --json                  # newest first
cass bookmarks search "auth" --json         # substring over title/note/snippet
cass bookmarks remove <id> --json
cass bookmarks export --output bookmarks.json
cass bookmarks import bookmarks.json --json # duplicates skipped
```

`--data-dir` overrides the directory holding `bookmarks.db`. Bookmark `--line`
values are what you stored; to follow a stored search hit use
`cass view <path> --message-index <n>`.

---

## Optional Semantic Search

Local inference, no network at query time. Acquisition is **opt-in**: cass never
auto-downloads. `cass models install` fetches on explicit request and verifies
SHA256 checksums.

```bash
# NOTE: models install is interactive by default. Agents MUST pass -y,
# or it prints "Continue? [y/N]", reads nothing, and exits 20 having done nothing.
# It also does NOT accept --json (exit 2). See beads -xam20 / -gjkbk.
cass models install -y                               # default --model all-minilm-l6-v2
cass models install --model multilingual-minilm -y   # opt-in, ~480 MB, CJK/mixed-language
cass models install -y --mirror <url>                # alternate download base

cass models verify --json        # all_valid + per-file sha256 (--repair to refetch)
cass models status --json        # installed/active/state per embedder
cass models check-update --json
cass models remove --model all-minilm-l6-v2 -y

# Embeddings are NOT computed by install. Backfill is resumable and bounded:
# default --tier fast, --max-batches 1, --batch-conversations 64.
# Rerun until it reports 100% / "published".
cass models backfill --tier quality --embedder minilm --max-batches 20 --json

# HNSW index for --approximate queries
cass models build-hnsw --json
```

The registry (`EMBEDDERS` in `src/search/embedder_registry.rs`) has three
entries:

| Registry name | Model id | Semantic | Dim | Model files |
|---------------|----------|----------|-----|-------------|
| `minilm` (default, baseline) | `minilm-384` | yes | 384 | required, ~90 MB |
| `multilingual-minilm` (opt-in) | `multilingual-minilm-384` | yes | 384 | required, ~480 MB |
| `hash` | `fnv1a-384` | no | 384 | none, always available |

Accepted aliases: `minilm` = `all-minilm-l6-v2` = `minilm-384` = `fastembed`;
`multilingual-minilm` = `paraphrase-multilingual-minilm-l12-v2`. MiniLM L6 and
multilingual MiniLM L12 are the only architectures verified against the
pure-Rust native backend. `snowflake-arctic-s` and `nomic-embed` are **not**
installable. Do not pass them to `--model`.

Required model files (`REQUIRED_NATIVE_MODEL_FILES`): `model.safetensors`,
`tokenizer.json`, `config.json`, `special_tokens_map.json`,
`tokenizer_config.json`. There is no `model.onnx` requirement.

Air-gapped: `cass models install --model <name> --from-file <dir>`.

Vector index: `vector_index/index-<embedder>.fsvi` in the data directory.

**Hash embedder is not a silent fallback.** It is an explicit fast tier
(deterministic FNV-1a, lexical overlap, not meaning), selectable with
`CASS_SEMANTIC_EMBEDDER=hash` or `--embedder hash`. With no model installed,
search falls back to **lexical**, not to hash vectors.

**Until backfill completes, search is lexical-only** even with a model installed.
Check `fallback_mode` / `realized_search_mode`, do not assume.

**Background runs extend a semantic index but never create one (0.11.0, #458).**
`cass index --background` and scheduled runs keep an existing semantic index
current; an archive without one still needs a single `cass index --semantic` or
`cass models backfill`.

**External embeddings (0.11.0, opt-in).** An OpenAI-compatible `/v1/embeddings`
service can act as the embedder: select `external` (`--embedder external` or
`CASS_SEMANTIC_EMBEDDER=external`) **and** set `CASS_EXTERNAL_EMBEDDINGS=1`. That
consent sends archive text during backfill and query text during search to the
endpoint, so never enable it on your own initiative. A configured URL alone
sends nothing; it must be HTTPS or loopback HTTP. `cass robot-docs env` lists
the ten settings and never prints their values.

---

## Watch Mode

Real-time index updates:

```bash
cass index --watch
```

- **Debounce:** 2 seconds (wait for burst to settle)
- **Max wait:** 5 seconds (force flush during continuous activity)
- **Incremental:** Only re-scans modified files

The TUI does not run a watcher. It indexes on first run, accepts
`cass tui --refresh`, and relies on read-triggered auto-refresh: a stale (>30 min)
index spawns a detached `cass index --background` (disable with
`CASS_AUTO_REFRESH=0`). Since 0.11.0 `search`, `pack` and TUI launch also request
that catch-up on a *healthy* index once the last source scan is
`CASS_AUTO_REFRESH_SOURCE_SCAN_SECS` old (default 300; `0` disables only this
trigger). The current read still returns its existing results. A plain
`cass search` can therefore start an index run — use `--no-maintenance` when
that must not happen.

---

## Scheduled Index Refresh (`cass schedule`)

Keep the index fresh without a long-running process: cass registers an
incremental job (every N minutes) and a nightly job (full index + semantic
backfill + due remote syncs) with **launchd** (macOS) or **systemd user timers**
(Linux).

```bash
cass schedule install --json                       # 15-min incremental + nightly at 03:00
cass schedule install --interval-mins 30 --nightly-hour 2 --nightly-minute 30 --json
cass schedule install --no-nightly --json          # incremental only
cass schedule install --no-semantic --json         # nightly indexes, never embeds
cass schedule install --dry-run --json             # render unit files, write nothing

cass schedule status --json                        # registered units + last run per job
cass schedule run --job incremental --json         # what the scheduler units invoke
cass schedule run --job nightly --force --json     # ignore load / console-idle gates
cass schedule uninstall --json
```

Jobs honour load and console-idle gates unless `--force`. Logs land in
`<data-dir>/schedule/`.

> **Windows:** `schedule status --json` reports `"platform": "unsupported"` —
> there is no Task Scheduler backend yet. Use `cass index --watch` or an
> external scheduler calling `cass schedule run --job incremental --json`.

---

## Deduplication Strategy

CASS uses multi-layer deduplication:

1. **Message identity**: `UNIQUE(conversation_id, idx)` — re-indexing the same
   file never stores a message twice (no persisted content hash)
2. **Conversation identity**: `UNIQUE(source_id, agent_id, external_id)` — same
   external id from the same source and agent is the same conversation
3. **Search-time dedup**: exact key tuple (source, path, conversation id or title,
   line number, created_at, whitespace-invariant content hash), keeping the
   highest-scored hit; identical content from different sources stays separate

Pre-existing duplicate rows (external_id twins) are collapsed with `cass dedup`
(see Archive Maintenance).

**Noise Filtering:**
- Empty messages and pure whitespace
- System prompts (unless searching for them)
- Repeated tool acknowledgments

---

## Performance Characteristics

Latency and memory depend on archive size, index readiness, model state, and
whether the process is cold. Historical small-corpus timings are not deadlines
for a large archive. Measure the complete command, bound each retrieval attempt,
and distinguish successful results from timeout or maintenance refusal.

---

## Response Shapes

**Search Response:**
```json
{
  "query": "error",
  "limit": 10,
  "offset": 0,
  "count": 1,
  "total_matches": 42,
  "hits": [
    {
      "title": "Authentication debugging",
      "snippet": "The error occurs when...",
      "content": "...",
      "score": 1.35,
      "source_path": "/path/to/session.jsonl",
      "agent": "claude_code",
      "workspace": "/projects/myapp",
      "created_at": 1764619673394,
      "conversation_id": 1234,
      "line_number": 42,
      "match_type": "exact",
      "source_id": "local",
      "origin_kind": "local"
    }
  ],
  "max_tokens": null,
  "request_id": null,
  "cursor": null,
  "hits_clamped": false,
  "budget": {
    "elapsed_ms": 12,
    "budget_ms": 120000,
    "timed_out": false,
    "skipped_sections": [],
    "recommended_next_probe": null
  }
}
```

- `created_at` is **epoch milliseconds** (integer), not an ISO string.
- `line_number` is the canonical message ordinal → use `--message-index`.
- `_meta` is only present with `--robot-meta`; it carries `elapsed_ms`,
  `wildcard_fallback`, `cache_stats` (hits/misses/…), `next_cursor`,
  `index_freshness`, and the search-mode fields listed under Search Modes.

**Aggregation Response:**
```json
{
  "aggregations": {
    "agent": {
      "buckets": [
        {"key": "claude_code", "count": 120},
        {"key": "codex", "count": 85}
      ],
      "other_count": 15
    }
  }
}
```

---

## Environment Variables

| Variable | Purpose |
|----------|---------|
| `CASS_DATA_DIR` | Override data directory (`XDG_DATA_HOME` is also honored) |
| `CASS_DB_PATH` | Override the DB path (same as global `--db`) |
| `CASS_OUTPUT_FORMAT` | Default `--robot-format` |
| `CASS_AUTO_REFRESH` | `0` disables all read-triggered background catch-up |
| `CASS_AUTO_REFRESH_SOURCE_SCAN_SECS` | Source-scan age before a read requests catch-up (0.11.0+; default 300, `0` disables only this trigger) |
| `CASS_SEMANTIC_EMBEDDER` | Force an embedder (e.g. `hash`, or `external` with consent) |
| `CASS_EXTERNAL_EMBEDDINGS` | `1` consents to sending text to the configured external embedding endpoint (0.11.0+) |
| `CASS_EXCLUDE_PATHS` | Paths kept out of the index; an invalid entry is an error since 0.11.0 |
| `CASS_QUILL_QUERY_FUEL_BUDGET` | Per-query lexical work ceiling (escape hatch; default 10,000,000) |
| `CASS_LEXICAL_MERGE_MAX_OUTPUT_BYTES` | Cap per planned merge output (default 1 GiB) |
| `CASS_LEXICAL_PUBLISH_BACKUP_RETENTION` | Retained prior lexical generations (default 1, `0` = none) |
| `CASS_DAEMON_INDEX_INTERVAL_SECS` | Periodic incremental index from the semantic daemon |
| `CASS_RESPONSIVENESS_MIN_USER_IDLE_SECS` | macOS console-idle gate for nightly/backfill jobs |
| `CASS_RAW_MIRROR` | `0` disables raw-mirror capture |
| `CASS_AUTOMATIC_WILDCARD_FALLBACK_MAX_DOCS` | Archive size above which the `*term*` retry is skipped (default 10,000) |
| `CHATGPT_ENCRYPTION_KEY` | Base64 key for encrypted ChatGPT |
| `PI_CODING_AGENT_DIR` | Override Pi-Agent sessions path |
| `CASS_CACHE_SHARD_CAP` | Per-shard cache entries (default 256) |
| `CASS_CACHE_TOTAL_CAP` | Total cached hits (default 2048) |
| `CASS_CACHE_BYTE_CAP` / `CASS_CACHE_EVICTION_POLICY` | Cache byte budget / eviction policy |
| `CASS_DEBUG_CACHE_METRICS` | Enable cache debug logging |
| `CODING_AGENT_SEARCH_NO_UPDATE_PROMPT` | Skip update checks |

Connector-specific roots (`CASS_DEVIN_DATA_ROOT`, `CASS_SHELLEY_DB`,
`CASS_CODEBUFF_DATA_ROOT`, …) are listed by `cass robot-docs env`.

---

## Shell Completions

```bash
cass completions bash > ~/.local/share/bash-completion/completions/cass
cass completions zsh > "${fpath[1]}/_cass"
cass completions fish > ~/.config/fish/completions/cass.fish
cass completions powershell >> $PROFILE
```

---

## API Contract & Versioning

```bash
cass api-version --json
# → { "crate_version": "0.11.0", "build_commit": "…", "api_version": 1, "contract_version": "1" }

cass introspect --json
# → Full schema: all commands, arguments, response types
```

**Guaranteed Stable:**
- Exit codes and their meanings
- JSON response structure for `--robot` output
- Flag names and behaviors
- `_meta` block format

---

## Integration with CASS Memory (cm)

CASS provides **episodic memory** (raw sessions). CM extracts **procedural memory** (rules and playbooks):

```bash
# 1. CASS indexes raw sessions
cass index --full

# 2. Search for relevant past experience
cass search "authentication timeout" --robot --limit 10

# 3. CM reflects on sessions to extract rules
cm reflect
```

---

## Troubleshooting

| Issue | Solution |
|-------|----------|
| "missing index" / `maintenance-required` | Report the blocker; separate retrieval from authorized indexing/repair |
| Stale warning | Report the age/coverage; decide separately whether to refresh |
| Empty results | Check `budget.timed_out`; with `--workspace`, read `zero_result_diagnosis`; then reconsider query scope if the attempt completed |
| JSON parsing errors | Use `--robot-format compact` |
| Watch not triggering | Check `watch_state.json`, verify file event support |
| Reset TUI state | `cass tui --reset-state` or `Ctrl+Shift+Del` |
| "missing implicit autoindex slot" after upgrade | Legacy FTS-shadow catalog from ≤0.6.24 (GH #434/#503). On 0.11.0+: `cass doctor --rebuild-canonical-fts --dry-run --json`, then `--yes`. On older builds keep the archive and upgrade first; see Release & Distribution |
| Every search fails with `maintenance-required` during a rebuild | Fixed in 0.11.0 (search keeps serving the last certified index); on older builds wait for the rebuild to publish |
| Duplicate Claude/Pi rows from synced remote sources | Indexed before 0.11.0; `cass dedup --json`, then `--apply` |
| `_meta.lexical_degrade_reason=query_fuel_exhausted` | Narrow the query (fewer wildcards, more specific terms); fragmented archive → `cass index --full` |
| Index reported `hollow` | Run the `cass index` remedy reported by `cass status --json` |
| Conversations silently missing | `cass quarantine list --json`, then `quarantine retry --json --apply` |
| Raw mirror eating disk | `cass storage --json`, then `cass mirror prune --keep-latest 1 --json` (plan; `--older-than 90d` before 0.11.0), add `--apply` to delete |

---

## Installation

```bash
# One-liner install
curl -fsSL https://raw.githubusercontent.com/Dicklesworthstone/coding_agent_session_search/main/install.sh \
  | bash -s -- --easy-mode --verify

# Windows (PowerShell)
& ([scriptblock]::Create((irm "https://raw.githubusercontent.com/Dicklesworthstone/coding_agent_session_search/main/install.ps1"))) -EasyMode -Verify

# Homebrew (Apple Silicon macOS + Linux)
brew install dicklesworthstone/tap/cass

# Scoop (Windows)
scoop bucket add dicklesworthstone https://github.com/Dicklesworthstone/scoop-bucket
scoop install dicklesworthstone/cass
```

Pin a version with `--version <tag>` / `-Version <tag>`. Intel macOS: use the
install script with `--from-source`.

---

## Integration with Flywheel

| Tool | Integration |
|------|-------------|
| **CM** | CASS provides episodic memory, CM extracts procedural memory |
| **NTM** | Robot mode flags for searching past sessions |
| **Agent Mail** | Search threads across agent history |
| **BV** | Cross-reference beads with past solutions |
