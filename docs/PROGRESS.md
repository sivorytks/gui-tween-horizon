# Progress

## Checkpoint 2026-12-04: 0.1.0-alpha.1 candidate `alpha1-final`
- Upstream `574b438`; Horizon SDK `0b14f8a`.
- Core `src/ease.rs`, `tween.rs`, `window.rs`, `settings.rs`: 18 unit tests pass; easing parity vs Java: `scripts/parity/run.ps1` (31 curves x 201 samples, no mismatch > 1e-6).
- Native mod (`horizon-mod.toml`, `src/host_native.rs`, `src/mixins/*`): open/close animation (hooks `draw_screen_with_pre/post_hook`, `key_pressed`, `hud_layers`), tooltip fade (`draw_stack_tooltip_with`), hover scale (`draw_item_model`), settings entries.
- Build: `scripts/build-native.ps1 -Candidate <name> [-Extra <package dir>]` (project-local launcher home `target/launcher-home`, separate from any user profile); `.hmod` at `target/builds/<name>/<name>.hmod`. Test client: `scripts/start-test-client.ps1`, driver `scripts/run-ctl.ps1`, bench `scripts/bench.ps1`.
- In-game checks done: open/close frames, quick toggling (e, e, e e e), click + drag into hotbar during/after animation, combined with Smooth Scrolling rc.3.
- Benchmarks: see `BENCHMARKS.md` (no measurable overhead, noise-level).
- Honest gaps (see `FEATURE_COVERAGE.md`): tooltip fade and settings UI not visually confirmed; no side-by-side with the running Java mod (only formula parity); only creative inventory exercised; hotbar/chat/boss/item-physics effects not started; Smooth Swapping untested.
- Launcher cache note: `C:\ProgramData\horizon-launcher-0cc32312` (created by the launcher for our home) holds copies of mixin tools and Horizon source because GitHub answers 404 for them.

## Log
- 2026-12-04: core + SDK survey; native scaffold; open/close; tooltip/hover; compat build; parity; bench.

## 2026-12-05 alpha.2 in progress
- Implemented (builds as candidate `alpha2-k`, NOT yet verified in game): click pulse, carried-item scale, drag sway/spring, output-slot bounce (slot 200 only), new settings.
- Next: in-game check of carried item/click/drag/crafting result via scripts/start-test-client.ps1 + run-ctl.ps1; find station output slot ids; Java reference profile (needs download permission); benchmarks; version bump to alpha.2.
- Tips: never grep target/launcher-home (huge); kill stale horizon-client before builds.

## 2026-12-05 Java reference profile (download approved by the user)
- Prism instance `GUI-Tween-Reference` (Minecraft 26.3 + NeoForge 26.3.0.119), files in `%APPDATA%\PrismLauncher\instances\GUI-Tween-Reference`.
- Mods (from Modrinth, SHA1 checked against the API), copies in `target/java-ref/mods`:
  - `guitween-3.4.2-26.3+neoforge.jar` 168678 B, sha1 a5b7525c5f19eab7e0ddee04dc3a051435804b0f
  - `smoothswapping-0.9.11-26.3-neoforge.jar` 67647 B, sha1 b697fb7d56ef712bfaac01ac5cfbf8cd4aa2fba8
- Smooth Swapping exists only for Java; there is no Horizon build, so Horizon-side compatibility cannot be tested. It is used as a Java reference only.
- Station output slot ids in Horizon (measured with GUI_TWEEN_LOG_SLOTS): 200 crafting result, 300-302 furnace family (302 output), 600+ station inputs, 650 station result.

## 2026-12-05 alpha.2 candidate `alpha2-n`
- Frame comparison with Java GUI Tween 3.4.2 done for open/close/output (docs/VISUAL_COMPARISON.md); fixed window fade scope.
- Neighbour project lost `references/horizon/launcher-0.2.78` and its sdk-mirror; build-native.ps1 now falls back to the installed
  Horizon Launcher 0.2.108 (cached mod tools reused), start-test-client.ps1 uses `scripts/fixture/`.
- Prism install was broken by its updater (exe missing); a portable Prism 11.1.1 (SHA256 checked) lives in `target/tools-ext/` and is
  started with `--dir %APPDATA%\PrismLauncher`.
- Benchmark rerun on an idle machine still pending.

## 2026-12-05 alpha.2 final candidate

- Codex handoff complete. `AGENTS.md` records the workflow and specialist roles. The Claude configuration is preserved. The clean handoff commit was `92a8dec`; no game or benchmark process remained.
- `alpha2-final` built for Horizon `0b14f8a` using the cached SDK and Rust toolchain. Installed build `native-0b14f8a-ee7e530e0cc4`.
- Fixed model scissors during the window slide and restricted output scaling to the matching result model and count. Deferred item transforms now finish before tooltip drawing.
- 22 core tests passed. In a survival Horizon test world, crafted an oak button, picked it up and placed it in hotbar slot 3. Captured a chest stack's hover and tooltip, mouse click, carried sway and rest, and moved the stack into the main inventory. Captures and the resulting inventory are in `target/runs/alpha2-final-items/visual`.
- Smelted raw iron and moved the furnace result from slot 302 into the hotbar. Renamed an iron sword in the anvil, picked it up from slot 650 and placed it in the hotbar with its name intact. Captures and final inventory in `target/runs/alpha2-final-stations-b/visual`.
- Benchmark rerun completed with candidate-specific version selection and per-run JSONL records. Whole-process CPU/frame was 5.6% and 14.0% higher than vanilla across the two pairs. Details in `BENCHMARKS.md`; remaining cross-client visual checks in `VISUAL_COMPARISON.md`.

## 2026-12-05 alpha.3 development candidates

- Implemented the Java HUD effects for selected item zoom and name, attack rotation, item use, experience level, armor and empty hand. The GUI Tween selector moves on its own and leaves selector movement to Smooth Scrolling when that package is loaded.
- `alpha3-b` built and ran as `native-0b14f8a-597e73c4551f`. Captured number-key selection, sword attack, bow draw/hold/release, XP change, equipping and removing a diamond chestplate, and dropping the last selected item. Evidence in `target/runs/alpha3-b-hud/visual`. 25 core tests pass.
- `alpha3-smooth` built using the existing Smooth Scrolling rc.3 package as `native-0b14f8a-b9fa9b75e4a5`. Verified wheel wrap in both directions and number selection in Horizon. Evidence in `target/runs/alpha3-smooth-wheel/visual`.
- Java item capture runs from `scripts/parity/run-reference-items.ps1` against GUI Tween 3.4.2 in an isolated game directory. Existing profiles, packages and SDK are reused as inputs.
- `alpha3-final` built as `native-0b14f8a-bd6e1955d0a7`. Added the opt-in zoom rewind with independent slot state, preserving the Java default (off).
- Compared the HUD frame sequences with Java GUI Tween 3.4.2 (including opt-in zoom rewind). Tested the Smooth Scrolling static selector in `alpha3-rewind`, using settings only in its isolated test game directory. Captures and limits in `VISUAL_COMPARISON.md`.
- Removed repeated environment lookups per inventory slot and skipped item-fade bookkeeping outside the window transition. Finished the A/B benchmark and collected three fixed-seed Horizon render profiles. See `BENCHMARKS.md`.

## 2026-12-05 alpha.4 development candidate

- `alpha4-a` built as `native-0b14f8a-a0ee1b3ce1ef`. Added the chat panel open and close transitions, new-message motion, boss bar appearance/removal and damage shake. Each effect has Horizon settings.
- In-game checks cover Escape and Enter closing the chat, exactly one submitted message, and the command boss bar's appearance, falling progress and removal. Captures in `target/runs/alpha4-a-overlays/visual` and `target/runs/alpha4-a-focused/visual`. Java reference captures in `target/java-ref/alpha4-java/frames`.
- Chat closure draws the saved panel for the reverse transition after normal input and draft handling. Boss bar removal retains a visual snapshot while the underlying event disappears immediately.
- Compared the chat and boss bar frame sequences with Java. Also checked inventory opening, hover, tooltip and carried-item rendering on the build with the rendering fast paths.

## 2026-12-05 alpha.5 candidate `alpha5-b`

- Environment: the post-edit hook now runs rustfmt only (no automatic cargo check, timeout 15 s); CLAUDE.md and AGENTS.md rules merged without duplication.
- `alpha5-b` built as `native-0b14f8a-af27eb3714a3`; installable package `target/builds/alpha5-b/alpha5-b.hmod`.
- Added `src/slots.rs`: frame-to-frame slot change classification (PICKUP, QUICK_CRAFT, QUICK_MOVE, SWAP) and per-slot motion (flight, arrival punch, place pulse, quick-craft pulse, same-item shake) with upstream 3.4.2 defaults. Count text follows the flight.
- New settings: five item motion toggles and two screen toggles (inventory/containers, creative), checked live in the Horizon settings menu (alpha5-a).
- In-game evidence `target/runs/alpha5-b-motion/visual`: shift-click flight (mv*), twin shake (s*), place pulse (p*), number-key swap flight (w*), drag split pulse (q*: 16x17 -> 14x15 px). Java reference `target/java-ref/java-motion2/frames` (`-Scenario motion`).
- 31 core tests pass; Clippy clean. Compatibility with jade/resourcify/zoom not tested (packages not cached; needs a download).
- Next: per-frame timing parity is not measured; PICKUP_ALL fly-to-cursor and the destination "fake item" are not ported.

## 2026-12-05 alpha.5 rework (control fix and timed parity), candidate `alpha5-f`

- State: working tree checkpointed locally (see `HANDOFF.md`). Latest package `target/builds/alpha5-f/alpha5-f.hmod`
  (`native-0b14f8a-f68ea11a375c`, built from the current `src/`). The local tag `v0.1.0-alpha.5` still points at `579ed30`
  (before this rework); it was not moved.
- Control after closing the inventory: the screen now closes at once and the close animation is drawn from a recorded
  vertex snapshot ("ghost"), so movement, camera and keys return immediately. Measured with `scripts/measure-close.ps1`:
  before 432-452 ms (alpha5-b), after 46-50 ms vs vanilla Horizon 46-55 ms (`target/runs/alpha5-d-close2`,
  `alpha5-d-close-vanilla`). `window_close` now defaults to `false` like the shipped Java 3.4.2 config.
- Timed Java/Horizon capture: Java reference PNG writes moved off the render thread (frames ~20 ms instead of ~100 ms);
  Java `ticks.csv` traces GUI Tween's window counters; Horizon `GUI_TWEEN_PROBE` writes the animation tick into pixel (2,2).
  Window open/close/interrupt compared tick-aligned (`target/parity/window-e`).
- Fixed after frame comparison: tooltip fade now applies to text only (Java 26.3 renders the background opaque); a stack
  placed under the pointer no longer keeps the hover scale (`target/parity/items-f`).
- HUD timed comparison started: Java `target/java-ref/java-hud-v`, Horizon `target/runs/alpha5-f-hud`, analysis
  `target/parity/hud-f` (`scripts/parity/analyze-frames.ps1`). Select zoom and lack shake match; armor/xp probes were
  polluted by chat command feedback, so both fixtures now hide chat (`chatVisibility 2`) - recapture pending.
- 33 core tests pass; Clippy clean. Benchmarks were not rerun after the rework.
- Next command: `./scripts/parity/run-reference-items.ps1 -Scenario hud -Name java-hud-w -Width 960 -Height 540 -GuiScale 2 -MaxFps 60`
  then `./scripts/parity/capture-horizon.ps1 -Candidate alpha5-f -Name hud2 -Scenario hud -Fresh -Stop -Setting 'hud_zoom_rewind=true'`
  and `./scripts/parity/analyze-frames.ps1 -Scenario hud -Java target/java-ref/java-hud-w/frames -Horizon target/runs/alpha5-f-hud2/visual/frames -Out target/parity/hud-g`.
