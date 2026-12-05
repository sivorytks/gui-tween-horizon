# GUI Tween for Horizon

- Shared project rules (language, verification states, read-only neighbours, efficiency, licensing, safety) are in `CLAUDE.md`; follow them too.

## Codex delegation

Work directly by default. When a bounded task benefits from a specialist, use a single Codex subagent at a time and pass it the relevant Claude role brief in `.claude/agents/`. Use the inherited model by default. The Rust implementer owns scoped Java-to-Rust changes and checks. The architect handles difficult render integration or reviews. The scout does read-only research or documentation. Give each a specific deliverable, avoid overlapping work, and prohibit further delegation.
