# Feature Coverage

Status values: not started / implemented / functionally verified / visually compared / parity verified.
"Timed" means compared with GUI Tween 3.4.2 at the same GUI scale (2), resolution (960x540) and FPS cap (60) with frames
stamped relative to the input (see `VISUAL_COMPARISON.md`). Source: upstream README and `IGUITweenConfig` at the pinned commit.
Horizon maps every container (chest, furnace, crafting...) to `Screen::Inventory`, plus `Screen::Creative`.
State as of candidate `beta1-final` (`0.1.0-beta.1`, 2026-12-05).

| Area | Feature | Upstream toggle | Status |
| --- | --- | --- | --- |
| Window | Open slide + item/text fade, backdrop fade | `enableWindow` | visually compared, timed and tick-aligned at 30, 60 and 144 FPS (OutBack slide, InOutSine fade, backdrop curve) |
| Window | Close slide + fade, close interrupting an open | `enableCloseWindow` (default **off**, as shipped 3.4.2) | visually compared, timed and tick-aligned at 30, 60 and 144 FPS; drawn from a vertex snapshot after the real close, so control returns at once |
| Window | Control after close | - | functionally verified on `beta1-a`: close-to-control latency 50-65 ms (moving 50-81 ms) vs vanilla Horizon 46-55 ms |
| Window | Per-screen exclusion | `disableNames` | implemented as two toggles (inventory/containers, creative); Horizon exposes no per-class screen names |
| Window | Debug window (screen name and slot index overlay) | `enableDebugWindow` | visually verified in survival inventory and creative (`debug_window`, red id at `leftPos+12, topPos-10` / `-30` creative + red slot indices) |
| Window | JEI/REI/EMI panel animation | `enableJei` | not applicable: no such interfaces in Horizon |
| Items | Tooltip fade-in | `enableTooltip` | visually compared, timed; text-only fade matches rendered Java frames |
| Items | Hover scale | `enableHover` | visually compared, timed; height equal (30 px), width 28 vs 26 px from renderer rasterisation (see SDK limitations) |
| Items | Hover reset when a stack is placed under the pointer | `enableHover` | visually compared, timed (both stationary pointer and fast move+click fixed in `alpha5-g`) |
| Items | Click pulse, carried scale | `enableClickItem` | visually compared, timed (peak 15x17 GUI px in both) |
| Items | Drag sway + spring | `enableDrag` | visually compared, timed (width peak 15.5 in both, same settle) |
| Items | Output-slot bounce (200, furnace-only 302, 650) + add punch | `enableOutput` | visually compared, timed for crafting result (`motion-g2`); chest slot `302` non-bounce, furnace `302`, anvil `650`, and villager trading (`merchant` `650`) verified in `beta1-a-containers2` |
| Items | Same-item shake | `enableSameItem` | visually compared, timed (`motion-g2`: 400 ms delay, ~400 ms shake, peak diff 145 vs 145.8) |
| Items | Quick-craft pulse | `enableQuick` | visually compared, timed (`motion-g2`: 1.2x->1.0x over 4 ticks) |
| Items | Shift-click / swap flight (1.2x flying scale + mid-flight swap rewind) | `enableMove` | visually compared, timed (`motion-g2`: exact curve and 14x14 flying scale match with Java) |
| Items | Arrival punch after a flight (non-empty destination only) | `enableFinish` | visually compared, timed (`motion-g2`) + visually verified on non-empty destination (`alpha5-g-features2`) |
| Items | Place pulse | `enablePickup` | visually compared, timed (`motion-g2`: 16.5x17.5 -> 14x14 over 4 ticks, superimposed on Java) |
| Items | PICKUP_ALL (double click) fly-to-cursor; destination fake item | `enableMove` | functionally & visually verified in Horizon (`alpha5-g-features2`: multi-stack fly-to-cursor, destination keeps old stack until arrival) |
| Input | Cursor and click targets during the window slide | - | functionally verified |
| Hotbar | Selected item zoom | `enableHoldItem` | visually compared, timed (`hud-g`: width 25 -> 27.5 GUI px over ~150 ms in both) |
| Hotbar | Zoom rewind | `enableHoldZoomTransition` (default off) | visually compared, timed (`hud-g`: rewind runs zoom ticks backwards as upstream) |
| Hotbar | Selected name entrance | `enableSelectedItemName` | visually compared, timed (`hud-g`: rise 5 px over 4 ticks, fade over 6 ticks) |
| Hotbar | Attack rotation, item use scale | `enableAttack`, `enableUse` | visually compared, timed (`hud-g`: 2-peak clockwise attack over ~314 ms; bow +0.2 hold and -0.2 undershoot release) |
| Hotbar | Empty hand shake | `enableLack` | visually compared, timed (`hud-g`: +-1 GUI px x, +-1.5 y, ends ~370 ms in both) |
| Hotbar | Selector movement and wheel wrap | `enableSelectMove` | functionally verified; Smooth Scrolling owns the selector in combined builds |
| HUD | Experience number, armor | `enableExp`, `enableArmor` | visually compared, timed (`hud-g`: pixel-exact XP 40x19.5 -> 7.5x4.5 -> 10x6 over 200 ms; armor up 1.5->1.0 and down shake 4 ticks) |
| Chat | Panel open/close, new message slide | `enableChat`, `enableCloseChat`, `enableChatComp` | visually compared, timed (`overlays-g2`: open 4/6 ticks, ghost close at 1.2x speed, new message slide+fade) |
| Boss bar | Show, hide, hurt shake | `enableBossShow`, `enableBossHide`, `enableBossHurt` | visually compared, timed (`overlays-g2`: show 10 ticks, hide 6 ticks, hurt shake 4 ticks after 100 ms progress lerp) |
| Easing | 31 easing types | - | parity verified (31 x 201 samples, < 1e-6, 5772 bit-exact) |
| Data | `window_slots` JSON | - | not applicable: Horizon reports slot ids and positions directly |
| Config | All toggles, `style` presets (`Default`/`Simple`/`Complete`), in-game Reset, all 23 easing selectors (`SettingSpec::choice`), tooltips, and all upstream numeric durations/strengths/scales | `style`, all upstream keys | functionally & visually verified in-game (`beta1-a-settings-ui`, `beta1-final-clean-profile`); JEI and per-class `disableNames` excluded as non-applicable |
| Config | Settings views and DonationAlerts footer | Horizon port additions | verified in-game on Nightly 2026-11-18 and 2026-11-22 (`beta2-pin-settings`, `beta2-f1bb-settings2`) |
| Compat | Smooth Scrolling `0.1.0` (published stable, `0b14f8a`) | - | visually & functionally verified on `beta1-smooth-010` (normal + `Static Selector = true` + Universal Smooth Scrolling on GUI Tween settings page, no double animations) |
| Compat | Zoom (`zoom-3.0.3.hmod`), Jade, Resourcify | - | `zoom-3.0.3.hmod` loads alongside GUI Tween without crashes/interference (`beta1-a-with-zoom`), but targets `f00125f` WASM ABI (`3.0.0` for `0b14f8a` returned 404); Jade and Resourcify are not present in Horizon's official `horizon-index.json` catalog (218 mods) — not claimed |

## Parity summary

Confirmed by timed frame comparison (same scale 2, 960x540, 60 FPS):
window open, close, close-from-rest on interrupt (also verified at 30 and 144 FPS), backdrop fade curve, tooltip text fade,
hover scale (within 1 px), hover reset after placing, click pulse, drag sway, shift-click & swap flight (1.2x scale),
arrival punch gating, place pulse, same-item shake, quick-craft pulse, output bounce, selected item zoom + rewind,
selected item name, attack rotation, item use/release, empty-hand shake, experience level, armor equip/remove,
chat open/close/message, boss bar show/hide/hurt.

Verified visually/functionally in Horizon (no timed Java frame trace):
`PICKUP_ALL` fly-to-cursor, destination fake item on partial-stack merge, output-slot `add` punch, Debug Window (survival + creative + all containers),
all container types (single/double chest with slot `302` fix, barrel `ContainerSig` switch, crafting table, furnace smelt, anvil, villager trading `merchant`),
rapid stress sequence with exact inventory conservation (0 duplication/desync), in-game settings UI + `Style` presets + Reset,
multi-FPS/resolution/GUI-scale matrix (`960×540 / GUI 1 / 30 FPS`, `1280×720 / GUI 2 / 60 FPS`, `1280×720 / GUI 3 / 144 FPS`),
and published stable Smooth Scrolling `0.1.0` (normal, static selector, and Universal Smooth Scrolling).

Not applicable in Horizon (documented, not faked):
JEI/REI/EMI panel (`enableJei`), per-class `disableNames`, `window_slots` JSON datapack.
