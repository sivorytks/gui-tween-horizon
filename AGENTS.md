# GUI Tween for Horizon

- Speak Russian in chat and in delegated reports. Keep code, comments, commits and project documentation in English.
- Start with `docs/PROGRESS.md` and update it and `docs/FEATURE_COVERAGE.md` as checks finish. Distinguish implemented, functionally verified, visually compared and parity verified.
- Keep the pinned MIT upstream and attribution in `LICENSE` and `NOTICE.md`. Leave `.claude/` intact for a future handoff. Publishing, pushing and releasing externally require explicit approval.
- Treat Smooth Scrolling, Particular, upstream sources, SDK caches and user game profiles as read-only. Build and test using the project-local Horizon launcher home and temporary worlds. Reuse the existing SDK/toolchain. Never recursively search build output, launcher homes or caches.
- Use `scripts/cargo.ps1` for offline Rust checks and `scripts/build-native.ps1` for native candidates. Run full checks at milestones. Reuse passing evidence unless a change affects it. Stop test processes you started.

## Codex delegation

Work directly by default. When a bounded task benefits from a specialist, use a single Codex subagent at a time and pass it the relevant Claude role brief in `.claude/agents/`. Use the inherited model by default. The Rust implementer owns scoped Java-to-Rust changes and checks. The architect handles difficult render integration or reviews. The scout does read-only research or documentation. Give each a specific deliverable, avoid overlapping work, and prohibit further delegation.
