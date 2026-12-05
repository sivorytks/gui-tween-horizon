// SPDX-License-Identifier: MIT
//! Screen open/close animation: slide + fade, mirroring upstream `ScreenMixin`.

use crate::ease::tween;
use crate::settings::Settings;
use crate::tween::TICKS_PER_SECOND;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Frame {
    pub dx: f32,
    pub dy: f32,
    pub alpha: f32,
    /// Fade of the dimmed backdrop.
    pub dim: f32,
}

#[derive(Clone, Copy, Debug)]
struct Closing {
    start: f64,
    from: Frame,
}

#[derive(Default)]
pub struct WindowState {
    key: Option<u8>,
    start: f64,
    closing: Option<Closing>,
}

impl WindowState {
    pub fn is_closing(&self) -> bool {
        self.closing.is_some()
    }

    fn open_frame(&self, now: f64, s: &Settings) -> Option<Frame> {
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

    fn rest() -> Frame {
        Frame {
            dx: 0.0,
            dy: 0.0,
            alpha: 1.0,
            dim: 1.0,
        }
    }

    /// Ask to close the screen with an animation. Returns `true` when the close is now animated
    /// (the caller must cancel the real close); `false` means close immediately.
    pub fn begin_close(&mut self, key: Option<u8>, now: f64, s: &Settings) -> bool {
        if self.closing.is_some() {
            return true;
        }
        if key.is_none()
            || key != self.key
            || !s.enable
            || !s.window_close
            || s.close_total() <= 0.0
        {
            return false;
        }
        let from = self.open_frame(now, s).unwrap_or_else(Self::rest);
        self.closing = Some(Closing { start: now, from });
        true
    }

    /// True once a started close animation has finished and the real close should run.
    pub fn close_finished(&self, now: f64, s: &Settings) -> bool {
        self.closing
            .is_some_and(|c| ((now - c.start) as f32 * TICKS_PER_SECOND) >= s.close_total())
    }

    /// Forget a pending close (the real close ran or the screen changed).
    pub fn clear_close(&mut self) {
        self.closing = None;
    }

    /// `key` identifies the open screen; `None` means a screen that must not animate.
    /// `now` is wall-clock seconds. Returns `None` when nothing needs transforming.
    pub fn frame(&mut self, key: Option<u8>, now: f64, s: &Settings) -> Option<Frame> {
        if key != self.key {
            self.key = key;
            self.start = now;
            self.closing = None;
        }
        key?;
        if let Some(c) = self.closing {
            let tick = ((now - c.start) as f32 * TICKS_PER_SECOND).max(0.0);
            let mp = progress(tick, s.close_move_duration);
            let gp = progress(tick, s.close_gradient_duration);
            let (ek, eg) = (
                s.close_move_ease.apply(mp.clamp(0.0, 1.0)),
                s.close_gradient_ease.apply(gp.clamp(0.0, 1.0)),
            );
            let fade = (1.0 - eg).clamp(0.0, 1.0);
            return Some(Frame {
                dx: c.from.dx + (s.close_move_x - c.from.dx) * ek,
                dy: c.from.dy + (s.close_move_y - c.from.dy) * ek,
                alpha: c.from.alpha * fade,
                dim: c.from.dim * fade,
            });
        }
        self.open_frame(now, s)
    }
}

fn progress(tick: f32, duration: f32) -> f32 {
    if duration <= 0.0 {
        1.0
    } else {
        tick / duration
    }
}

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
        assert!(w.frame(Some(3), 11.0, &s).is_none());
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

    #[test]
    fn close_runs_then_finishes() {
        let s = Settings::default();
        let mut w = WindowState::default();
        w.frame(Some(1), 0.0, &s);
        w.frame(Some(1), 5.0, &s);
        assert!(w.begin_close(Some(1), 5.0, &s));
        let f0 = w.frame(Some(1), 5.0, &s).unwrap();
        assert_eq!((f0.dy, f0.alpha), (0.0, 1.0));
        assert!(!w.close_finished(5.1, &s));
        let mid = w.frame(Some(1), 5.2, &s).unwrap();
        assert!(mid.dy > 0.0 && mid.alpha < 1.0);
        assert!(w.close_finished(5.5, &s));
    }

    #[test]
    fn close_from_mid_open_is_continuous() {
        let s = Settings::default();
        let mut w = WindowState::default();
        w.frame(Some(1), 0.0, &s);
        let open = w.frame(Some(1), 0.1, &s).unwrap();
        assert!(w.begin_close(Some(1), 0.1, &s));
        let close = w.frame(Some(1), 0.1, &s).unwrap();
        assert!((open.dy - close.dy).abs() < 1e-3 && (open.alpha - close.alpha).abs() < 1e-3);
    }

    #[test]
    fn close_refused_when_disabled_or_wrong_screen() {
        let mut s = Settings::default();
        let mut w = WindowState::default();
        w.frame(Some(1), 0.0, &s);
        assert!(!w.begin_close(Some(2), 1.0, &s));
        s.window_close = false;
        assert!(!w.begin_close(Some(1), 1.0, &s));
    }

    #[test]
    fn screen_change_cancels_close() {
        let s = Settings::default();
        let mut w = WindowState::default();
        w.frame(Some(1), 0.0, &s);
        w.begin_close(Some(1), 1.0, &s);
        w.frame(Some(2), 1.1, &s);
        assert!(!w.is_closing());
    }
}
