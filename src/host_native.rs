// SPDX-License-Identifier: MIT
// Compiled into the options module by the pinned Horizon SDK.
use super::Game;
use gui_tween_core::{
    ease::Ease,
    settings::{self, Settings},
    window::{Frame, WindowState},
};
use horizon_client::hud::HudBatch;
use std::{cell::RefCell, time::Instant};

const MOD_ID: &str = "gui_tween";

#[derive(Default)]
struct Host {
    window: WindowState,
    frame: Option<(Frame, usize)>,
    key: Option<u8>,
    excluded: bool,
    epoch: Option<Instant>,
    loaded: bool,
}

thread_local! { static HOST: RefCell<Host> = RefCell::new(Host::default()); }

/// Screens that must not slide: gameplay overlays and screens with their own animation upstream.
fn is_excluded(name: &str) -> bool {
    matches!(name, "Playing" | "EmoteWheel" | "GameModeSwitcher" | "Chat" | "Win" | "HudEditor" | "Studio")
}

fn load(game: &Game<'_>) {
    let mut s = Settings::default();
    let read = |key: &str| game.stored_setting(MOD_ID, key);
    if let Some(v) = read("enable") { s.enable = v == "true"; }
    if let Some(v) = read("window_open") { s.window_open = v == "true"; }
    if let Some(v) = read("window_move_y").and_then(|v| v.parse::<f32>().ok()) { s.window_move_y = v; }
    if let Some(v) = read("window_duration").and_then(|v| v.parse::<f32>().ok()) { s.window_move_duration = v; }
    let _ = Ease::Linear;
    settings::publish(s);
}

pub fn settings_changed(game: &Game<'_>, owner: &str, _key: &str) {
    if owner == MOD_ID { load(game); }
}

pub fn window_begin(game: &Game<'_>, batch: &HudBatch) {
    HOST.with_borrow_mut(|h| {
        if !h.loaded { h.loaded = true; load(game); }
        let key = game.screen as u8;
        if h.key != Some(key) {
            h.key = Some(key);
            h.excluded = is_excluded(&format!("{:?}", game.screen));
        }
        let epoch = *h.epoch.get_or_insert_with(Instant::now);
        let now = epoch.elapsed().as_secs_f64();
        let animate = (!h.excluded).then_some(key);
        let s = settings::current();
        h.frame = h.window.frame(animate, now, &s).map(|f| (f, batch.vertices.len()));
    });
}

pub fn window_end(_game: &Game<'_>, batch: &mut HudBatch) {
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
