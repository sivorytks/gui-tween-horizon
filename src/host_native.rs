// SPDX-License-Identifier: MIT
// Compiled into the options module by the pinned Horizon SDK.
use super::{Game, Screen};
use gui_tween_core::{
    settings::{self, Settings},
    window::{Frame, WindowState},
};
use horizon_client::hud::{Blend, HudBatch, HudVertex};
use std::{cell::RefCell, time::Instant};
use winit::keyboard::KeyCode;

const MOD_ID: &str = "gui_tween";

#[derive(Default)]
struct Host {
    window: WindowState,
    frame: Option<(Frame, usize)>,
    key: Option<u8>,
    animated: bool,
    epoch: Option<Instant>,
    loaded: bool,
    cache: Option<Frame>,
    shift: (f32, f32),
    desired: (f32, f32),
    /// Where this frame's screen drawing began, when it is recorded for a close animation.
    snap_start: Option<usize>,
    ghost: Ghost,
    /// Clock reading this frame's poses were computed with.
    frame_t: f64,
}

/// The last drawn frame of an animated screen, untransformed. After Escape / the inventory key the real
/// screen closes at once (input goes straight back to the game, as upstream's `MouseHandlerMixin` and
/// `KeyMapping.setAll` arrange) and this copy plays the close animation.
#[derive(Default)]
struct Ghost {
    vertices: Vec<HudVertex>,
    blends: Vec<(std::ops::Range<u32>, Blend)>,
    items: Vec<(usize, usize)>,
    size: [f32; 2],
}

thread_local! { static HOST: RefCell<Host> = RefCell::new(Host::default()); }

/// Upstream animates `AbstractContainerScreen`s; in Horizon those are the inventory and creative screens
/// (every chest, furnace, crafting table... opens as `Inventory`).
fn is_animated(name: &str) -> bool {
    let s = settings::current();
    match name {
        "Inventory" => s.screen_inventory,
        "Creative" => s.screen_creative,
        _ => false,
    }
}

fn load(game: &Game<'_>) {
    let mut s = Settings::default();
    let read = |key: &str| game.stored_setting(MOD_ID, key);
    let flag = |key: &str, slot: &mut bool| {
        if let Some(v) = read(key) {
            *slot = v == "true"
        }
    };
    let num = |key: &str, slot: &mut f32| {
        if let Some(v) = read(key).and_then(|v| v.parse::<f32>().ok()) {
            *slot = v
        }
    };
    flag("enable", &mut s.enable);
    flag("window_open", &mut s.window_open);
    flag("window_close", &mut s.window_close);
    flag("tooltip", &mut s.tooltip);
    flag("hover", &mut s.hover);
    num("window_move_y", &mut s.window_move_y);
    num("window_duration", &mut s.window_move_duration);
    num("close_move_y", &mut s.close_move_y);
    num("tooltip_duration", &mut s.tooltip_duration);
    num("hover_scale", &mut s.hover_scale);
    flag("click", &mut s.click);
    flag("drag", &mut s.drag);
    flag("output", &mut s.output);
    flag("item_same", &mut s.items.same_item);
    flag("item_quick", &mut s.items.quick);
    flag("item_move", &mut s.items.move_item);
    flag("item_finish", &mut s.items.finish);
    flag("item_pickup", &mut s.items.pickup);
    flag("screen_inventory", &mut s.screen_inventory);
    flag("screen_creative", &mut s.screen_creative);
    num("click_scale", &mut s.click_scale);
    num("click_strength", &mut s.click_strength);
    num("click_duration", &mut s.click_duration);
    num("output_duration", &mut s.output_duration);
    flag("hud_zoom", &mut s.hud_zoom);
    flag("hud_zoom_rewind", &mut s.hud_zoom_rewind);
    flag("hud_name", &mut s.hud_name);
    flag("hud_attack", &mut s.hud_attack);
    flag("hud_use", &mut s.hud_use);
    flag("hud_selector", &mut s.hud_selector);
    flag("hud_lack", &mut s.hud_lack);
    flag("hud_experience", &mut s.hud_experience);
    flag("hud_armor", &mut s.hud_armor);
    flag("chat_open", &mut s.overlay.chat_open);
    flag("chat_close", &mut s.overlay.chat_close);
    flag("chat_message", &mut s.overlay.chat_message);
    num("chat_move", &mut s.overlay.chat_move);
    num("chat_fade", &mut s.overlay.chat_fade);
    num("chat_close_speed", &mut s.overlay.chat_close_speed);
    num("message_move", &mut s.overlay.message_move);
    num("message_fade", &mut s.overlay.message_fade);
    flag("boss_show", &mut s.overlay.boss_show);
    flag("boss_hide", &mut s.overlay.boss_hide);
    flag("boss_shake", &mut s.overlay.boss_shake);
    num("boss_show_move", &mut s.overlay.boss_show_move);
    num("boss_show_fade", &mut s.overlay.boss_show_fade);
    num("boss_hide_move", &mut s.overlay.boss_hide_move);
    num("boss_hide_fade", &mut s.overlay.boss_hide_fade);
    num("boss_shake_duration", &mut s.overlay.boss_shake_duration);
    num("boss_shake_strength", &mut s.overlay.boss_shake_strength);
    // Development knob: slow every animation down (used for frame-by-frame inspection).
    if let Some(k) = std::env::var("GUI_TWEEN_TIME_SCALE")
        .ok()
        .and_then(|v| v.parse::<f32>().ok())
        .filter(|k| *k > 0.0)
    {
        for d in [
            &mut s.window_move_duration,
            &mut s.window_gradient_duration,
            &mut s.close_move_duration,
            &mut s.close_gradient_duration,
            &mut s.tooltip_duration,
            &mut s.hover_duration,
        ] {
            *d *= k;
        }
    }
    settings::publish(s);
}

pub fn settings_changed(game: &Game<'_>, owner: &str, _key: &str) {
    if owner == MOD_ID {
        load(game);
    }
}

fn now(h: &mut Host) -> f64 {
    h.epoch
        .get_or_insert_with(Instant::now)
        .elapsed()
        .as_secs_f64()
}

pub fn hud_ticks() -> f32 {
    (HOST.with_borrow_mut(now) * f64::from(TICKS_PER_SECOND)) as f32
}

fn animate_key(h: &mut Host, game: &Game<'_>) -> Option<u8> {
    let key = game.screen as u8;
    if h.key != Some(key) {
        h.key = Some(key);
        h.animated = is_animated(&format!("{:?}", game.screen));
    }
    h.animated.then_some(key)
}

pub fn window_begin(game: &Game<'_>, batch: &HudBatch) {
    let fade_items = HOST.with_borrow_mut(|h| {
        let animated = animate_key(h, game).is_some();
        let s = settings::current();
        h.frame = h.cache.map(|f| (f, batch.vertices.len()));
        h.snap_start = (animated && s.enable && s.window_close).then_some(batch.vertices.len());
        h.snap_start.is_some() || h.cache.is_some_and(|frame| frame.alpha != 1.0)
    });
    ITEMS.with_borrow_mut(|i| {
        i.capture_ranges = fade_items;
        i.slot_fx = None;
        i.item_ranges.clear();
    });
}

pub fn window_end(game: &Game<'_>, batch: &mut HudBatch) {
    flush_pending(batch);
    tooltip_end(batch);
    ITEMS.with_borrow_mut(|i| i.capture_ranges = false);
    if let Some(start) = HOST.with_borrow_mut(|h| h.snap_start.take()) {
        record_ghost(batch, start);
    }
    let frame = HOST.with_borrow_mut(|h| h.frame.take());
    if let Some((frame, start)) = frame.or_else(|| draw_ghost(game, batch)) {
        transform_window(batch, frame, start);
    }
    draw_probe(game, batch);
}

/// Development aid: `GUI_TWEEN_PROBE=1` paints a 4x4 GUI px square at the top left whose colour carries the
/// window animation clock (red = ticks since open x 20, green = ticks since close x 20, blue = 200), so a
/// screenshot can be matched to the animation tick it shows.
fn draw_probe(game: &Game<'_>, batch: &mut HudBatch) {
    static ON: std::sync::OnceLock<bool> = std::sync::OnceLock::new();
    if !*ON.get_or_init(|| std::env::var_os("GUI_TWEEN_PROBE").is_some()) {
        return;
    }
    let (open, close) = HOST.with_borrow(|h| h.window.probe(h.frame_t));
    let channel = |v: Option<f32>| (v.unwrap_or(0.0) * 20.0).clamp(0.0, 255.0) as u32;
    // HUD colours are 0xAABBGGRR.
    let color = 0xff00_0000 | (200 << 16) | (channel(close) << 8) | channel(open);
    batch.fill(&game.gui.atlas, 0.0, 0.0, 4.0, 4.0, color);
}

/// Copies the screen's untransformed geometry (it is replaced every frame, reusing the buffers).
fn record_ghost(batch: &HudBatch, start: usize) {
    let end = batch.vertices.len();
    HOST.with_borrow_mut(|h| {
        let g = &mut h.ghost;
        g.vertices.clear();
        g.vertices.extend_from_slice(&batch.vertices[start..end]);
        g.blends.clear();
        g.blends
            .extend(batch.blends.iter().filter_map(|(range, blend)| {
                let left = range.start.max(start as u32);
                let right = range.end.min(end as u32);
                (left < right).then(|| (left - start as u32..right - start as u32, *blend))
            }));
        g.size = [batch.width, batch.height];
        g.items.clear();
        ITEMS.with_borrow(|i| {
            g.items.extend(
                i.item_ranges
                    .iter()
                    .filter(|&&(s, _)| s >= start)
                    .map(|&(s, e)| (s - start, e - start)),
            );
        });
    });
}

/// After the real close, appends the snapshot in its close pose. Returns the pose and where it starts.
fn draw_ghost(game: &Game<'_>, batch: &mut HudBatch) -> Option<(Frame, usize)> {
    if game.screen == Screen::Inventory || game.screen == Screen::Creative {
        return None;
    }
    HOST.with_borrow_mut(|h| {
        if !h.window.is_closing() {
            return None;
        }
        let s = settings::current();
        let frame = h.window.ghost_frame(h.frame_t, &s)?;
        let g = &h.ghost;
        if g.vertices.is_empty() || g.size != [batch.width, batch.height] {
            h.window.clear_close();
            return None;
        }
        let start = batch.vertices.len();
        batch.vertices.extend_from_slice(&g.vertices);
        let base = start as u32;
        batch.blends.extend(
            g.blends
                .iter()
                .map(|(r, b)| (r.start + base..r.end + base, *b)),
        );
        ITEMS.with_borrow_mut(|i| {
            i.item_ranges.clear();
            i.item_ranges
                .extend(g.items.iter().map(|&(s, e)| (s + start, e + start)));
        });
        Some((frame, start))
    })
}

fn transform_window(batch: &mut HudBatch, frame: Frame, start: usize) {
    let (w, hgt) = (batch.width, batch.height);
    let viewport = [batch.width * batch.scale, batch.height * batch.scale];
    if frame.dx != 0.0 || frame.dy != 0.0 {
        let first = batch
            .blends
            .partition_point(|(range, _)| (range.start as usize) < start);
        for (_, blend) in &mut batch.blends[first..] {
            if let Blend::Depth(scissor) | Blend::DepthGlint(scissor) = blend {
                *scissor = map_scissor(
                    *scissor,
                    viewport,
                    [0.0; 2],
                    1.0,
                    [frame.dx * batch.scale, frame.dy * batch.scale],
                );
            }
        }
    }
    let Some(vertices) = batch.vertices.get_mut(start..) else {
        return;
    };
    ITEMS.with_borrow(|i| animate_window_vertices(vertices, frame, start, w, hgt, &i.item_ranges));
}

fn animate_window_vertices(
    vertices: &mut [horizon_client::hud::HudVertex],
    frame: Frame,
    start: usize,
    w: f32,
    hgt: f32,
    item_ranges: &[(usize, usize)],
) {
    let mut items = item_ranges.iter().copied().peekable();
    for (qi, quad) in vertices.chunks_mut(6).enumerate() {
        let first = start + qi * 6;
        let (mut min_x, mut min_y, mut max_x, mut max_y) = (f32::MAX, f32::MAX, f32::MIN, f32::MIN);
        for v in quad.iter() {
            min_x = min_x.min(v.pos[0]);
            max_x = max_x.max(v.pos[0]);
            min_y = min_y.min(v.pos[1]);
            max_y = max_y.max(v.pos[1]);
        }
        // The dimmed backdrop covers the whole screen: it fades but does not slide.
        let backdrop = min_x <= 0.0 && min_y <= 0.0 && max_x >= w && max_y >= hgt;
        let (dx, dy, k) = if backdrop {
            (0.0, 0.0, frame.dim)
        } else {
            (frame.dx, frame.dy, frame.alpha)
        };
        // Upstream fades items and text only (`pushAlpha`); panel sprites and fills stay opaque.
        while items.peek().is_some_and(|&(_, end)| end <= first) {
            items.next();
        }
        let fades = backdrop || items.peek().is_some_and(|&(begin, _)| begin <= first);
        for v in quad.iter_mut() {
            v.pos[0] += dx;
            v.pos[1] += dy;
            if !fades && v.text != 1 {
                continue;
            }
            let a = ((v.color >> 24) & 0xff) as f32 * k;
            v.color = (v.color & 0x00ff_ffff) | ((a as u32) << 24);
        }
    }
}

/// Returns true to cancel the key: an Escape / inventory key on an animated screen starts the close animation.
pub fn close_key(game: &Game<'_>, key: KeyCode) -> bool {
    let closes = match key {
        KeyCode::Escape => true,
        KeyCode::KeyE => {
            !(format!("{:?}", game.screen) == "Creative" && game.creative_screen.tab().search)
        }
        _ => false,
    };
    if !closes {
        return false;
    }
    HOST.with_borrow_mut(|h| {
        let Some(k) = animate_key(h, game) else {
            return false;
        };
        let t = now(h);
        let s = settings::current();
        // Never cancel the key: the screen closes now and its snapshot animates (see `Ghost`).
        h.window.begin_close(Some(k), t, &s);
        false
    })
}

/// Per-frame preparation at the start of the frame's layers. Called every frame with `&mut Game`.
pub fn close_tick(game: &mut Game<'_>) {
    HOST.with_borrow_mut(|h| {
        if !h.loaded {
            h.loaded = true;
            load(game);
        }
    });
    items_frame(game.carried.as_ref());
    frame_prepare(game);
}

// ---- Item effects ------------------------------------------------------------

use gui_tween_core::{
    drag::{DragTween, click_pulse},
    ease::tween as lerp,
    slots::{SlotFx, SlotMotion, classify},
    tween::{TICKS_PER_SECOND, Tween},
};
use horizon_client::items::ItemStack;
use std::collections::HashMap;

/// Geometry appended since `start` that still has to be transformed once the draw call is over
/// (`draw_item_decorations` and `draw_slot_item` cannot be given a RETURN hook).
struct Pending {
    start: usize,
    centre: (f32, f32),
    scale: f32,
    angle: f32,
    /// Only the count glyphs (decorations) instead of the whole range.
    text_only: bool,
    decoration: Option<(f32, f32)>,
    /// Translation after the scale/rotation (slot flights, same-item shake).
    offset: (f32, f32),
}

#[derive(Default)]
struct Items {
    last_t: Option<f64>,
    dt: f32,
    tip: Option<(ItemStack, f64)>,
    tip_seen: bool,
    tip_start: Option<usize>,
    hover: HashMap<(i32, i32), Tween>,
    hovered: Option<(i32, i32)>,
    pending: Option<Pending>,
    cur: Option<Pending>,
    drag: DragTween,
    carried_seen: bool,
    click_start: Option<f64>,
    outputs: HashMap<usize, (ItemStack, Tween, bool)>,
    /// Transform of the next slot model at (x, y): output bounce, slot flights, pickup and same-item shake.
    slot_fx: Option<(f32, f32, SlotFx)>,
    motion: SlotMotion,
    slot_now: HashMap<usize, Option<(ItemStack, u32)>>,
    slot_prev: HashMap<usize, Option<(ItemStack, u32)>>,
    slot_pos: HashMap<usize, (f32, f32)>,
    carried_prev: Option<(ItemStack, u32)>,
    /// When the carried stack last changed (seconds); slot updates may arrive a few frames later.
    carried_changed_at: Option<f64>,
    /// Vertex ranges of item models drawn this frame: the window fade applies to items and text only (upstream `pushAlpha`).
    item_start: Option<usize>,
    capture_ranges: bool,
    item_ranges: Vec<(usize, usize)>,
}

thread_local! { static ITEMS: RefCell<Items> = RefCell::new(Items::default()); }

/// Per frame (called from `close_tick`, at the start of the frame's layers).
fn items_frame(carried: Option<&ItemStack>) {
    let t = HOST.with_borrow_mut(now);
    ITEMS.with_borrow_mut(|i| {
        if !i.tip_seen {
            i.tip = None;
        }
        i.tip_seen = false;
        if !i.carried_seen {
            i.drag.stop();
        }
        i.carried_seen = false;
        i.dt = i.last_t.replace(t).map_or(0.0, |p| {
            ((t - p) as f32 * TICKS_PER_SECOND).clamp(0.0, 10.0)
        });
        let dt = i.dt;
        for tw in i.hover.values_mut() {
            tw.advance(dt);
        }
        i.hover.retain(|_, tw| !(tw.finished() && tw.to == 1.0));
        i.outputs
            .retain(|_, (_, _, seen)| std::mem::replace(seen, false));
        for (_, tw, _) in i.outputs.values_mut() {
            tw.advance(dt);
        }
        // Container item motion: classify what changed since the previous drawn frame (upstream reacts to its click packet).
        let s = settings::current();
        let carried = carried.map(kind_of);
        if carried != i.carried_prev {
            i.carried_changed_at = Some(t);
        }
        let recent = i.carried_changed_at.is_some_and(|at| t - at < 0.3);
        if !i.slot_now.is_empty() {
            if i.slot_prev.len() == i.slot_now.len() {
                let changes = classify(&i.slot_prev, &i.slot_now, recent);
                let pos = &i.slot_pos;
                i.motion.start(&changes, &s.items, |n| pos.get(&n).copied());
            } else {
                i.motion.clear();
            }
            i.slot_prev = std::mem::take(&mut i.slot_now);
        } else if !i.slot_prev.is_empty() {
            i.slot_prev.clear();
            i.slot_pos.clear();
            i.motion.clear();
        }
        let changed = carried.as_ref().map(|c| &c.0) != i.carried_prev.as_ref().map(|c| &c.0);
        i.motion
            .advance_same_item(carried.is_some(), changed, dt, &s.items);
        i.motion.advance(dt, &s.items);
        i.carried_prev = carried;
    });
}

pub fn tooltip_begin(game: &Game<'_>, batch: &mut HudBatch, stack: &ItemStack) {
    flush_pending(batch);
    let s = settings::current();
    let animated = HOST.with_borrow_mut(|h| animate_key(h, game).is_some());
    if !animated || !s.enable || !s.tooltip {
        return;
    }
    let t = HOST.with_borrow_mut(now);
    ITEMS.with_borrow_mut(|i| {
        i.tip_seen = true;
        if i.tip.as_ref().is_none_or(|(s, _)| s != stack) {
            i.tip = Some((stack.clone(), t));
        }
        i.tip_start = Some(batch.vertices.len());
    });
}

fn map_scissor(
    rect: [u32; 4],
    viewport: [f32; 2],
    pivot: [f32; 2],
    scale: f32,
    offset: [f32; 2],
) -> [u32; 4] {
    let map = |axis: usize, value: f32| (value - pivot[axis]) * scale + pivot[axis] + offset[axis];
    let left = map(0, rect[0] as f32).floor().clamp(0.0, viewport[0]);
    let top = map(1, rect[1] as f32).floor().clamp(0.0, viewport[1]);
    let right = map(0, rect[0] as f32 + rect[2] as f32)
        .ceil()
        .clamp(left, viewport[0]);
    let bottom = map(1, rect[1] as f32 + rect[3] as f32)
        .ceil()
        .clamp(top, viewport[1]);
    [
        left as u32,
        top as u32,
        (right - left) as u32,
        (bottom - top) as u32,
    ]
}

fn tooltip_end(batch: &mut HudBatch) {
    let Some((start, began)) =
        ITEMS.with_borrow_mut(|i| Some((i.tip_start.take()?, i.tip.as_ref()?.1)))
    else {
        return;
    };
    let t = HOST.with_borrow_mut(now);
    let s = settings::current();
    let tick = ((t - began) as f32 * TICKS_PER_SECOND).max(0.0);
    let p = if s.tooltip_duration <= 0.0 {
        1.0
    } else {
        tick / s.tooltip_duration
    };
    if p >= 1.0 {
        return;
    }
    let alpha = lerp(0.0, 1.0, p, s.tooltip_ease).clamp(0.0, 1.0);
    let Some(vertices) = batch.vertices.get_mut(start..) else {
        return;
    };
    // Upstream pushes a font and a sprite alpha, but in the rendered Java 26.3 frames only the text fades:
    // the tooltip background is drawn at full opacity from the first frame. Match what is rendered.
    for v in vertices.iter_mut().filter(|v| v.text == 1) {
        let a = ((v.color >> 24) & 0xff) as f32 * alpha;
        v.color = (v.color & 0x00ff_ffff) | ((a as u32) << 24);
    }
}

/// Scale and rotate the geometry in `range` about `centre`; the pixel scissor of 3D models follows.
fn transform_range(
    batch: &mut HudBatch,
    start: usize,
    centre: (f32, f32),
    scale: f32,
    angle_deg: f32,
    offset: (f32, f32),
    text_only: bool,
) {
    let (cx, cy) = centre;
    let (sin, cos) = angle_deg.to_radians().sin_cos();
    let px = batch.scale;
    let Some(vertices) = batch.vertices.get_mut(start..) else {
        return;
    };
    for v in vertices
        .iter_mut()
        .filter(|v| !text_only || (v.text == 1 && near(v.pos, centre)))
    {
        let (dx, dy) = ((v.pos[0] - cx) * scale, (v.pos[1] - cy) * scale);
        v.pos[0] = cx + dx * cos - dy * sin + offset.0;
        v.pos[1] = cy + dx * sin + dy * cos + offset.1;
    }
    if text_only {
        return;
    }
    // A rotated, scaled 16x16 box fits in a square of side 16 * scale * (|sin| + |cos|).
    let grow = (scale * (sin.abs() + cos.abs())).max(scale);
    let viewport = [batch.width * px, batch.height * px];
    let first = batch
        .blends
        .partition_point(|(range, _)| (range.start as usize) < start);
    for (_, blend) in &mut batch.blends[first..] {
        match blend {
            Blend::Depth(c) | Blend::DepthGlint(c) => {
                *c = map_scissor(
                    *c,
                    viewport,
                    [cx * px, cy * px],
                    grow,
                    [offset.0 * px, offset.1 * px],
                );
            }
            _ => {}
        }
    }
}

fn near(pos: [f32; 2], centre: (f32, f32)) -> bool {
    (pos[0] - centre.0).abs() <= 12.0 && (pos[1] - centre.1).abs() <= 12.0
}

/// Apply every deferred transform; the range ends where the next draw begins.
pub fn flush_pending(batch: &mut HudBatch) {
    if let Some(p) = ITEMS.with_borrow_mut(|i| i.pending.take()) {
        transform_range(
            batch,
            p.start,
            p.centre,
            p.scale,
            p.angle,
            p.offset,
            p.text_only,
        );
    }
}

// ---- Item hover / carried item / output slots -------------------------------

pub fn item_begin(game: &Game<'_>, batch: &mut HudBatch, stack: &ItemStack, x: f32, y: f32) {
    flush_pending(batch);
    let model_start = batch.vertices.len();
    if let Some((zoom, scale, angle)) = super::gui_tween_hud::item(game, stack) {
        if zoom != 1.0 || scale != 1.0 || angle != 0.0 {
            ITEMS.with_borrow_mut(|i| {
                i.cur = Some(Pending {
                    start: model_start,
                    centre: (x + 8.0, y + 8.0),
                    scale: scale * zoom,
                    angle,
                    text_only: false,
                    decoration: Some((zoom, 0.0)),
                    offset: (0.0, 0.0),
                })
            });
        }
        return;
    }
    ITEMS.with_borrow_mut(|i| {
        if i.capture_ranges {
            i.item_start = Some(model_start);
        }
    });
    let s = settings::current();
    let animated = HOST.with_borrow_mut(|h| animate_key(h, game).is_some());
    if !animated || !s.enable {
        return;
    }
    let (cx, cy) = game.cursor;
    let carried =
        game.carried.is_some() && (cx - 8.0 - x).abs() < 0.01 && (cy - 8.0 - y).abs() < 0.01;
    let start = batch.vertices.len();
    let centre = (x + 8.0, y + 8.0);
    if carried {
        // `renderFloatingItemBefore`: hover enable gates the 1.2x scale, a click pulses it, dragging sways it.
        ITEMS.with_borrow_mut(|i| {
            i.carried_seen = true;
            let mut scale = if s.hover { s.click_scale } else { 1.0 };
            if s.click {
                if let Some(began) = i.click_start {
                    let t = HOST.with_borrow_mut(now);
                    let p = ((t - began) as f32 * TICKS_PER_SECOND) / s.click_duration.max(0.0001);
                    if p < 1.0 {
                        scale *= click_pulse(s.click_strength, p.max(0.0));
                    } else {
                        i.click_start = None;
                    }
                }
            }
            let mut angle = 0.0;
            if s.drag {
                i.drag.set_pos(x);
                if i.drag.is_running() {
                    let dt = i.dt;
                    i.drag.update(dt, s.drag_params);
                    angle = i.drag.angle();
                }
            }
            if scale != 1.0 || angle != 0.0 {
                i.cur = Some(Pending {
                    start,
                    centre,
                    scale,
                    angle,
                    text_only: false,
                    decoration: None,
                    offset: (0.0, 0.0),
                });
            }
        });
        return;
    }
    let over = s.hover && cx >= x && cx < x + 16.0 && cy >= y && cy < y + 16.0;
    let key = (x as i32, y as i32);
    ITEMS.with_borrow_mut(|i| {
        if over && i.hovered != Some(key) {
            if let Some(old) = i.hovered.and_then(|k| i.hover.get_mut(&k)) {
                old.retarget(1.0, s.hover_duration, s.hover_ease);
            }
            i.hovered = Some(key);
            i.hover
                .entry(key)
                .or_insert_with(|| Tween::settled(1.0))
                .retarget(s.hover_scale, s.hover_duration, s.hover_ease);
        }
        if !over && i.hovered == Some(key) {
            if let Some(tw) = i.hover.get_mut(&key) {
                tw.retarget(1.0, s.hover_duration, s.hover_ease);
            }
            i.hovered = None;
        }
        let fx = i
            .slot_fx
            .take()
            .filter(|&(sx, sy, _)| sx == x && sy == y)
            .map_or(SlotFx::IDENTITY, |(_, _, f)| f);
        let hover = i
            .hover
            .get(&key)
            .filter(|_| s.hover)
            .map_or(1.0, Tween::value);
        let scale = hover * fx.scale;
        if (scale - 1.0).abs() > 1e-4 || fx.offset != (0.0, 0.0) {
            i.cur = Some(Pending {
                start,
                centre,
                scale,
                angle: 0.0,
                text_only: false,
                decoration: None,
                offset: fx.offset,
            });
        }
    });
}

/// Count glyphs are drawn after the model by a function that cannot be hooked, so the model's own transform
/// is repeated for them when the next draw begins.
pub fn item_end(batch: &mut HudBatch, _x: f32, _y: f32) {
    let end = batch.vertices.len();
    let p = ITEMS.with_borrow_mut(|i| {
        if let Some(s) = i.item_start.take() {
            i.item_ranges.push((s, end));
        }
        i.cur.take()
    });
    let Some(p) = p else {
        return;
    };
    transform_range(batch, p.start, p.centre, p.scale, p.angle, p.offset, false);
    let (scale, angle) = p.decoration.unwrap_or((p.scale, p.angle));
    if scale == 1.0 && angle == 0.0 && p.offset == (0.0, 0.0) {
        return;
    }
    ITEMS.with_borrow_mut(|i| {
        i.pending = Some(Pending {
            start: end,
            text_only: true,
            scale,
            angle,
            ..p
        })
    });
}

pub fn slot_begin(
    game: &Game<'_>,
    _batch: &HudBatch,
    slot: usize,
    stack: &Option<ItemStack>,
    x: f32,
    y: f32,
) {
    log_slot(slot, x, y);
    let s = settings::current();
    let animated = HOST.with_borrow_mut(|h| animate_key(h, game).is_some());
    ITEMS.with_borrow_mut(|i| {
        i.slot_fx = None;
        if !animated || !s.enable {
            return;
        }
        i.slot_now.insert(slot, stack.as_ref().map(kind_of));
        i.slot_pos.insert(slot, (x, y));
        let Some(stack) = stack else {
            // Upstream keys the hover tween on the slot and drops it when the slot renders empty: a stack placed
            // under a still pointer is not enlarged until the pointer leaves the slot and comes back.
            let (cx, cy) = game.cursor;
            if s.hover && cx >= x && cx < x + 16.0 && cy >= y && cy < y + 16.0 {
                let key = (x as i32, y as i32);
                if i.hovered != Some(key) {
                    if let Some(old) = i.hovered.and_then(|k| i.hover.get_mut(&k)) {
                        old.retarget(1.0, s.hover_duration, s.hover_ease);
                    }
                }
                i.hover.remove(&key);
                i.hovered = Some(key);
            }
            return;
        };
        let mut fx = SlotFx::IDENTITY;
        if s.output && is_output_slot(slot) {
            use std::collections::hash_map::Entry;
            let fresh = || Tween::new(0.0, 1.0, s.output_duration, s.output_ease);
            let tw = match i.outputs.entry(slot) {
                Entry::Occupied(mut e) => {
                    if &e.get().0 != stack {
                        *e.get_mut() = (stack.clone(), fresh(), true);
                    }
                    e.get_mut().2 = true;
                    e.get().1
                }
                Entry::Vacant(e) => e.insert((stack.clone(), fresh(), true)).1,
            };
            fx.scale = tw.value();
        }
        let same = i
            .carried_prev
            .as_ref()
            .is_some_and(|(k, _)| same_kind(k, stack));
        let m = i.motion.fx(slot, same, s.click_scale, &s.items);
        fx.scale *= m.scale;
        fx.offset = m.offset;
        if fx != SlotFx::IDENTITY {
            i.slot_fx = Some((x, y, fx));
        }
    });
}

/// A stack's kind (count zeroed, so equality means same item and components) and its count.
fn kind_of(stack: &ItemStack) -> (ItemStack, u32) {
    let mut kind = stack.clone();
    kind.count = 0;
    (kind, stack.count)
}

fn same_kind(kind: &ItemStack, stack: &ItemStack) -> bool {
    kind.item == stack.item && kind.damage == stack.damage && kind.extra == stack.extra
}

/// Crafting-grid result in Horizon's slot numbering (`horizon-ctl`: "200 result").
fn is_output_slot(slot: usize) -> bool {
    // Horizon ids (measured with GUI_TWEEN_LOG_SLOTS): 200 crafting result, 302 furnace-family output,
    // 650 result of anvil, smithing, loom, stonecutter, grindstone (matches upstream window_slots).
    matches!(slot, 200 | 302 | 650)
}

// ---- Cursor alignment ------------------------------------------------------
// The screen is drawn shifted by the animation offset while its layout (every hit area, hover highlight
// and tooltip) stays logical. `game.cursor` therefore carries the opposite shift, so that what the player
// sees under the pointer is what is hit. The shift is replaced at every frame and every non-move event;
// a `CursorMoved` event overwrites the cursor with the raw position, which resets it.

use winit::event::{ElementState, WindowEvent};

fn set_shift(game: &mut Game<'_>, new: (f32, f32)) {
    let old = HOST.with_borrow_mut(|h| std::mem::replace(&mut h.shift, new));
    game.cursor.0 += old.0 - new.0;
    game.cursor.1 += old.1 - new.1;
}

/// `hud_layers` HEAD: evaluate this frame's animation once and shift the cursor.
fn frame_prepare(game: &mut Game<'_>) {
    let off = HOST.with_borrow_mut(|h| {
        let key = animate_key(h, game);
        let t = now(h);
        h.frame_t = t;
        let s = settings::current();
        h.cache = h.window.frame(key, t, &s);
        h.desired = h.cache.map_or((0.0, 0.0), |f| (f.dx, f.dy));
        h.desired
    });
    set_shift(game, off);
}

pub fn event_begin(game: &mut Game<'_>, event: &WindowEvent) {
    if matches!(event, WindowEvent::CursorMoved { .. }) {
        HOST.with_borrow_mut(|h| h.shift = (0.0, 0.0));
        return;
    }
    if matches!(
        event,
        WindowEvent::MouseInput {
            state: ElementState::Pressed,
            ..
        }
    ) {
        let t = HOST.with_borrow_mut(now);
        let animated = HOST.with_borrow(|h| h.animated);
        if animated {
            ITEMS.with_borrow_mut(|i| {
                i.click_start = Some(t);
                i.drag.stop(); // `restClickTime`: a click restarts the sway
            });
        }
    }
    let cur = HOST.with_borrow(|h| h.desired);
    set_shift(game, cur);
}

/// Development aid: `GUI_TWEEN_LOG_SLOTS=<file>` records every (slot, x, y) once, to map station output slots.
fn log_slot(slot: usize, x: f32, y: f32) {
    static PATH: std::sync::OnceLock<Option<std::ffi::OsString>> = std::sync::OnceLock::new();
    thread_local! { static SEEN: RefCell<std::collections::HashSet<(usize, i32, i32)>> = RefCell::new(Default::default()); }
    let Some(path) = PATH.get_or_init(|| std::env::var_os("GUI_TWEEN_LOG_SLOTS")) else {
        return;
    };
    if SEEN.with_borrow_mut(|s| s.insert((slot, x as i32, y as i32))) {
        use std::io::Write;
        if let Ok(mut f) = std::fs::OpenOptions::new()
            .create(true)
            .append(true)
            .open(path)
        {
            let _ = writeln!(f, "{slot} {} {}", x as i32, y as i32);
        }
    }
}
