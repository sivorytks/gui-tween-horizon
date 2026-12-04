# Progress

## Current checkpoint (2026-12-04, alpha.1 in progress)
- Target `0.1.0-alpha.1`, upstream `574b438`.
- Core (`src/ease.rs`, `src/tween.rs`, `src/window.rs`, `src/settings.rs`): 31 easing curves, FPS-independent tween, window-open state machine. 14 unit tests pass (`scripts/cargo.ps1 test --offline`). Not yet cross-checked against Java output.
- Native mod: `horizon-mod.toml` (id `gui_tween`), `src/host_native.rs` (compiled into Horizon's `options` module), mixins in `src/mixins/`: `window_begin`/`window_end` (hook `draw_screen_with_pre_hook`/`post_hook`, slide + fade of vertices appended in between; full-screen backdrop only fades), `settings_changed`. Settings registered via `SettingSpec`: enable, window open on/off, offset Y, duration.
- Build: `scripts/build-native.ps1 -Candidate <name>` builds a `.hmod` stage under `target/builds/<name>` and installs into the project-local launcher home `target/launcher-home` (6.3 GB copy of the cached SDK pieces from the neighbour; also `C:\ProgramData\horizon-launcher-0cc32312` holds the launcher's build root, with the mixin tools and Horizon source copied in because they are 404 on GitHub). First candidate `alpha1-a` compiled and installed (38 s).
- Status: window-open effect **functionally verified in game (2026-12-04, candidate alpha1-a, creative inventory)**: slide + fade mid-animation frames and dimmed backdrop fade seen in screenshots; settled frame matches normal layout. Not yet visually compared with the Java original, no hit-test or perf checks. Test run: `scriptsstart-test-client.ps1 -Candidate alpha1-a`, then drive with `horizon-ctl.exe --socket <run>/visual/control.json script`.
- Not done: in-game test (need test client script adapted from the Smooth Scrolling `start-test-client.ps1`), close animation, tooltip fade, hover, hit-test checks, Smooth Scrolling/Swapping compat, parity vs Java, perf measurements, packaged `.hmod` install into a separate profile.
- Next: close animation (needs close_screen hook behaviour), tooltip fade, slot hover scale, cursor/click checks during animation.

## Log
- 2026-12-04: setup finished; core + SDK survey committed; native scaffold built.
