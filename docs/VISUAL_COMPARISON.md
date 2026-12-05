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
  The port keeps the pinned source default (`true`); the reference instance config was switched to `true` for comparison.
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

## Remaining visual comparisons

The alpha.3 HUD captures verify behavior in Horizon. Comparison with the running Java HUD and the combined build's static selector setting remain open. Same-item shake and quick-craft are outside this candidate's implemented coverage.
