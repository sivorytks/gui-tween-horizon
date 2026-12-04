// SPDX-License-Identifier: MIT
//! Frame-rate independent tween driven by fractional game ticks (20 ticks/s).

use crate::ease::{Ease, tween};

pub const TICKS_PER_SECOND: f32 = 20.0;

/// A single value animation. Time is advanced with real elapsed ticks
/// (`seconds * 20`), so the result does not depend on the frame rate.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Tween {
    pub from: f32,
    pub to: f32,
    pub duration: f32,
    pub ease: Ease,
    elapsed: f32,
}

impl Tween {
    pub fn new(from: f32, to: f32, duration: f32, ease: Ease) -> Self {
        Self {
            from,
            to,
            duration,
            ease,
            elapsed: 0.0,
        }
    }

    /// A tween that is already finished at `value`.
    pub fn settled(value: f32) -> Self {
        Self {
            from: value,
            to: value,
            duration: 0.0,
            ease: Ease::Linear,
            elapsed: 0.0,
        }
    }

    pub fn advance(&mut self, delta_ticks: f32) {
        if delta_ticks > 0.0 {
            self.elapsed = (self.elapsed + delta_ticks).min(self.duration.max(0.0));
        }
    }

    pub fn progress(&self) -> f32 {
        if self.duration <= 0.0 {
            1.0
        } else {
            (self.elapsed / self.duration).clamp(0.0, 1.0)
        }
    }

    pub fn value(&self) -> f32 {
        tween(self.from, self.to, self.progress(), self.ease)
    }

    pub fn finished(&self) -> bool {
        self.duration <= 0.0 || self.elapsed >= self.duration
    }

    /// Start a new run from the current value (no jump when retargeting mid-flight).
    pub fn retarget(&mut self, to: f32, duration: f32, ease: Ease) {
        self.from = self.value();
        self.to = to;
        self.duration = duration;
        self.ease = ease;
        self.elapsed = 0.0;
    }
}

/// Converts wall-clock frame time into ticks, clamped so a stall does not skip an animation.
pub fn ticks_from_seconds(seconds: f32) -> f32 {
    (seconds * TICKS_PER_SECOND).clamp(0.0, 10.0)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn fps_independent() {
        let run = |steps: u32| {
            let mut t = Tween::new(0.0, 100.0, 6.0, Ease::InOutSine);
            for _ in 0..steps {
                t.advance(3.0 / steps as f32);
            }
            t.value()
        };
        let (a, b, c) = (run(3), run(30), run(300));
        assert!((a - b).abs() < 1e-3 && (b - c).abs() < 1e-3, "{a} {b} {c}");
        assert!((a - 50.0).abs() < 1e-3);
    }

    #[test]
    fn finishes_and_clamps() {
        let mut t = Tween::new(0.0, 1.0, 4.0, Ease::Linear);
        t.advance(100.0);
        assert!(t.finished());
        assert_eq!(t.value(), 1.0);
    }

    #[test]
    fn zero_duration_is_instant() {
        let t = Tween::new(5.0, 9.0, 0.0, Ease::OutBack);
        assert!(t.finished());
        assert_eq!(t.value(), 9.0);
    }

    #[test]
    fn retarget_is_continuous() {
        let mut t = Tween::new(0.0, 10.0, 4.0, Ease::Linear);
        t.advance(2.0);
        let before = t.value();
        t.retarget(0.0, 4.0, Ease::Linear);
        assert_eq!(t.value(), before);
    }
}
