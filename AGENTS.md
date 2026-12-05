# GUI Tween for Horizon

- Shared project rules (language, verification states, read-only neighbours, efficiency, licensing, safety) are in `CLAUDE.md`; follow them too. They apply to every agent (Claude Code, Codex, Gemini).
- Start with `HANDOFF.md` (current state, commands, evidence paths, dead ends), then `docs/PROGRESS.md`.

## Rules shared by all agents (summary of `CLAUDE.md`)

- Talk to the user in Russian; code, comments, commits and project docs in English.
- Never modify the neighbouring projects (`C:\Users\admin\Desktop\smooth scrolling port`, Particular), upstream sources, SDK caches or user game profiles. Build and test only with `target/launcher-home` and temporary worlds.
- Use `scripts/cargo.ps1` (offline, SDK-pinned toolchain) and `scripts/build-native.ps1`; never re-download SDKs or toolchains.
- Do not scan `target/`, `launcher-home` or caches recursively. Bound commands with timeouts; stop every test client you start.
- Report verification honestly (implemented / functionally verified / visually compared / parity verified); never invent numbers.
- No push, publish or release without explicit approval; no history rewrites; no credentials in files.
- Keep the MIT notice (`LICENSE`, `NOTICE.md`).

## Codex delegation

Work directly by default. When a bounded task benefits from a specialist, use a single Codex subagent at a time and pass it the relevant Claude role brief in `.claude/agents/`. Use the inherited model by default. The Rust implementer owns scoped Java-to-Rust changes and checks. The architect handles difficult render integration or reviews. The scout does read-only research or documentation. Give each a specific deliverable, avoid overlapping work, and prohibit further delegation.

## Gemini (Antigravity)

Work directly in this folder on Windows (PowerShell 7). Use the same scripts and rules as above; the `.claude/` folder (agents, hooks, settings) belongs to Claude Code and must stay intact. Claude's post-edit hook only runs rustfmt, so run `./scripts/cargo.ps1 fmt` yourself after Rust edits. Treat `.claude/agents/*.md` as role briefs if you split work; one helper at a time, no recursive delegation.
