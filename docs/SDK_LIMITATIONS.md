# SDK Limitations

Pinned SDK: Horizon `0b14f8a` (nightly 2026-11-18, Minecraft 26.3). Record only confirmed limitations, with the evidence path.

Evidence root: `C:\Users\admin\Desktop\smooth scrolling port\references\horizon\0b14f8a-sdk` (`api/points.json`) and `...\0b14f8a-source` (Horizon source).

| Date | Limitation | Evidence | Workaround |
| --- | --- | --- | --- |
| 2026-12-04 | Public typed hook points that take a `HudBatch` have no API type (`api_refusal`): `draw_screen_with_pre_hook`, `draw_screen_with_post_hook`, `draw_screen_phase`, `draw_slot_item`. The safe `mod_api` hooks cannot transform screen geometry. | `api/points.json` entries with `api_refusal` | Use native mixins (`[[native.mixin]]` in `horizon-mod.toml`) that bind `&mut HudBatch`, as the Smooth Scrolling port does. |
| 2026-12-04 | `ScreenView` (public hook payload) exposes only id, menu, title, rect, slots, mouse, partial_tick; no transform/alpha control. | `api-source/crates/horizon-mod-vocab/src/built.rs:131` | Same native mixin route. |

## Findings that shape the design (not limitations)
- `HudBatch.vertices: Vec<HudVertex>` (`pos`, `uv`, `color` ABGR u32, `depth`); an effect can record `vertices.len()` before a draw and translate / fade the vertices appended since. `blends` ranges and `blur_at` index into that vector.
- Candidate mixin targets (all in `points.json`): `screen_backgrounds::draw_screen_with_pre_hook/post_hook` (whole screen), `inventory_slots::draw_slot_item/draw_item/draw_carried`, `stations::draw_tooltip_lines`, `native_client_screens::close_screen`, `Game::close_container`, `native_hooks::set_screen`, `native_gui_layer_pre/post` (HUD layers), `chat::draw_chat`.
- Cursor/hit testing in Horizon is independent of the vertex transform, so slot hit areas stay at the final (untransformed) position; must be verified in game.

## Still unknown
Cancelling `close_screen` to run a close animation, item-slot hover scale without double draw, config UI beyond `SettingSpec`.
