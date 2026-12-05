# Visual comparison with the original GUI Tween (Java)

Date: 2026-12-05. Reference: GUI Tween 3.4.2 (NeoForge, Minecraft 26.3, Prism instance `GUI-Tween-Reference`, see `docs/PROGRESS.md`).
Port: candidate `alpha2-n` in Horizon (Minecraft 26.3 data).

## Method
- Java: `scripts/java-input.ps1` sends keys/clicks to the game window and captures frame bursts (`burst N PREFIX`,
  ~16 ms per frame, file names carry ms since the burst started). GUI scale 2.
- Horizon: `horizon-ctl script` with consecutive `screenshot` commands (~45 ms per frame, timestamps from file write time,
  so about +-40 ms uncertainty). GUI scale 1.
- `scripts/panel-track.ps1` finds the top edge of the container panel per frame; offsets are converted to GUI pixels.
- Both clients use identical defaults (checked against the generated `guitween-client.toml`): open move Y 50 / 6 ticks
  OutBack, gradient 8 ticks InOutSine, close move Y 300 / 6 ticks InOutSine, hover 1.2 / 4 ticks, tooltip 6 ticks OutCirc,
  click 1.2 / 0.2 / 5 ticks, output 5 ticks OutBack, drag 15 deg / 8 / 26 / 0.25.

## Results
| Effect | Java 3.4.2 | Port | State |
| --- | --- | --- | --- |
| Open slide | +50 -> overshoot -5 GUI px at ~0.6 of 6 ticks -> rest; matches OutBack theory within 2 px | same shape and overshoot (-5 px); curve consistent within capture timing error | visually compared |
| Open fade | panel sprite opaque from the first frame; only items and text fade (upstream `pushAlpha`) | **was**: whole panel faded (alpha.1 bug). **Fixed in alpha.2**: only text and item models fade | visually compared after fix |
| Close slide | 300 GUI px down over 6 ticks InOutSine (fit: +53 vs theory +53 at 0.28) | same (fit: +254 vs theory +258) | visually compared |
| Crafting result | grows from small to full in ~100-150 ms (OutBack) | grows from small to full (bbox 7x9 -> 14x15 -> 14x14) | visually compared (qualitative) |
| Carried item | tilted while moving (drag sway) | implemented (DragTween port); not frame-compared | implemented |

## Findings outside the port
- GUI Tween 3.4.2 ships `enableCloseWindow = false` by default, although the pinned source defines `true`.
  Since alpha5-f the port uses the shipped default (`false`); comparisons enable it on both sides.
- Smooth Swapping 0.9.11 exists only for Java/NeoForge/Fabric; there is no Horizon build, so compatibility inside Horizon
  cannot be tested.

## Chest stack frame sequences

Horizon `alpha2-final`: `target/runs/alpha2-final-items/visual`. Java 3.4.2: `target/java-ref/alpha2-items-final/frames`, captured with `scripts/parity/run-reference-items.ps1 -Name alpha2-items-final`. The Java fixture drives the inventory within the game and reads its framebuffer. GUI scales were 1 in Horizon and 2 in Java.

| Effect | Java | Horizon |
| --- | --- | --- |
| Hover scale | Chest model grows from about 11 × 12.5 to 13 × 15 GUI px | Chest model grows from 12 × 13 to 14 × 15 GUI px |
| Tooltip | Chest text fades in over the captured sequence and reaches full opacity | Chest text fades in and reaches full opacity; screen layout places it at a different offset |
| Pickup pulse | Chest grows from 15 to 17.5 GUI px high and returns to 15 | The first two captured frames grow from about 15 to 17 GUI px high; the held stack then returns to rest |
| Sway and spring | Pointer step tilts the stack; the model returns to its upright shape by the later frames | Same visible tilt and return. The stack remains attached to the pointer and can be placed in another slot |

These are frame-sequence comparisons. Screenshot intervals varied and the cursor travel was not pixel-identical between clients. The captures resolve direction, amplitude at the sampled frames and the settled pose. They do not establish numerical curve or per-frame timing parity.

## Alpha.3 HUD

The Java fixture ran with `-Scenario hud` and captured `target/java-ref/alpha3-hud-java/frames`. Horizon captures are in `target/runs/alpha3-b-hud/visual` and `target/runs/alpha3-rewind-static/visual`. Compare at GUI scale 2 in Java and 1 in Horizon.

| Effect | Frame comparison |
| --- | --- |
| Selected item and name | Both runs enlarge the newly selected item and settle it; the name rises and fades in as selection changes. The Java rewind trace shows the previous item returning toward rest during the next selection, as does the opt-in Horizon trace. |
| Attack and item use | The sword rotates around its centre and settles. The bow grows while drawn and returns after release in both runs. |
| Experience | The new number begins oversized and shrinks to the steady number in both runs. |
| Armor | The new filled icons scale down after equipping. Removing the chestplate keeps the old icons briefly, shakes them and clears the row. |
| Empty hand | Both runs shake the frame on losing the last item in the selected slot. Horizon's selector moves about 2 GUI px in the early captures. |
| Smooth Scrolling static mode | In the combined Horizon run, the selected frame stays centred while the slots travel underneath it on wheel wrap in both directions. The GUI Tween item transforms follow their items. |

This comparison covers the effect phases and steady poses. Game timing, capture intervals and renderer sampling differed, so the traces do not establish numerical frame-by-frame equality.

## Remaining visual comparisons

Same-item shake and quick-craft are outside this candidate's implemented coverage.

## Alpha.4 chat and boss bars

Java GUI Tween 3.4.2 ran with `scripts/parity/run-reference-items.ps1 -Scenario overlays -Name alpha4-java`. The Horizon candidate `alpha4-a` ran with seed 574. The corresponding runs are `target/java-ref/alpha4-java/frames`, `target/runs/alpha4-a-overlays/visual` and `target/runs/alpha4-a-focused/visual`. Widths below are GUI pixels, with the Java framebuffer measurements divided by its GUI scale of two.

| Effect | Java | Horizon |
| --- | --- | --- |
| Chat panel | The input panel enters from below the bottom edge and reverses on Escape | Same direction and settled panel. Escape preserves the normal draft behavior, and Enter sends exactly one message while the saved visual panel closes |
| New message | The message emerges from the left with partial brightness and settles at the right edge near x = 155.5 | The identical message passes x = 97 in an early visible frame, then settles at x = 155. Peak glyph channel value rises from 146 through 203 and 249 to 255 |
| Boss appearance | Sampled widths 8, 33, 67, 101, 130, 157, 175, 182 | Sampled widths 10, 32, 64, 96, 132, 156, 174, 182 |
| Boss removal | Sampled widths 182, 171, 140, 98, 49, 9, 0 | Sampled widths 182, 160, 110, 52, 16, 0 |
| Boss hurt | Progress falls from full to 20%; the sprite shifts by about a GUI pixel while the title holds its position | Same fill change and one-pixel shift in the captured frames; the title remains centred |

Commands passed through the local server. Their arrival and screenshot timing varied between the clients. The samples compare motion, visible extent and final layout. Exact per-frame timing remains unresolved.

## Alpha.5 container item motion

Java 3.4.2: `target/java-ref/java-motion2/frames` (`run-reference-items.ps1 -Scenario motion`, GUI scale 2). Horizon `alpha5-b`: `target/runs/alpha5-b-motion/visual` (GUI scale 1).

| Effect | Frame comparison |
| --- | --- |
| Shift-click flight | Both move the stick and its count diagonally from hotbar slot 2 to the first main slot over about 6 ticks. Java hides the copy for one frame just before arrival; Horizon does not. |
| Place pulse | Both start the placed planks enlarged (about 1.2x) and return to rest within about 4 ticks. |
| Same-item shake | Both jitter the matching stack by a few pixels after about 0.4 s of carrying. |
| Swap and quick-craft | Horizon only: the swapped stack flies to its new slot, and the drag split slots pulse from 16x17 to 14x15 px. |

Screenshot intervals were 40-80 ms, so these frames show direction, amplitude and approximate duration. They do not establish per-frame timing parity.

## Alpha.5 timed comparison (method)

All runs below use GUI scale 2, 960x540, 60 FPS cap, vsync off, identical GUI Tween defaults
(`target/java-ref/guitween-client.default.toml`), and file names `<phase>-<NN>-<ms since input>.png`.

- Java: `scripts/parity/run-reference-items.ps1 -Scenario <items|window|hud|overlays|motion> -Name <run> -Width 960 -Height 540 -GuiScale 2 -MaxFps 60 [-Set key=value]`.
  The fixture (`ReferenceCapture.java`) drives the game in-process; PNG encoding runs on a background pool so captured frames
  stay ~20 ms apart (synchronous writes stretched frames to ~100 ms and distorted GUI Tween's per-frame clock).
  For `window` it writes `frames/ticks.csv` with `GUITweenUtility.openScreenTick/closeScreenTick` per frame.
  A frame shows the counters of the previous frame (upstream advances them after drawing).
- Horizon: `scripts/parity/capture-horizon.ps1 -Candidate <c> -Name <n> -Scenario <items|window|hud|overlays> -Fresh -Stop [-Probe] [-Setting k=v]`.
  Stamps are control-socket reply times; the analyzers subtract a calibrated 38 ms screenshot latency.
  With `-Probe` (`GUI_TWEEN_PROBE`), pixel (2,2) carries open/close ticks x 20 (R = open, G = close, B = 200 marker; alpha5-e used R = marker).
- Analysis: `analyze-window.ps1` (panel dy, item opacity, backdrop), `analyze-items.ps1` (chest bbox, tooltip text),
  `analyze-frames.ps1` (generic probes for HUD/overlays: bbox, area, brightness and distance to the settled frame). Each writes CSV and PNG charts.

## Alpha.5 window (tick-aligned)

Java `target/java-ref/java-window-v2` (frames) + `java-window-t3` (`ticks.csv`, no screenshots), with `enableCloseWindow = true`.
Horizon `target/runs/alpha5-e-win` (probe), vanilla baseline `target/runs/alpha5-e-win-off`. Result: `target/parity/window-e/window.png`, `window.csv`.

| Effect | Result |
| --- | --- |
| Open slide | Same OutBack curve over 6 ticks, overshoot about -5 GUI px |
| Item/text fade | Same InOutSine opacity curve, starting from alpha 0 |
| Close slide | Same 300 px InOutSine slide over 6 ticks |
| Close during opening | Both close from the rest pose (upstream `startCloseWindowTween`), not from the current pose |
| Backdrop | Same fade timing. Absolute darkness differs: Horizon's vanilla backdrop is a uniform `rgba(16,16,16,160)`, Java 26.3 a gradient `0xC0101010 -> 0xD0101010` (vanilla difference) |

## Alpha.5 items (timed)

Java `target/java-ref/java-items-v/frames`; Horizon `target/runs/alpha5-e-items` (before fixes) and `target/runs/alpha5-f-items` (after);
hover-scale-off control `target/runs/alpha5-f-items-nohover`. Results `target/parity/items-e`, `items-f`, `items-f-nohover`.

| Effect | Java | Horizon alpha5-f | State |
| --- | --- | --- | --- |
| Hover scale | 11x12.5 -> 13x15 GUI px | 11x12.5 -> 14x15 | Height equal; width +1 px from rasterisation (Java draws items above 16 px through the vanilla oversized-item renderer, with different lighting; Horizon re-rasterises the geometry with a nearest sampler). Not fixable in the mod |
| Hover start | growth visible from ~170 ms; Java frames 55 -> 143 ms show a hitch | growth from the first frame | Start latency not comparable because of the Java hitch |
| Tooltip | background opaque from the first frame, text fades | was: whole tooltip faded. Fixed: text-only fade | fixed |
| Placed under pointer | stack shrinks back to 11x12.5 by ~190 ms | was: kept 14x15. Fixed: shrinks by ~190 ms | fixed |
| Click pulse | peak 15x17.5 at 76 ms -> 13x15 | peak 15x17 at 92 ms -> 13-14x15 | matches within a frame |
| Drag sway | width peak 15.5 at 86-124 ms, settles 13-14 | width peak 15.5 at 70-133 ms, settles 14 | matches |

## Alpha.5 HUD (timed, partial)

Java `target/java-ref/java-hud-v/frames`, Horizon `target/runs/alpha5-f-hud/visual/frames`, analysis `target/parity/hud-f/hud.png`, `hud.csv`.

| Effect | Result |
| --- | --- |
| Selected item zoom | Width 25 -> 27.5 GUI px, settled at ~145-170 ms in both |
| Zoom rewind (opt-in) | Same shape; Horizon's rewind took longer because its select step lasted ~250 ms instead of 160 ms (rewind runs the zoom ticks backwards, as upstream). Select step shortened to 3 frames for the rerun |
| Empty-hand shake | +-1 GUI px in x, +-1.5 in y, ends at ~370 ms in both |
| Attack, use, release | Curves recorded in the chart, both settle at similar times; not reviewed in detail |
| Experience, armor | Inconclusive: command feedback in chat animated over the probe regions. Both fixtures now hide chat for the `hud` scenario; recapture pending |

Backgrounds differ between the two worlds (Java faces a wall, Horizon tree leaves), so probes use colour classes over the
hotbar and distance to each client's own settled frame.

## Remaining timed comparisons

Overlays (chat, boss bars), container motion (flight, shake, place pulse, quick-craft), output bounce, creative inventory,
30 and 144+ FPS runs. Scenarios `overlays` exist in both capture scripts; `motion` exists only on the Java side.