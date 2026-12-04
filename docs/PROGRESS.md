# Progress

## Current checkpoint (2026-12-04)
- State: environment preparation complete; porting NOT started. Start only on a concrete task from the owner.
- Upstream pinned: see `PORTING_PLAN.md` (remarxk/GUI-Tween `574b438`, MIT), cloned to `upstream/GUI-Tween/`.
- Toolchain: rustup 1.29.3, `1.99.1-x86_64-pc-windows-gnu` (matches SDK) with rustfmt, clippy, rust-analyzer (pinned by `rust-toolchain.toml`). Git 2.56.1. JDK 25 reused from Prism Launcher; JDTLS 1.64.0 in `tools/jdtls` (launcher `tools/bin/jdtls.cmd`).
- Hooks (`.claude/settings.json`): SessionStart reminder, PreToolUse path guard, PostToolUse rustfmt + capped `cargo check`, Stop checkpoint. Each script tested standalone.
- Next: SDK survey (Phase 1 in `PORTING_PLAN.md`), then pure-Rust easing/tween core with tests.

## Log
- 2026-12-04: setup finished; see report to owner.
