# Progress
## 0.1.0 — stable release published (2026-12-10)

- Work branch: `release/0.1.0-stable`, based on public `main` commit `8b5c59b` (beta.2 settings redesign). Kept the separate local `main` commit targeting unofficial `11cd443` untouched and out of this release.
- Synchronized the crate, native crate, lockfile, and Horizon manifest versions to `0.1.0`; updated the README, installation guide, and changelog for the stable release.
- Built exact Nightly packages with the official Horizon Launcher `0.2.108` and already cached, verified SDK inputs: `0b14f8a` and `f1bb66f`. Both package checks passed. SHA-256 values are in the release guide and `dist/gui-tween-0.1.0-SHA256SUMS.txt` in the workspace.
- Verification: Rust unit tests 44/44; official Launcher native compilation succeeded on both Nightlies; existing 19-frame smoke scenario passed on each. Screenshots are in `target/runs/release-010-0b14-release-smoke/visual` and `target/runs/release-010-f1bb-release-smoke/visual`.
- The release task is focused on GitHub pages and release metadata; no new feature work or visual-parity audit was performed. Full visual parity with Java is still not claimed.
- Public Smooth Scrolling tags `v0.1.0` and `v0.1.1` already exist; do not move or recreate them. `v0.1.1` is the current stable release.
- Published [`v0.1.0`](https://github.com/sivorytks/gui-tween-horizon/releases/tag/v0.1.0) from source tag commit `c310b67ed9be4fd79e52f5c5dbb67749027b6c6f`, with both `.hmod` assets and checksums. GitHub About now has an accurate stable-release description, homepage, and topics. Smooth Scrolling `v0.1.1` is already public; no duplicate release was created.

## 0.1.0-beta.2 — Custom settings screen redesign (MIT clean-room)

- Replaced the temporary `Settings view` filter with a dedicated custom Horizon settings screen (`src/config_schema.rs`, `src/config_screen_native.rs`, `src/mixins/config_*.rs`) implemented independently under MIT to match the layout and visual polish of Smooth Scrolling `0.1.0`.
- Screen features: 18x18 header icon + title, 8 purple-accented category headers (`General`, `Window`, `Items`, `Container Motion`, `Hotbar`, `HUD`, `Chat`, `Boss Bar`), sliders, toggles, 31-curve easing cyclers, per-row `Reset` buttons, hover tooltips, `Style` presets, `Reset all settings`, `Exit without saving` / `Save and exit` draft footer, and a DonationAlerts support card (`https://www.donationalerts.com/r/sivorytks`) using Horizon's link confirmation prompt.
- Rebuilt both Nightly packages (`beta2-ui-pin` for `0b14f8a`, `beta2-ui-f1bb` for `f1bb66f`) plus combined compatibility build `beta2-ui-smooth` with Smooth Scrolling `0.1.0`.
- Verified in-game: side-by-side visual match with Smooth Scrolling `0.1.0`, `Style` preset switching + per-row `Reset` activation, tooltips, `Exit without saving` discard, `Save and exit` disk persistence (all 112 keys in `.horizon-mod-data/gui_tween/`), DonationAlerts confirmation modal, Smooth Scrolling `0.1.0` settings screen coexistence in the same session, and full 19-frame `scripts/test-beta.ps1` smoke pass on `beta2-ui-f1bb`.
- Rust checks: 44/44 unit tests and `cargo clippy --all-targets -- -D warnings` pass.

## 0.1.0-beta.2 — Settings and regression verification

- Added seven settings views: Quick, Window, Items, Hotbar & HUD, Chat, Boss bars, and All. The view selector preserves effect settings. The DonationAlerts row opens Horizon's external-link confirmation.
- Verified all views, setting persistence across views, and cancellation of the DonationAlerts confirmation on `beta2-pin`. Evidence: `target/runs/beta2-pin-settings/visual`.
- Verified Quick, the bottom of All, and the DonationAlerts prompt on `beta2-f1bb`. Evidence: `target/runs/beta2-f1bb-settings2/visual`.
- In a combined Nightly 2026-11-18 build with Smooth Scrolling 0.1.0, verified that the static frame stays centered while the hotbar scrolls and that the new settings view selector works. Evidence: `target/runs/beta2-smooth-combined/visual`.
- Added `scripts/test-beta.ps1 -Candidate <name>`. On `beta2-pin` it captured 19 frames across windows, container items, HUD, chat, and boss bars, and verified craft item counts, chat submission, and return to gameplay. Evidence: `target/runs/beta2-pin-regression3/visual`.
- Built a separate package for Nightly 2026-11-22 (`f1bb66f`) using its installed SDK and prepared client assets. The same in-game smoke test passed on `native-f1bb66f-29ea02c81c40`. The test waits for the world to accept the survival-mode setup before interacting with the crafting grid. Evidence: `target/runs/beta2-f1bb-regression2/visual`. This test client used DirectX 12 after its Vulkan device failed to present.
- `scripts/build-native.ps1 -Version <exact-nightly>` stamps the exact Horizon and mixin pins into the staged manifest. Use `-CachedBuildRoot` and `-InstalledVersions` to reuse already installed inputs from a read-only launcher cache. The 2026-11-20 (`0a875da`) and 2026-11-21 (`8f83e5c`) client builds were present, but the local launcher caches lacked their signed optimized SDK artifacts. Each remains unverified.
- Rust checks: formatting, 39 unit tests, and Clippy with warnings denied passed.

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

## 2026-12-05 alpha.5 full timed parity, remaining features and benchmark, candidate `alpha5-g`

- Built candidate `alpha5-g` (`native-0b14f8a-c54ae8c400fe`, 74 s); installable package `target/builds/alpha5-g/alpha5-g.hmod` (SHA256 `258EA7622D242E8A28DE6B12B50706C75474C309565AA341CD7E79BAE472E172`). Combined Smooth Scrolling build `alpha5-g-smooth` (`native-0b14f8a-712b066a8855`, 84 s).
- Timed HUD parity (`target/parity/hud-g`, chat hidden): `java-hud-w` vs `alpha5-f-hud2`. Experience level (peak 40x19.5, undershoot 7.5x4.5, settled 10x6, 200 ms OutBack), armor equip (1.5->1.0 over 4 ticks) and removal shake (4 ticks), sword attack rotation (~314 ms, clockwise two-peak), bow use/release (+0.2 hold, -0.2 undershoot, 3-tick release), selected name and zoom rewind all match Java 3.4.2.
- Timed overlays parity (`target/parity/overlays-g2`): `java-overlays-w2` vs `alpha5-f-overlays2`. Chat panel open/close, new message slide/fade, and boss bar show (10 ticks), hide (6 ticks) and hurt shake (after 100 ms lerp, 4 ticks) match Java 3.4.2. Cleared boss hurt state on removal (`BossHealthOverlayMixin`).
- Timed container motion parity (`target/parity/motion-g` -> fixed in `target/parity/motion-g2`): added `motion` scenario (`move`, `swap`, `same`, `place`, `quick`, `output`) to `capture-horizon.ps1` and `analyze-frames.ps1`, and fixed three parity mismatches vs `java-motion-w`:
  1. Flying items (`QUICK_MOVE`, `SWAP`, `PICKUP_ALL`) now render at `click_scale` (1.2x when hover enabled), matching Java `extractFloatingItem`.
  2. Arrival punch (`enableFinish`) now triggers only when landing onto a non-empty destination stack (not empty slots or swaps), matching `ContainerItemTween`.
  3. Placing a stack via single-frame move+click (`place`) clears hover on that slot so it shrinks to 1.0x cleanly instead of hovering to 1.2x.
  4. Output slots now play upstream's `punch(0.3, 1, p)` "add" variant when the same item gains count.
- Implemented remaining upstream features:
  - `PICKUP_ALL` (double-click collect to cursor) via safe frame-to-frame slot diffing without mutating inventory.
  - Destination fake item (`slot_begin` cancellable mixin + `SlotMotion::fake_items`) preserving old slot visuals until incoming flights land, plus mid-flight `SWAP` reversal.
  - Debug window (`debug_window` toggle): red container screen id (`leftPos+12, topPos-10`, `-30` for creative) and red slot indices at `(x+1, y+1)`.
  - Full Horizon settings: `SettingSpec::choice` for all 23 easing selectors (31 curves each) plus all upstream numeric durations/strengths/scales for window, items, drag, HUD, chat and boss bars.
- In-game functional and visual verification on `alpha5-g`:
  - `PICKUP_ALL`, destination fake item + arrival punch, and Debug Window (survival + creative): `target/runs/alpha5-g-features2/visual`.
  - Close-to-control latency (`measure-close.ps1`): 37-61 ms screen closed / pointer grabbed, 37-79 ms moving (matches vanilla 46-55 ms).
  - 30 and 144 FPS window regression (`target/parity/window-g-30fps`, `window-g-144fps`): tick-aligned open/close/interrupt curves match 60 FPS and Java.
  - Smooth Scrolling 0.1.0-rc.3 combined build (`alpha5-g-smooth`): verified normal hotbar (`alpha5-g-smooth-normal`) and static selector (`alpha5-g-smooth-static2`), wheel wrap both directions, number keys, no double animations. Jade/Resourcify/Zoom remain untested (not cached).
- Benchmarks (`target/bench-alpha5-g-20261205-160016.jsonl`, `target/profile-alpha5-g-*.hzperf`): HUD span 0.685 ms/frame enabled default (+0.041 ms vs disabled 0.644 ms), 0.775 ms/frame with Ghost close enabled (+0.090 ms Ghost cost), vs 0.829 ms/frame on `alpha3-final`.
- Checks: `rustfmt --check` clean, 36 Rust unit tests pass, Clippy `-D warnings` clean, easing parity 31 x 201 samples (< 1e-6).
- Local tag `v0.1.0-alpha.5` was NOT moved (still at `579ed30`); awaiting user approval before tagging or publishing.

## 2026-12-05 — 0.1.0-beta.1 hardening, polish, container/matrix verification, and Smooth Scrolling 0.1.0 stable compatibility

Transitioned from `cc2330254c5cbc4854bc24929c5f1623cbaa3f73` (`alpha5-g`) to **`0.1.0-beta.1`** (`Cargo.toml`, `horizon-mod.toml`):

### Final 3.4.2 audit & fixes
- **Fixed chest/container slot `302` false output bounce** (`src/host_native.rs:is_output_slot`): gated slot `302` on `matches!(game.container_kind(), Some(BlockEntity::Furnace(_)))` so it only bounces in furnaces, blast furnaces, and smokers — never in the 3rd slot of chests, barrels, shulker boxes, hoppers, dispensers, or brewing stands (`200` remains crafting output, `650` remains station/merchant output).
- **Container identity & latency/desync protection** (`src/host_native.rs`, `src/slots.rs`):
  - Track `ContainerSig` (`screen`, `container` block coordinates, `station` kind+pos, `creative_inventory`) so switching between containers of identical slot count (e.g. chest → barrel or anvil → grindstone) resets `slot_prev`, `slot_pos`, `motion`, `outputs`, and `hover` cleanly.
  - Added `SlotMotion::cancel_arrivals_at` (before pushing a new batch so two-way `SWAP` flights remain intact) and `SlotMotion::reconcile_live` + `fake_items` invariant in `advance()`, preventing stale fake items or visual item duplication under rapid sequences or high-latency server rollbacks.
  - Added unit tests for rapid pickup/move interruption, server rollback reconciliation, `SWAP` rewind + reconcile, and `StylePreset` presets (39 unit tests total, all passing).
- **Settings menu structure, `Style` presets, and in-game Reset** (`src/settings.rs`, `src/native_lib.rs`, `src/host_native.rs`, `src/mixins/settings_changed.rs`):
  - Added upstream 3.4.2 `style` preset selector (`Default`, `Simple`, `Complete`) matching `NeoforgeGUITweenConfig.applyStylePreset`.
  - Added `[General] Reset all settings` action toggle; both `style` and `reset_defaults` persist all keys via `store_setting` and refresh the Horizon mod settings page immediately via `native_settings_refresh`.
  - Organized all 100 settings into clean prefixed sections (`[General]`, `[Window]`, `[Items]`, `[Motion]`, `[Hotbar]`, `[HUD]`, `[Chat]`, `[Boss]`) with non-truncating labels on Horizon's 310 px rows and `.tooltip(...)` descriptions citing 3.4.2 defaults.
- **Hot-path optimizations without visual change**:
  - Removed `format!("{:?}", game.screen)` allocations in `animate_key` and `close_key`.
  - Zero-alloc steady-state slot tracking in `slot_begin` / `items_frame` (avoids cloning `ItemStack` per slot per frame when container contents are unchanged).
  - Early exits in `animate_window_vertices` and `SlotMotion::advance`; `std::mem::take` for `debug_slots`.

### In-game verification on `beta1-a` / `beta1-final` (`native-0b14f8a-6160591d27ef`)
- **Settings UI in-game** (`target/runs/beta1-a-settings-ui`): opened Options → Mods → GUI Tween → Config, visually inspected structured categories, cycled `[Window] Open move ease` (`OUT_BACK` → `IN_OUT_BACK`, disk `24`), switched `[General] Style preset` (`Default` → `Simple` → `Complete`), and verified `[General] Reset all settings` restores every setting on disk and in the live UI immediately.
- **All container types & villager trading** (`target/runs/beta1-a-containers`, `target/runs/beta1-a-containers2`): verified single chest (confirmed slot `302` does NOT output-bounce), barrel (27-slot `ContainerSig` switch), double chest (90 slots), crafting table (`200`), furnace (`302` output after smelting charcoal), anvil (`650`), and villager trading (`minecraft:merchant`, `650` trade result + completing trade).
- **Rapid action stress test & zero-duplication check** (`target/runs/beta1-a-containers2`): concurrent bossbar hurt + chat message + rapid `shift-click` flights + mid-flight pull-back + `PICKUP_ALL` double-click collect + immediate Escape & reopen; verified exact item conservation (`oak_planks=64`, `cobblestone=32`, `diamond=48`, `carried=null`, 0 duplication/desync).
- **Close-to-control latency** (`target/runs/beta1-a-close-beta1`, Ghost close enabled): `screen_closed_ms` / `pointer_grabbed_ms` 50–65 ms, `moving_ms` 50–81 ms (vanilla parity preserved).
- **FPS / resolution / GUI scale matrix** (`target/runs/beta1-a-matrix-*`): visually verified window open + Ghost close, item flights (3D scissor), HUD, and overlays across `960×540 / GUI 1 / 30 FPS`, `1280×720 / GUI 2 / 60 FPS`, and `1280×720 / GUI 3 / 144 FPS`.
- **Mod compatibility**:
  - **Published stable Smooth Scrolling `0.1.0`** (`smooth_scrolling-0.1.0-horizon-0b14f8a.hmod`, SHA-256 `16c39e591377a3c9d4e3f66d11589e0108f83f00708622772b55383577e24f62`): built combined `beta1-smooth-010` (`native-0b14f8a-5a4f8732bd33`) and verified normal mode, `Static Selector = true` mode, and Universal Smooth Scrolling on the GUI Tween settings page.
  - **Zoom (`zoom-3.0.3.hmod`)**: local WASM package compiles and loads alongside GUI Tween without crashes or GUI Tween interference (`target/runs/beta1-a-with-zoom`), though `3.0.3` targets Nightly `f00125f` WASM ABI (`3.0.0` for `0b14f8a` returned 404 on GitHub releases) so Zoom's own FOV hook does not engage on `0b14f8a`.
  - **Jade and Resourcify**: no published Horizon packages exist in the official `horizon-index.json` catalog (218 entries); not claimed.
- **Final candidate `beta1-final`**:
  - Artifact: `target/builds/beta1-final/beta1-final.hmod`
  - SHA-256: `AA2DF404A97E5C43BD16E58DD4F74CFE40295CD7DC753BF4D98E8CEB2BA34C3C`
  - Clean isolated profile verification (`target/runs/beta1-final-clean-profile`): zero mod errors in `latest.log`, all defaults, HUD, window open, item flight, and settings UI verified.
  - Profiled benchmark (`bench-beta1-final-20261205-165611.jsonl`): `beta1-final` render thread `4.712 ms/frame` (vs `alpha5-g` `4.948 ms/frame`, disabled `4.604 ms/frame`; whole-process CPU `76.16 ms/frame` avg vs `alpha5-g` `80.51 ms/frame`).
  - Quality gates: `rustfmt --check` clean, `39/39` Rust unit tests pass, `clippy --all-targets -- -D warnings` clean, `31×201` easing parity `< 1e-6` (`5772` bit-exact).
  - Tag `v0.1.0-alpha.5` remains untouched at `579ed30`; awaiting user approval before tagging/publishing `0.1.0-beta.1`.

## 2026-12-05 — Closed Beta Packaging (`0.1.0-beta.1` / `beta1-dist2`), Icon & License Audit

Prepared `0.1.0-beta.1` for closed user testing (keeping `target/builds/beta1-final/` untouched):

- **Mod icon (`icon.png`)**:
  - Copied the Horizon-purple 256×256 lossless PNG (`6 023` bytes, SHA-256 `0B65F6CC549DF6848D8BC6BE409091C653EB8C3F35FB3EA0BA9E80829C1A2964`) bit-exact into repository root `icon.png` and updated `scripts/build-native.ps1` to bundle `icon.png` in `.hmod` packages.
  - Verified Horizon format requirements (`horizon-mod-package/src/icon.rs`: square PNG `<= 512×512`, `<= 256 KiB`; root file `icon.png`, no manifest field).
  - Horizon Launcher validates and stages `icon.png` into `horizon-native-mods/gui_tween/icon.png`, while Horizon `0b14f8a` client's `list_native_mods` leaves `ModInfo::icon = None` for native mods. Added a minimal `RETURN` mixin (`src/mixins/mod_icon.rs`, `attach_icon` in `src/host_native.rs`) embedding `icon.png` so the icon renders in both the Mods list and the mod details card without modifying Horizon itself.
- **License & attribution audit**:
  - Confirmed upstream `remarxk/GUI-Tween` is MIT-licensed (`Copyright (c) 2024 GUITween`) across the entire repository, including `common/src/main/resources/assets/guitween/icon.png` with no separate graphic restrictions; MIT permits derivative recoloring and redistribution with attribution and original license preserved.
  - Preserved original `LICENSE` unchanged, updated `NOTICE.md`, `horizon-mod.toml`, `Cargo.native.toml`, and added `README.md` clearly marking the project as an **Unofficial Horizon port of GUI Tween**, separating upstream authorship (`remarxk`) from Rust port authorship (`GUI Tween Horizon Port Contributors`), and disclaiming affiliation/endorsement by `remarxk` or the Horizon team.
- **Closed beta tester guide**: added English tester instructions, exact Horizon version pin, known limitations, and bug-reporting checklist in `docs/CLOSED_BETA_TESTING.md`.
- **Distribution candidate `beta1-dist2`** (`native-0b14f8a-7b22b6193853`):
  - Package: `target/builds/beta1-dist2/beta1-dist2.hmod` (`64 196` bytes)
  - SHA-256: `BDE0974FF3D3A4FDFCEB104D163E99AC5A5281F23DFED3D1E00924DEE51655BA`
  - Verified in a clean isolated profile (`target/runs/beta1-dist2-clean`): purple 256×256 icon and full metadata card confirmed visually in `Options -> Mods`, `Config` opens cleanly, inventory animations work, zero mod errors in `latest.log`.
  - Tagged locally as `v0.1.0-beta.1` (tag `v0.1.0-alpha.5` untouched at `579ed30`; not pushed/published).
