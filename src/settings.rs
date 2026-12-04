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
        }
    }
}

thread_local! { static CURRENT: Cell<Settings> = Cell::new(Settings::default()); }

pub fn current() -> Settings {
    CURRENT.get()
}

pub fn publish(s: Settings) {
    CURRENT.set(s);
}
