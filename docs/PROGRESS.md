# Progress

## Current checkpoint (2026-12-04, alpha.1 in progress)
- State: porting started. Target `0.1.0-alpha.1`, upstream `574b438`.
- Done: pure-Rust core `src/ease.rs` (31 easing curves, `punch`, `shake`, formulas mirror upstream incl. quirks) and `src/tween.rs` (tick-based, FPS-independent `Tween`); 10 unit tests pass (`scripts/cargo.ps1 test --offline`). Status: implemented / functionally verified in unit tests only; not yet cross-checked against Java output.
- Done: SDK survey of hook points (see `SDK_LIMITATIONS.md`). Route: native mixins on `draw_screen_with_pre/post_hook`, `draw_slot_item`, tooltip drawing; transform `HudBatch.vertices`.
- Blocker for building a `.hmod`: the launcher needs its own `HORIZON_LAUNCHER_HOME` (rust toolchain 1.7 GB, cargo cache 0.3 GB, SDK version 1.4 GB, native build cache up to 3.2 GB). The neighbour's home is read-only; a project-local copy is needed. Awaiting owner decision.
- Not done yet: LSP re-check, minimal native test mod, effects (window open/close, tooltip, hover), settings UI, parity comparison, in-game test, benchmarks.
- Next: scaffold `horizon-mod.toml` + `Cargo.native.toml` + `src/native_lib.rs`, then first mixin (window open fade/slide).

## Log
- 2026-12-04: setup finished.
- 2026-12-04: easing/tween core + SDK survey committed.
