// SPDX-License-Identifier: MIT
//! GUI Tween core: easing curves and frame-rate independent tweens.

#![forbid(unsafe_code)]

pub mod ease;
pub mod tween;

pub use ease::{Ease, punch, shake, tween as lerp_eased, tween_timed};
pub use tween::{Tween, ticks_from_seconds};
