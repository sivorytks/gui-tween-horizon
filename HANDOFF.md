# Handoff: GUI Tween -> Horizon native Rust port
> **Current release state (2026-12-10):** GUI Tween `v0.1.0` is published from tag commit `c310b67ed9be4fd79e52f5c5dbb67749027b6c6f`: https://github.com/sivorytks/gui-tween-horizon/releases/tag/v0.1.0. The release includes exact-build `.hmod` packages for official Horizon Nightlies `0b14f8a` and `f1bb66f`, plus `SHA256SUMS.txt`; GitHub Release API digests match the local files. The repository README, installation guide, changelog, About description, homepage, and topics were synchronized. Rust tests passed 44/44, and the existing 19-frame smoke scenario completed for both Nightlies before the user clarified to stop mod testing. The separate local 11cd443 commit was not published. Smooth Scrolling already has public stable `v0.1.0` and `v0.1.1`; `v0.1.1` is latest. No new Smooth Scrolling release or tag was created. Continue only with the locally prepared Horizon Mods PR metadata; do not start more mod tests or rewrite existing Git history.

Current development is on `0.1.0-beta.2`. See the beta.2 entry in [docs/PROGRESS.md](docs/PROGRESS.md) for current builds and verification, and [the tester guide](docs/CLOSED_BETA_TESTING.md) for installation and package checksums. The alpha.5 handoff below is historical.

Date: 2026-12-05. Prepared for the next agent (Gemini in Antigravity). Talk to the user in **Russian**; write code, comments,
commits and docs in **English**. Read `AGENTS.md` and `CLAUDE.md` before doing anything.

## 1. Version and Git state

- Crate / mod version: `0.1.0-alpha.5` (development; `Cargo.toml`, `horizon-mod.toml`). Nothing published or pushed.
- Branch `main`. The local handoff checkpoint commit follows `f2b378b` ("chore: checkpoint 2026-12-05 15:08"); see
  `HANDOFF-COMMIT.txt` in `HANDOFF.zip` for the exact hash. Working tree clean after it (build outputs are git-ignored).
- Local tags: `v0.1.0-alpha.1`, `v0.1.0-alpha.5`. **`v0.1.0-alpha.5` points at `579ed30`, before the control fix and
  parity fixes**. It was deliberately not moved; move or re-create it only with the user's approval.
- No remote push has been made for alpha.5 work; do not push without explicit approval.

## 2. Implemented features and verification

The authoritative table is `docs/FEATURE_COVERAGE.md` (status per upstream toggle). Summary:

| Area | Implemented | Strongest verification |
| --- | --- | --- |
| Window | open slide/fade, backdrop fade, close slide/fade (ghost), close-from-rest on interrupt, inventory/creative toggles | timed, tick-aligned frame comparison with Java 3.4.2 |
| Control | instant control after close | measured: equal to vanilla Horizon |
| Items | tooltip text fade, hover scale + reset, click pulse, carried scale, drag sway/spring, output bounce (200/302/650), same-item shake, quick-craft pulse, shift-click/swap flight, arrival punch, place pulse | tooltip/hover/click/drag timed; others untimed visual or functional |
| Hotbar/HUD | selected zoom (+ opt-in rewind), name entrance, attack rotation, use scale, empty-hand shake, selector movement + wheel wrap, experience pulse, armor transitions | zoom and lack timed; others untimed visual |
| Chat | panel open/close (ghost panel on close), new message slide/fade | untimed visual; Escape/Enter functional |
| Boss bar | show, hide (snapshot), hurt shake | untimed visual |
| Easing | all 31 upstream curves | parity verified (31 x 201 samples, < 1e-6) |
| Settings | Horizon settings page: toggles for every effect; offsets/durations/scales for window, hover, click, drag, output, chat, boss | functional |

Parity-confirmed (timed): window open/close/interrupt, backdrop timing, tooltip fade, hover (within 1 px), hover reset,
click pulse, drag sway, selected zoom, lack shake. Everything else still needs a timed check (list in `FEATURE_COVERAGE.md`).

## 3. Remaining upstream features

- PICKUP_ALL (double click) fly-to-cursor and the destination "fake item" that keeps old contents until arrival.
- Debug window (`enableDebugWindow`: screen name drawn in red at leftPos+12, topPos-10; -30 for creative).
- Settings for eases and for the HUD/item-motion durations and strengths (currently fixed to upstream defaults in `src/settings.rs`).
- Not applicable in Horizon (document, do not fake): JEI/REI/EMI panel (`enableJei`), per-class `disableNames`, `window_slots` data.
- Compatibility checks not done: other Horizon packages (jade, resourcify, zoom: not cached, need download approval);
  Smooth Scrolling not rechecked on alpha5-f.

## 4. Architecture and Horizon integration

- Pure Rust core (crate `gui-tween-core`, unit tests run on the host): `src/ease.rs` (31 eases), `src/tween.rs`,
  `src/window.rs` (open/close state, ghost pose, probe), `src/settings.rs` (defaults = shipped 3.4.2 config),
  `src/drag.rs`, `src/hotbar.rs`, `src/slots.rs` (slot-change classification and item motion).
- Native layer (compiled only by the Horizon launcher into the game crate): `horizon-mod.toml` declares three helper
  modules injected into `crates/horizon-client/src/game/interface/options.rs` (`gui_tween_host` = `src/host_native.rs`,
  `gui_tween_hud` = `src/hud_native.rs`, `gui_tween_overlay` = `src/overlay_native.rs`) so they can read private `Game`
  fields, plus `src/native_lib.rs` (mod entry, `SettingSpec` list). `src/mixins/*.rs` are the mixin bodies.
- Mixins (`horizon-mod.toml`, targets in Horizon `0b14f8a`):
  - `window_begin`/`window_end` on `screen_backgrounds::draw_screen_with_pre_hook/post_hook`: record the batch length,
    then transform appended vertices (slide, fade, scissor remap). `window_end` runs every frame, also in `Screen::Playing`,
    which is where the close ghost is replayed.
  - `close_key` on `play_keys::key_pressed`: starts the close animation and lets the key continue (never cancels).
  - `close_tick` on `Game::hud_layers`: per-frame clock (`frame_prepare`) and item state.
  - `tooltip_begin` (`draw_stack_tooltip_with`), `item_begin`/`item_end` (`draw_item_model`), `slot_begin`
    (`inventory_slots::draw_slot_item`), `event_begin` (`handle_window_event_inner`, cursor offset).
  - HUD: `hud_begin`/`hud_end` (`native_gui_layer_pre/post`), `hud_interaction` (attack/use key mapping), `hud_wheel`
    (`hotbar_wheel_step`), `hud_health` (armor value).
  - Overlays: `chat_panel_begin/end` (`draw_chat_screen`), `chat_close_visual` (`close_chat`), `chat_message_begin/end`
    (`draw_chat`), `boss_draw_tween` (`dragon::draw_boss_bars`).
  - `settings_changed` (`native_setting_changed`): reload settings stored under `.horizon-mod-data/gui_tween/<key>`.
- Rendering model: `HudBatch.vertices` (`pos`, `color` as `0xAABBGGRR`, `text` flag), `blends` (scissor/depth ranges).
  Effects record `vertices.len()` before a draw and transform what was appended.

## 5. Control-delay fix (inventory close)

Problem: the close tween kept the screen open until the animation finished (~430-450 ms without control).
Fix (`src/window.rs`, `src/host_native.rs`):
- `close_key` only calls `begin_close` and returns `false`, so the real close happens immediately (movement, camera,
  pointer grab, held keys as vanilla).
- While an animated screen is open and `window_close` is enabled, `window_end` copies the screen's vertices, blends and
  item ranges into a reusable `Ghost` buffer (`record_ghost`). After the close, `draw_ghost` appends them each frame,
  transformed by `Window::ghost_frame` (slide/fade from the rest pose), until the close duration ends. Reopening or a
  different screen cancels the ghost.
- `begin_close` always starts from `Window::rest()` (upstream `startCloseWindowTween`).
- `window_close` default is now `false` (shipped 3.4.2 config), so by default no snapshot is recorded at all.
- Checked: jump and held W during the ghost, camera, carried stack safety, single network events, Escape and quick reopen.
- Measured (`scripts/measure-close.ps1`): 46-50 ms vs vanilla 46-55 ms; before 432-452 ms (`docs/BENCHMARKS.md`).

## 6. Visual differences with Java

Fixed: whole-panel fade (alpha.2, now text/items only), 3D scissors during slide (alpha.2), output bounce scope (alpha.2),
tooltip fading its background (alpha5-f, now text only), hover kept on a stack placed under the pointer (alpha5-f),
close during opening starting from the current pose (now from rest), close default on (now off).
Remaining / not fixable from the mod:
- Hover-scaled item width +1 GUI px and lighter shading: Java uses the vanilla oversized-item renderer above 16 px.
- Backdrop darkness: Horizon vanilla uniform `rgba(16,16,16,160)` vs Java gradient.
- Shift-click flight: Java hides the flying copy for one frame before arrival; Horizon does not (untimed observation).
- Untimed effects (see section 2) may hide timing differences; experience/armor timed run was inconclusive.
Details: `docs/VISUAL_COMPARISON.md`.

## 7. Frame comparisons and evidence

| Comparison | Java | Horizon | Analysis |
| --- | --- | --- | --- |
| Window (tick-aligned) | `target/java-ref/java-window-v2`, ticks `java-window-t3` | `target/runs/alpha5-e-win`, vanilla `alpha5-e-win-off` | `target/parity/window-e/window.png/.csv` |
| Items before/after fix | `target/java-ref/java-items-v/frames` | `target/runs/alpha5-e-items`, `alpha5-f-items`, `alpha5-f-items-nohover` | `target/parity/items-e`, `items-f`, `items-f-nohover` |
| HUD (partial) | `target/java-ref/java-hud-v/frames` | `target/runs/alpha5-f-hud/visual/frames` | `target/parity/hud-f/hud.png/.csv` |
| Earlier untimed | `alpha2-items-final`, `alpha3-hud-java`, `alpha4-java`, `java-motion2` | `alpha2-final-items`, `alpha3-b-hud`, `alpha4-a-overlays`, `alpha5-b-motion` | `docs/VISUAL_COMPARISON.md` |

(`target/` is not in the zip; it stays on this machine.)

## 8. Tests and benchmarks

- `./scripts/cargo.ps1 test`: 33 passed. `./scripts/cargo.ps1 clippy --all-targets '--' -D warnings`: clean (2026-12-05).
- Native build `alpha5-f`: success (`native-0b14f8a-f68ea11a375c`, 125 s).
- Benchmarks: `docs/BENCHMARKS.md`. Whole-process CPU is dominated by noise; HUD span +0.214 ms/frame with effects (alpha.3).
  Not rerun after the alpha.5 rework.

## 9. Commands (PowerShell 7, project root)

```powershell
./scripts/cargo.ps1 test
./scripts/cargo.ps1 clippy --all-targets '--' -D warnings
./scripts/build-native.ps1 -Candidate alpha5-g            # new name after every source change (-Resume reuses stale staged sources)
./scripts/build-native.ps1 -Candidate alpha5-g-smooth -Extra <smooth scrolling package dir>   # combined build
./scripts/start-test-client.ps1 -Candidate alpha5-g -Name run1 [-Setting key=value] [-Probe] [-Vanilla] [-DisableTween]
./scripts/run-ctl.ps1 -Candidate alpha5-g -Name run1 -Fresh -Stop -Commands 'open-inventory; sleep 1; screenshot x.png'
./scripts/measure-close.ps1 -Candidate alpha5-g -Name close -Fresh [-Vanilla]
./scripts/parity/capture-horizon.ps1 -Candidate alpha5-g -Name items -Scenario items -Fresh -Stop   # window|items|hud|overlays
./scripts/parity/run-reference-items.ps1 -Scenario items -Name java-items-w -Width 960 -Height 540 -GuiScale 2 -MaxFps 60 [-Set enableCloseWindow=true]
./scripts/parity/analyze-window.ps1 -Java <frames> -Horizon <frames> -Out target/parity/<name>
./scripts/parity/analyze-items.ps1 -Java <frames> -Horizon <frames> -Out target/parity/<name>
./scripts/parity/analyze-frames.ps1 -Scenario hud -Java <frames> -Horizon <frames> -Out target/parity/<name>
./scripts/parity/run.ps1                                   # easing parity against the Java implementation
./scripts/bench.ps1 -Candidate alpha5-g -Baseline alpha3-final -IncludeDisabled -Profile -Rounds 2 -Cycles 12 -Seed 574
```

Settings for test runs are files in `target/runs/<candidate>-<name>/visual/horizon-mods/.horizon-mod-data/gui_tween/<key>`
(`-Setting key=value`). Keys are listed in `src/host_native.rs` (`flag(...)`, `num(...)`).

## 10. Paths

- Horizon SDK/toolchain: project-local launcher home `target/launcher-home` (`native/sdk`, `native/source/0b14f8a...` =
  pinned Horizon source, `rust`, `cargo`); SDK mirror and launcher 0.2.78 references in
  `C:\Users\admin\Desktop\smooth scrolling port` (read-only); fallback launcher `%LOCALAPPDATA%\Programs\Horizon Launcher\horizon-launcher.exe`.
  Launcher cache `C:\ProgramData\horizon-launcher-0cc32312`.
- Upstream Java source: `upstream/GUI-Tween/` (pinned `574b438`, read-only, git-ignored).
- Java reference: Prism instance `%APPDATA%\PrismLauncher\instances\GUI-Tween-Reference` (Minecraft 26.3 + NeoForge
  26.3.0.119, only profile we may use); mod jars `target/java-ref/mods`; default config
  `target/java-ref/guitween-client.default.toml`; portable Prism 11.1.1 in `target/tools-ext/`.
  Each Java run is isolated in `target/java-ref/<name>`.
- Test profiles: `target/runs/<candidate>-<name>/` (standalone client, control socket, temporary world, `visual/`).
- Latest working package: `target/builds/alpha5-f/alpha5-f.hmod` (SHA256 `42E9C0FF6B91A1558693BE68E6708675A6A9373CFF81687AEDBF7B13968E794E`).

## 11. Limitations, known issues, dead ends

See `docs/SDK_LIMITATIONS.md`. Do not repeat:
- Cancelling the close key to keep the screen open during the close animation: blocks control for ~450 ms. Use the ghost.
- `build-native.ps1 -Resume` after source edits: it reuses the stale staged sources. Use a new candidate name.
- Synchronous PNG writes in the Java fixture: they stretch frames to ~100 ms and distort GUI Tween timing.
- Escape in the Java fixture through `KeyEvent(256)` (GLFW) or `27`: no effect; use `InputConstants.KEY_ESCAPE`.
  Java 26.3 mouse buttons are SDL (left = 1).
- Passing `-Dname=$value` built with `.ToLower()` on the whole string lowercases the flag name.
- PowerShell: `Measure` is an alias of `Measure-Object`; `,` binds tighter than `/`; quote `'--'` for `cargo.ps1`;
  `Add-Type` C# cannot reference `System.Drawing.Bitmap` under PowerShell 7 (load pixels in PowerShell, pass `int[]`).
- Grepping `target/launcher-home` recursively (huge) or rebuilding Horizon / re-fetching SDKs.
- The Java fixture occasionally exits silently right after setup (cause unknown); rerun with a new `-Name`.
- Long-running Horizon clients show ~100 ms close latency; measure with fresh clients.
- `capture-horizon.ps1` fails if the run directory already exists; use a new `-Name`.

## 12. Where to continue

1. HUD recapture with chat hidden (scripts already changed):
   `./scripts/parity/run-reference-items.ps1 -Scenario hud -Name java-hud-w -Width 960 -Height 540 -GuiScale 2 -MaxFps 60`,
   `./scripts/parity/capture-horizon.ps1 -Candidate alpha5-f -Name hud2 -Scenario hud -Fresh -Stop -Setting 'hud_zoom_rewind=true'`,
   `./scripts/parity/analyze-frames.ps1 -Scenario hud -Java target/java-ref/java-hud-w/frames -Horizon target/runs/alpha5-f-hud2/visual/frames -Out target/parity/hud-g`.
   Review experience, armor, attack and use; fix mismatches in `src/hotbar.rs` / `src/hud_native.rs`.
2. Overlays timed: Java `-Scenario overlays`, Horizon `-Scenario overlays` (check that `key t tap` opens chat), analyze with `-Scenario overlays`.
3. Add a `motion` scenario to `capture-horizon.ps1` (Java side exists) and compare flight/shake/place/quick-craft.
4. Regression at 30, 60 and 144+ FPS (`-MaxFps` on both capture scripts), creative inventory, Smooth Scrolling combined build.
5. Remaining features (section 3), then `bench.ps1` on the new candidate, docs, and a new local tag only with approval.
