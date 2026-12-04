# Progress

## Current checkpoint (2026-12-04, alpha.1 in progress)
- Target `0.1.0-alpha.1`, upstream `574b438`.
- Core (`src/ease.rs`, `src/tween.rs`, `src/window.rs`, `src/settings.rs`): 31 easing curves, FPS-independent tween, window-open state machine. 14 unit tests pass (`scripts/cargo.ps1 test --offline`). Not yet cross-checked against Java output.
- Native mod: `horizon-mod.toml` (id `gui_tween`), `src/host_native.rs` (compiled into Horizon's `options` module), mixins in `src/mixins/`: `window_begin`/`window_end` (hook `draw_screen_with_pre_hook`/`post_hook`, slide + fade of vertices appended in between; full-screen backdrop only fades), `settings_changed`. Settings registered via `SettingSpec`: enable, window open on/off, offset Y, duration.
- Build: `scripts/build-native.ps1 -Candidate <name>` builds a `.hmod` stage under `target/builds/<name>` and installs into the project-local launcher home `target/launcher-home` (6.3 GB copy of the cached SDK pieces from the neighbour; also `C:\ProgramData\horizon-launcher-0cc32312` holds the launcher's build root, with the mixin tools and Horizon source copied in because they are 404 on GitHub). First candidate `alpha1-a` compiled and installed (38 s).
- Status: window-open effect **implemented, compiled; not yet run in game** (no functional/visual verification).
- Not done: in-game test (need test client script adapted from the Smooth Scrolling `start-test-client.ps1`), close animation, tooltip fade, hover, hit-test checks, Smooth Scrolling/Swapping compat, parity vs Java, perf measurements, packaged `.hmod` install into a separate profile.
- Next: launch a test client with the built mod and open the inventory; capture frames.

## Log
- 2026-12-04: setup finished; core + SDK survey committed; native scaffold built.
