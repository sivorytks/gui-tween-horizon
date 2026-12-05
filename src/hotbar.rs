// SPDX-License-Identifier: MIT
//! HUD motion from GUI Tween's HotbarChangeListener, AttackTween and UseTween.

use crate::ease::{Ease, punch, shake, tween_timed};
use std::f32::consts::{FRAC_PI_2, TAU};

#[derive(Debug, Default)]
pub struct Hotbar {
    selected: Option<usize>,
    has_item: bool,
    zooms: [Option<Zoom>; 9],
    name_started: Option<f32>,
    lack_started: Option<f32>,
    attack: Option<(usize, f32)>,
    using: Option<Use>,
}

#[derive(Clone, Copy, Debug, Default)]
struct Zoom {
    tick: f32,
    shrinking: bool,
    rewind: bool,
}

impl Zoom {
    fn advance(&mut self, dt: f32) -> bool {
        self.tick += if self.rewind { -dt } else { dt };
        if self.shrinking {
            if self.rewind && self.tick <= 0.0 {
                self.tick = 0.0;
                self.rewind = false;
            }
            self.tick < 2.0
        } else if self.rewind {
            self.tick > 0.0
        } else {
            if self.tick >= 8.0 {
                self.tick -= 8.0;
                self.shrinking = true;
            }
            true
        }
    }

    fn scale(self) -> f32 {
        if self.shrinking {
            tween_timed(1.4, 1.0, self.tick, 2.0, Ease::OutQuart)
        } else {
            tween_timed(1.0, 1.4, self.tick, 8.0, Ease::OutQuint)
        }
    }
}

#[derive(Clone, Copy, Debug)]
struct Use {
    slot: usize,
    ticks: f32,
    pulse: bool,
    queued: bool,
}

impl Hotbar {
    pub fn select(&mut self, slot: usize, has_item: bool, now: f32, rewind: bool) {
        if self.selected != Some(slot) {
            if !rewind {
                self.zooms.fill(None);
            } else if let Some(old) = self.selected
                && let Some(zoom) = &mut self.zooms[old]
                && !zoom.shrinking
            {
                zoom.rewind = true;
            }
            let zoom = self.zooms[slot].get_or_insert_with(Zoom::default);
            zoom.rewind = zoom.shrinking;
            self.name_started = self.selected.map(|_| now);
            self.lack_started = None;
        } else if self.has_item && !has_item {
            self.lack_started = Some(now);
        }
        self.selected = Some(slot);
        self.has_item = has_item;
    }

    pub fn advance_zoom(&mut self, dt: f32) {
        for zoom in &mut self.zooms {
            if let Some(active) = zoom
                && !active.advance(dt)
            {
                *zoom = None;
            }
        }
    }

    pub fn zoom(&self, slot: usize) -> f32 {
        self.zooms
            .get(slot)
            .copied()
            .flatten()
            .map_or(1.0, Zoom::scale)
    }

    pub fn name(&self, now: f32) -> (f32, f32) {
        let elapsed = self.name_started.map_or(6.0, |t| now - t);
        (
            tween_timed(5.0, 0.0, elapsed, 4.0, Ease::InOutSine),
            tween_timed(0.0, 1.0, elapsed, 6.0, Ease::InOutSine),
        )
    }

    pub fn lack(&self, now: f32) -> [f32; 2] {
        self.lack_started.map_or([0.0; 2], |start| {
            let time = now - start;
            if time >= 8.0 {
                [0.0; 2]
            } else {
                [shake(0, time, 8.0, 3.0), shake(1, time, 8.0, 3.0)]
            }
        })
    }

    pub fn attack(&mut self, slot: usize) {
        let elapsed = self.attack.map_or(0.0, |(_, elapsed)| elapsed);
        self.attack = Some((slot, elapsed));
    }

    pub fn use_item(&mut self, slot: usize, pulse: bool) {
        self.using = Some(match self.using {
            Some(active) => Use {
                slot,
                pulse,
                queued: pulse,
                ..active
            },
            None => Use {
                slot,
                ticks: 0.0,
                pulse,
                queued: false,
            },
        });
    }

    pub fn advance(&mut self, dt: f32, using_slot: Option<(usize, bool)>) {
        if let Some((slot, elapsed)) = self.attack {
            self.attack = (elapsed + dt < TAU).then_some((slot, elapsed + dt));
        }
        if let Some((slot, pulse)) = using_slot
            && (pulse
                || self
                    .using
                    .is_none_or(|active| active.slot != slot || active.pulse != pulse))
        {
            self.use_item(slot, pulse);
        }
        let Some(active) = &mut self.using else {
            return;
        };
        if active.pulse {
            active.ticks += dt;
            if active.ticks >= 4.0 && active.queued {
                active.ticks -= 4.0;
                active.queued = false;
            }
        } else if using_slot.is_some_and(|(slot, _)| slot == active.slot) {
            let peak = 1.0 - 0.01 / FRAC_PI_2;
            if active.ticks <= 3.0 {
                active.ticks += (peak - active.ticks).clamp(-dt, dt);
            } else {
                active.ticks += dt;
            }
        } else {
            active.ticks += dt;
        }
        if active.ticks >= 4.0 {
            self.using = None;
        }
    }

    pub fn item_motion(&self, slot: usize) -> (f32, f32) {
        let angle = self
            .attack
            .filter(|(active, _)| *active == slot)
            .map_or(0.0, |(_, elapsed)| 15.0 * elapsed.sin());
        let scale = self
            .using
            .filter(|active| active.slot == slot)
            .map_or(1.0, |active| {
                if active.pulse {
                    punch(0.2, 1, active.ticks / 4.0)
                } else {
                    1.0 + 0.2 * (active.ticks * FRAC_PI_2).sin()
                }
            });
        (scale, angle)
    }
}

#[derive(Debug, Default)]
pub struct ValueChange {
    value: Option<i32>,
    previous: i32,
    started: Option<f32>,
}

impl ValueChange {
    pub fn observe(&mut self, value: i32, now: f32) {
        if let Some(previous) = self.value.replace(value).filter(|prev| *prev != value) {
            self.previous = previous;
            self.started = Some(now);
        }
    }

    pub fn active(&self, now: f32, duration: f32) -> Option<(i32, i32, f32)> {
        let elapsed = now - self.started?;
        (elapsed < duration).then_some((self.previous, self.value?, elapsed))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn changing_slots_restarts_zoom_and_name_without_shaking() {
        let mut hud = Hotbar::default();
        hud.select(0, true, 0.0, false);
        assert_eq!(hud.name(0.0), (0.0, 1.0));
        hud.advance_zoom(8.0);
        assert_eq!(hud.zoom(0), 1.4);
        hud.select(1, false, 9.0, false);
        assert_eq!(hud.zoom(0), 1.0);
        assert_eq!(hud.name(9.0), (5.0, 0.0));
        assert_eq!(hud.lack(10.0), [0.0; 2]);
    }

    #[test]
    fn losing_the_last_item_shakes_once() {
        let mut hud = Hotbar::default();
        hud.select(0, true, 0.0, false);
        hud.select(0, false, 1.0, false);
        assert_ne!(hud.lack(2.0), [0.0; 2]);
        hud.select(0, false, 9.0, false);
        assert_eq!(hud.lack(9.0), [0.0; 2]);
    }

    #[test]
    fn rapid_reselection_reverses_the_current_stage_without_a_jump() {
        let mut hud = Hotbar::default();
        hud.select(0, true, 0.0, true);
        hud.advance_zoom(4.0);
        let scale = hud.zoom(0);
        hud.select(1, true, 4.0, true);
        assert_eq!(hud.zoom(0), scale);
        hud.advance_zoom(1.0);
        let rewound = hud.zoom(0);
        assert!(rewound < scale);
        hud.select(0, true, 5.0, true);
        assert_eq!(hud.zoom(0), rewound);
        hud.advance_zoom(6.0);
        hud.select(1, true, 11.0, true);
        hud.select(0, true, 11.0, true);
        hud.advance_zoom(1.0);
        assert_eq!(hud.zoom(0), 1.4);
    }

    #[test]
    fn held_use_stays_at_the_peak_and_releases() {
        let mut hud = Hotbar::default();
        hud.advance(2.0, Some((9, false)));
        assert!((hud.item_motion(9).0 - 1.2).abs() < 0.001);
        assert_eq!(hud.item_motion(0).0, 1.0);
        hud.advance(2.0, Some((9, false)));
        assert!((hud.item_motion(9).0 - 1.2).abs() < 0.001);
        hud.advance(4.0, None);
        assert_eq!(hud.item_motion(9).0, 1.0);
    }
}
