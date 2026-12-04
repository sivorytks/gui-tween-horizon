// SPDX-License-Identifier: MIT
// Compiled into the options module by the pinned Horizon SDK.
use super::Game;
use gui_tween_core::{
    settings::{self, Settings},
    window::{Frame, WindowState},
};
use horizon_client::hud::{Blend, HudBatch};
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
    bypass: bool,
    cache: Option<Frame>,
    shift: (f32, f32),
    desired: (f32, f32),
}

thread_local! { static HOST: RefCell<Host> = RefCell::new(Host::default()); }

/// Upstream animates `AbstractContainerScreen`s; in Horizon those are the inventory and creative screens
/// (every chest, furnace, crafting table... opens as `Inventory`).
fn is_animated(name: &str) -> bool {
    matches!(name, "Inventory" | "Creative")
}

fn load(game: &Game<'_>) {
    let mut s = Settings::default();
    let read = |key: &str| game.stored_setting(MOD_ID, key);
    let flag = |key: &str, slot: &mut bool| if let Some(v) = read(key) { *slot = v == "true" };
    let num = |key: &str, slot: &mut f32| if let Some(v) = read(key).and_then(|v| v.parse::<f32>().ok()) { *slot = v };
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
    // Development knob: slow every animation down (used for frame-by-frame inspection).
    if let Some(k) = std::env::var("GUI_TWEEN_TIME_SCALE").ok().and_then(|v| v.parse::<f32>().ok()).filter(|k| *k > 0.0) {
        for d in [&mut s.window_move_duration, &mut s.window_gradient_duration, &mut s.close_move_duration, &mut s.close_gradient_duration, &mut s.tooltip_duration, &mut s.hover_duration] {
            *d *= k;
        }
    }
    settings::publish(s);
}

pub fn settings_changed(game: &Game<'_>, owner: &str, _key: &str) {
    if owner == MOD_ID { load(game); }
}

fn now(h: &mut Host) -> f64 {
    h.epoch.get_or_insert_with(Instant::now).elapsed().as_secs_f64()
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
    HOST.with_borrow_mut(|h| {
        if !h.loaded { h.loaded = true; load(game); }
        let _ = animate_key(h, game);
        h.frame = h.cache.map(|f| (f, batch.vertices.len()));
    });
}

pub fn window_end(_game: &Game<'_>, batch: &mut HudBatch) {
    flush_pending(batch);
    tooltip_end(batch);
    let Some((frame, start)) = HOST.with_borrow_mut(|h| h.frame.take()) else { return };
    let (w, hgt) = (batch.width, batch.height);
    let Some(vertices) = batch.vertices.get_mut(start..) else { return };
    for quad in vertices.chunks_mut(6) {
        let (mut min_x, mut min_y, mut max_x, mut max_y) = (f32::MAX, f32::MAX, f32::MIN, f32::MIN);
        for v in quad.iter() {
            min_x = min_x.min(v.pos[0]); max_x = max_x.max(v.pos[0]);
            min_y = min_y.min(v.pos[1]); max_y = max_y.max(v.pos[1]);
        }
        // The dimmed backdrop covers the whole screen: it fades but does not slide.
        let backdrop = min_x <= 0.0 && min_y <= 0.0 && max_x >= w && max_y >= hgt;
        let (dx, dy, k) = if backdrop { (0.0, 0.0, frame.dim) } else { (frame.dx, frame.dy, frame.alpha) };
        for v in quad.iter_mut() {
            v.pos[0] += dx;
            v.pos[1] += dy;
            let a = ((v.color >> 24) & 0xff) as f32 * k;
            v.color = (v.color & 0x00ff_ffff) | ((a as u32) << 24);
        }
    }
}

/// Returns true to cancel the key: an Escape / inventory key on an animated screen starts the close animation.
pub fn close_key(game: &Game<'_>, key: KeyCode) -> bool {
    let closes = match key {
        KeyCode::Escape => true,
        KeyCode::KeyE => !(format!("{:?}", game.screen) == "Creative" && game.creative_screen.tab().search),
        _ => false,
    };
    if !closes { return false; }
    HOST.with_borrow_mut(|h| {
        if h.bypass { return false; }
        let Some(k) = animate_key(h, game) else { return false };
        let t = now(h);
        let s = settings::current();
        if h.window.is_closing() { return true; }
        h.window.begin_close(Some(k), t, &s)
    })
}

/// Runs the real close once the animation has finished. Called every frame with `&mut Game`.
pub fn close_tick(game: &mut Game<'_>) {
    items_frame();
    frame_prepare(game);
    let due = HOST.with_borrow_mut(|h| {
        if !h.window.is_closing() { return false; }
        let t = now(h);
        let s = settings::current();
        h.window.close_finished(t, &s)
    });
    if !due { return; }
    HOST.with_borrow_mut(|h| { h.window.clear_close(); h.bypass = true; });
    let _ = game.key_pressed(KeyCode::Escape, KeyCode::Escape);
    HOST.with_borrow_mut(|h| h.bypass = false);
}

// ---- Tooltip fade ----------------------------------------------------------

use horizon_client::items::ItemStack;
use gui_tween_core::{
    ease::tween as lerp,
    tween::{TICKS_PER_SECOND, Tween},
};
use std::collections::HashMap;

#[derive(Default)]
struct Items {
    last_t: Option<f64>,
    tip: Option<(ItemStack, f64)>,
    tip_seen: bool,
    tip_start: Option<usize>,
    hover: HashMap<(i32, i32), Tween>,
    hovered: Option<(i32, i32)>,
    item_start: Option<usize>,
    pending: Option<(usize, f32, f32, f32)>,
}

thread_local! { static ITEMS: RefCell<Items> = RefCell::new(Items::default()); }

/// Per frame (called from `close_tick`, at the start of the frame's layers).
fn items_frame() {
    let t = HOST.with_borrow_mut(now);
    ITEMS.with_borrow_mut(|i| {
        if !i.tip_seen {
            i.tip = None;
        }
        i.tip_seen = false;
        let dt = i.last_t.replace(t).map_or(0.0, |p| ((t - p) as f32 * TICKS_PER_SECOND).clamp(0.0, 10.0));
        for tw in i.hover.values_mut() {
            tw.advance(dt);
        }
        i.hover.retain(|_, tw| !(tw.finished() && tw.to == 1.0));
    });
}

pub fn tooltip_begin(game: &Game<'_>, batch: &HudBatch, stack: &ItemStack) {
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

fn tooltip_end(batch: &mut HudBatch) {
    let t = HOST.with_borrow_mut(now);
    let s = settings::current();
    let Some((start, began)) = ITEMS.with_borrow_mut(|i| Some((i.tip_start.take()?, i.tip.as_ref()?.1))) else {
        return;
    };
    let tick = ((t - began) as f32 * TICKS_PER_SECOND).max(0.0);
    let p = if s.tooltip_duration <= 0.0 { 1.0 } else { tick / s.tooltip_duration };
    if p >= 1.0 {
        return;
    }
    let alpha = lerp(0.0, 1.0, p, s.tooltip_ease).clamp(0.0, 1.0);
    let Some(vertices) = batch.vertices.get_mut(start..) else { return };
    for v in vertices {
        let a = ((v.color >> 24) & 0xff) as f32 * alpha;
        v.color = (v.color & 0x00ff_ffff) | ((a as u32) << 24);
    }
}

// ---- Hover scale -----------------------------------------------------------

pub fn item_begin(game: &Game<'_>, batch: &mut HudBatch, x: f32, y: f32) {
    flush_pending(batch);
    let s = settings::current();
    let animated = HOST.with_borrow_mut(|h| animate_key(h, game).is_some());
    if !animated || !s.enable || !s.hover {
        return;
    }
    let (cx, cy) = game.cursor;
    let key = (x as i32, y as i32);
    // The carried stack is drawn centred on the cursor: never a hover target.
    let carried = (cx - 8.0 - x).abs() < 0.01 && (cy - 8.0 - y).abs() < 0.01;
    let over = !carried && cx >= x && cx < x + 16.0 && cy >= y && cy < y + 16.0;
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
        i.item_start = i.hover.contains_key(&key).then(|| batch.vertices.len());
    });
}

pub fn item_end(batch: &mut HudBatch, x: f32, y: f32) {
    let key = (x as i32, y as i32);
    let Some((start, scale)) = ITEMS.with_borrow_mut(|i| Some((i.item_start.take()?, i.hover.get(&key)?.value()))) else {
        return;
    };
    if (scale - 1.0).abs() < 1e-4 {
        return;
    }
    let (cx, cy) = (x + 8.0, y + 8.0);
    scale_range(batch, start, (cx, cy), scale);
    let end = batch.vertices.len();
    ITEMS.with_borrow_mut(|i| i.pending = Some((end, x, y, scale)));
}

/// The count text is drawn after the model (by `draw_item_decorations`), which cannot be hooked:
/// scale the glyphs found inside the hovered slot when the next draw begins.
fn flush_pending(batch: &mut HudBatch) {
    let Some((start, x, y, scale)) = ITEMS.with_borrow_mut(|i| i.pending.take()) else { return };
    let (cx, cy) = (x + 8.0, y + 8.0);
    let Some(vertices) = batch.vertices.get_mut(start..) else { return };
    for v in vertices.iter_mut().filter(|v| v.text == 1) {
        if v.pos[0] >= x - 2.0 && v.pos[0] <= x + 18.0 && v.pos[1] >= y - 2.0 && v.pos[1] <= y + 18.0 {
            v.pos[0] = cx + (v.pos[0] - cx) * scale;
            v.pos[1] = cy + (v.pos[1] - cy) * scale;
        }
    }
}

/// Scale the geometry appended since `start` about `centre`, widening the pixel scissor of 3D models with it.
fn scale_range(batch: &mut HudBatch, start: usize, centre: (f32, f32), scale: f32) {
    let (cx, cy) = centre;
    let px = batch.scale;
    let Some(vertices) = batch.vertices.get_mut(start..) else { return };
    for v in vertices {
        v.pos[0] = cx + (v.pos[0] - cx) * scale;
        v.pos[1] = cy + (v.pos[1] - cy) * scale;
    }
    let grow = |c: [u32; 4]| {
        let (x, y, w, h) = (c[0] as f32, c[1] as f32, c[2] as f32, c[3] as f32);
        let (mx, my) = (cx * px, cy * px);
        let nx = mx + (x - mx) * scale;
        let ny = my + (y - my) * scale;
        [nx.max(0.0) as u32, ny.max(0.0) as u32, (w * scale).ceil() as u32, (h * scale).ceil() as u32]
    };
    for (range, blend) in batch.blends.iter_mut() {
        if range.start as usize >= start {
            match blend {
                Blend::Depth(c) => *c = grow(*c),
                Blend::DepthGlint(c) => *c = grow(*c),
                _ => {}
            }
        }
    }
}

// ---- Cursor alignment ------------------------------------------------------
// The screen is drawn shifted by the animation offset while its layout (every hit area, hover highlight
// and tooltip) stays logical. `game.cursor` therefore carries the opposite shift, so that what the player
// sees under the pointer is what is hit. The shift is replaced at every frame and every non-move event;
// a `CursorMoved` event overwrites the cursor with the raw position, which resets it.

use winit::event::WindowEvent;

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
    let cur = HOST.with_borrow(|h| h.desired);
    set_shift(game, cur);
}
