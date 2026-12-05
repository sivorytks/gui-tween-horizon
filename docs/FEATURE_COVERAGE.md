# Feature Coverage

Status values: not started / implemented / functionally verified / visually compared / parity verified.
"Timed" means compared with GUI Tween 3.4.2 at the same GUI scale (2), resolution (960x540) and FPS cap (60) with frames
stamped relative to the input (see `VISUAL_COMPARISON.md`). Source: upstream README and `IGUITweenConfig` at the pinned commit.
Horizon maps every container (chest, furnace, crafting...) to `Screen::Inventory`, plus `Screen::Creative`.
State as of candidate `alpha5-f` (2026-12-05).

| Area | Feature | Upstream toggle | Status |
| --- | --- | --- | --- |
| Window | Open slide + item/text fade, backdrop fade | `enableWindow` | visually compared, timed and tick-aligned (OutBack slide, InOutSine fade, backdrop curve) |
| Window | Close slide + fade, close interrupting an open | `enableCloseWindow` (default **off**, as shipped 3.4.2) | visually compared, timed and tick-aligned; drawn from a vertex snapshot after the real close, so control returns at once |
| Window | Control after close | - | functionally verified: close-to-control latency equal to vanilla Horizon (46-50 vs 46-55 ms) |
| Window | Per-screen exclusion | `disableNames` | implemented as two toggles (inventory/containers, creative); Horizon exposes no per-class screen names |
| Window | Debug window (screen name label) | `enableDebugWindow` | not ported |
| Window | JEI/REI/EMI panel animation | `enableJei` | not applicable: no such interfaces in Horizon |
| Items | Tooltip fade-in | `enableTooltip` | visually compared, timed; text-only fade fixed in alpha5-f to match rendered Java frames |
| Items | Hover scale | `enableHover` | visually compared, timed; height equal (30 px), width 28 vs 26 px from renderer rasterisation (see SDK limitations) |
| Items | Hover reset when a stack is placed under the pointer | `enableHover` | visually compared, timed (fixed in alpha5-f) |
| Items | Click pulse, carried scale | `enableClickItem` | visually compared, timed (peak 15x17 GUI px in both) |
| Items | Drag sway + spring | `enableDrag` | visually compared, timed (width peak 15.5 in both, same settle) |
| Items | Output-slot bounce (200, 302, 650) | `enableOutput` | visually compared for crafting result (untimed); furnace and anvil functionally verified |
| Items | Same-item shake | `enableSameItem` | visually compared (untimed) |
| Items | Quick-craft pulse | `enableQuick` | functionally verified in Horizon (Java reference not captured) |
| Items | Shift-click / swap flight | `enableMove` | visually compared (untimed) |
| Items | Arrival punch after a flight | `enableFinish` | visually compared (untimed) |
| Items | Place pulse | `enablePickup` | visually compared (untimed) |
| Items | PICKUP_ALL (double click) fly-to-cursor; destination keeps old contents until arrival | `enableMove` | not ported |
| Input | Cursor and click targets during the window slide | - | functionally verified |
| Hotbar | Selected item zoom | `enableHoldItem` | visually compared, timed (width 25 -> 27.5 GUI px over ~150 ms in both) |
| Hotbar | Zoom rewind | `enableHoldZoomTransition` (default off) | visually compared; timed run shows rewind length follows the zoom-in time, as upstream |
| Hotbar | Selected name entrance | `enableSelectedItemName` | visually compared (untimed) |
| Hotbar | Attack rotation, item use scale | `enableAttack`, `enableUse` | visually compared; timed curves recorded, not yet reviewed in detail |
| Hotbar | Empty hand shake | `enableLack` | visually compared, timed (+-1 GUI px x, +-1.5 y, ends ~370 ms in both) |
| Hotbar | Selector movement and wheel wrap | `enableSelectMove` | functionally verified; Smooth Scrolling owns the selector in combined builds |
| HUD | Experience number, armor | `enableExp`, `enableArmor` | visually compared (untimed); timed run polluted by chat feedback, recapture pending |
| Chat | Panel open/close, new message slide | `enableChat`, `enableCloseChat`, `enableChatComp` | visually compared (untimed); Escape/Enter functionally verified |
| Boss bar | Show, hide, hurt shake | `enableBossShow`, `enableBossHide`, `enableBossHurt` | visually compared (untimed) |
| Easing | 31 easing types | - | parity verified (31 x 201 samples, < 1e-6) |
| Data | `window_slots` JSON | - | not applicable: Horizon reports slot ids and positions directly |
| Config | Toggles for every effect; offsets, durations, scales for window, hover, click, drag, output, chat and boss | - | implemented in the Horizon settings page; eases and several per-effect durations/strengths (HUD, item motion) are fixed at upstream defaults |
| Compat | Smooth Scrolling 0.1.0-rc.3 | - | functionally verified in combined alpha.3 builds; not rechecked on alpha5-f |
| Compat | Other Horizon packages (jade, resourcify, zoom) | - | not tested: packages not cached; needs a download |

## Parity summary

Confirmed by timed frame comparison (same scale, resolution, FPS):
window open, close, close-from-rest on interrupt, backdrop fade curve, tooltip text fade, hover scale (within 1 px),
hover reset after placing, click pulse, drag sway, selected item zoom, empty-hand shake.

Compared only qualitatively or untimed (need a timed check):
output bounce, same-item shake, quick-craft, flight, place pulse, selected name, attack, use, experience, armor,
chat open/close/message, boss show/hide/hurt, Smooth Scrolling combination, behaviour at 30 and 144+ FPS.

Not ported: debug window, PICKUP_ALL fly-to-cursor with destination fake item, ease selection in settings.
