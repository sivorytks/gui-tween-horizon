// SPDX-License-Identifier: MIT
//! Runtime settings with upstream defaults (`neoforge/config/WindowTweenConfig`).

use crate::ease::Ease;
use std::cell::Cell;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Settings {
    pub enable: bool,
    pub window_open: bool,
    pub window_move_x: f32,
    pub window_move_y: f32,
    pub window_move_duration: f32,
    pub window_move_ease: Ease,
    pub window_gradient_duration: f32,
    pub window_gradient_ease: Ease,
    pub window_close: bool,
    pub close_move_x: f32,
    pub close_move_y: f32,
    pub close_move_duration: f32,
    pub close_move_ease: Ease,
    pub close_gradient_duration: f32,
    pub close_gradient_ease: Ease,
    pub tooltip: bool,
    pub tooltip_duration: f32,
    pub tooltip_ease: Ease,
    pub hover: bool,
    pub hover_duration: f32,
    pub hover_ease: Ease,
    pub hover_scale: f32,
    pub click: bool,
    pub click_scale: f32,
    pub click_strength: f32,
    pub click_duration: f32,
    pub drag: bool,
    pub drag_params: crate::drag::DragParams,
    pub output: bool,
    pub output_duration: f32,
    pub output_ease: Ease,
    pub hud_zoom: bool,
    pub hud_zoom_rewind: bool,
    pub hud_name: bool,
    pub hud_attack: bool,
    pub hud_use: bool,
    pub hud_selector: bool,
    pub hud_lack: bool,
    pub hud_experience: bool,
    pub hud_armor: bool,
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            enable: true,
            window_open: true,
            window_move_x: 0.0,
            window_move_y: 50.0,
            window_move_duration: 6.0,
            window_move_ease: Ease::OutBack,
            window_gradient_duration: 8.0,
            window_gradient_ease: Ease::InOutSine,
            window_close: true,
            close_move_x: 0.0,
            close_move_y: 300.0,
            close_move_duration: 6.0,
            close_move_ease: Ease::InOutSine,
            close_gradient_duration: 8.0,
            close_gradient_ease: Ease::InOutSine,
            tooltip: true,
            tooltip_duration: 6.0,
            tooltip_ease: Ease::OutCirc,
            hover: true,
            hover_duration: 4.0,
            hover_ease: Ease::InOutSine,
            hover_scale: 1.2,
            click: true,
            click_scale: 1.2,
            click_strength: 0.2,
            click_duration: 5.0,
            drag: true,
            drag_params: crate::drag::DragParams { max_angle: 15.0, sensitivity: 8.0, stiffness: 26.0, damping: 0.25 },
            output: true,
            output_duration: 5.0,
            output_ease: Ease::OutBack,
            hud_zoom: true,
            hud_zoom_rewind: false,
            hud_name: true,
            hud_attack: true,
            hud_use: true,
            hud_selector: true,
            hud_lack: true,
            hud_experience: true,
            hud_armor: true,
        }
    }
}

impl Settings {
    /// Total close animation length in ticks (`getCloseWindowTotalDuration`).
    pub fn close_total(&self) -> f32 {
        self.close_move_duration.max(self.close_gradient_duration)
    }
}

thread_local! { static CURRENT: Cell<Settings> = Cell::new(Settings::default()); }

pub fn current() -> Settings {
    CURRENT.get()
}

pub fn publish(s: Settings) {
    CURRENT.set(s);
}
