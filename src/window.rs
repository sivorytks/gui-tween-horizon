// SPDX-License-Identifier: MIT
//! Screen open animation: slide + fade, mirroring upstream `ScreenMixin`.

use crate::ease::{Ease, tween};
use crate::settings::Settings;
use crate::tween::TICKS_PER_SECOND;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Frame {
    pub dx: f32,
    pub dy: f32,
    pub alpha: f32,
    /// Fade of the dimmed backdrop (upstream: gradient duration - 2 ticks).
    pub dim: f32,
}

#[derive(Default)]
pub struct WindowState {
    key: Option<u8>,
    start: f64,
}

impl WindowState {
    /// `key` identifies the open screen; `None` means a screen that must not animate.
    /// `now` is wall-clock seconds. Returns `None` when nothing needs transforming.
    pub fn frame(&mut self, key: Option<u8>, now: f64, s: &Settings) -> Option<Frame> {
        if key != self.key {
            self.key = key;
            self.start = now;
        }
        key?;
        if !s.enable || !s.window_open {
            return None;
        }
        let tick = ((now - self.start) as f32 * TICKS_PER_SECOND).max(0.0);
        let move_p = progress(tick, s.window_move_duration);
        let grad_p = progress(tick, s.window_gradient_duration);
        if move_p >= 1.0 && grad_p >= 1.0 {
            return None;
        }
        let dim_p = progress(tick, (s.window_gradient_duration - 2.0).max(0.0));
        Some(Frame {
            dx: tween(s.window_move_x, 0.0, move_p, s.window_move_ease),
            dy: tween(s.window_move_y, 0.0, move_p, s.window_move_ease),
            alpha: tween(0.0, 1.0, grad_p, s.window_gradient_ease).clamp(0.0, 1.0),
            dim: tween(0.0, 1.0, dim_p, s.window_gradient_ease).clamp(0.0, 1.0),
        })
    }
}

fn progress(tick: f32, duration: f32) -> f32 {
    if duration <= 0.0 { 1.0 } else { tick / duration }
}

#[allow(dead_code)]
const _EASE: Ease = Ease::Linear;

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn starts_hidden_and_finishes() {
        let s = Settings::default();
        let mut w = WindowState::default();
        let f = w.frame(Some(3), 10.0, &s).unwrap();
        assert_eq!(f.alpha, 0.0);
        assert_eq!(f.dy, 50.0);
        assert!(w.frame(Some(3), 10.0 + 1.0, &s).is_none());
    }

    #[test]
    fn screen_change_restarts() {
        let s = Settings::default();
        let mut w = WindowState::default();
        w.frame(Some(1), 0.0, &s);
        assert!(w.frame(Some(1), 5.0, &s).is_none());
        assert!(w.frame(Some(2), 5.0, &s).is_some());
    }

    #[test]
    fn excluded_or_disabled() {
        let mut s = Settings::default();
        let mut w = WindowState::default();
        assert!(w.frame(None, 0.0, &s).is_none());
        s.window_open = false;
        assert!(w.frame(Some(1), 0.0, &s).is_none());
    }

    #[test]
    fn fps_independent_value() {
        let s = Settings::default();
        let at = |frames: u32| {
            let mut w = WindowState::default();
            let mut last = None;
            for i in 0..=frames {
                last = w.frame(Some(1), 0.15 * i as f64 / frames as f64, &s);
            }
            last.unwrap().dy
        };
        assert!((at(3) - at(90)).abs() < 1e-3);
    }
}
