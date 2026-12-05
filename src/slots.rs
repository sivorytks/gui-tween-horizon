// SPDX-License-Identifier: MIT
//! Container item motion (port of upstream `ContainerItemTween` and the same-item shake).
//!
//! Upstream reacts to the click packet it sends; Horizon exposes no such hook, so the port compares the slot
//! contents of two consecutive frames and classifies the change the same way upstream classifies the click:
//! PICKUP (one slot changed together with the carried stack), QUICK_CRAFT (several slots filled from the carried
//! stack), QUICK_MOVE (one source slot emptied into others) and SWAP (two slots exchanged).

use crate::ease::{Ease, punch, shake_with, tween};
use crate::settings::ItemMotion;
use std::collections::HashMap;

/// What is in a slot: a comparable item kind (item, damage, components) and a count.
pub type Content<K> = Option<(K, u32)>;

#[derive(Clone, Debug, PartialEq)]
pub enum Change {
    Pickup(usize),
    Quick(usize),
    Move { from: usize, to: usize },
}

/// Classifies the difference between two frames. `before`/`after` map slot ids to contents.
pub fn classify<K: PartialEq>(
    before: &HashMap<usize, Content<K>>,
    after: &HashMap<usize, Content<K>>,
    carried_before: &Content<K>,
    carried_after: &Content<K>,
) -> Vec<Change> {
    let mut changed: Vec<usize> = after
        .keys()
        .filter(|s| before.get(s).is_some_and(|b| b != &after[s]))
        .copied()
        .collect();
    changed.sort_unstable();
    if changed.is_empty() {
        return Vec::new();
    }
    fn get<K>(m: &HashMap<usize, Content<K>>, s: usize) -> Option<&(K, u32)> {
        m.get(&s).and_then(|c| c.as_ref())
    }
    fn kind<K>(c: Option<&(K, u32)>) -> Option<&K> {
        c.map(|(k, _)| k)
    }
    fn count<K>(c: Option<&(K, u32)>) -> u32 {
        c.map_or(0, |(_, n)| *n)
    }
    let gained: Vec<usize> = changed
        .iter()
        .copied()
        .filter(|&s| {
            let (b, a) = (get(before, s), get(after, s));
            a.is_some() && (kind(b) != kind(a) || count(a) > count(b))
        })
        .collect();
    let lost: Vec<usize> = changed
        .iter()
        .copied()
        .filter(|&s| {
            let (b, a) = (get(before, s), get(after, s));
            b.is_some() && (kind(b) != kind(a) || count(a) < count(b))
        })
        .collect();
    if carried_before != carried_after {
        // QUICK_CRAFT: the carried stack was spread over several slots.
        if gained.len() >= 2 && lost.is_empty() {
            return gained.into_iter().map(Change::Quick).collect();
        }
        // PICKUP: one slot changed with the carried stack; animate it when it still holds items.
        if changed.len() == 1 && get(after, changed[0]).is_some() {
            return vec![Change::Pickup(changed[0])];
        }
        return Vec::new();
    }
    // SWAP: two slots exchanged their contents (number keys / offhand key).
    if changed.len() == 2 {
        let (x, y) = (changed[0], changed[1]);
        if get(before, x) == get(after, y) && get(before, y) == get(after, x) {
            let mut out = Vec::new();
            if get(before, x).is_some() {
                out.push(Change::Move { from: x, to: y });
            }
            if get(before, y).is_some() {
                out.push(Change::Move { from: y, to: x });
            }
            return out;
        }
    }
    // QUICK_MOVE: one source lost items of the kind the destinations gained.
    if lost.len() == 1 && !gained.is_empty() {
        let from = lost[0];
        let src = kind(get(before, from));
        if gained
            .iter()
            .all(|&s| kind(get(after, s)) == src && s != from)
        {
            return gained
                .into_iter()
                .map(|to| Change::Move { from, to })
                .collect();
        }
    }
    Vec::new()
}

#[derive(Clone, Copy, Debug, PartialEq)]
enum Anim {
    Pickup(f32),
    Quick(f32),
    Finish(f32),
    /// Flight from a slot position to this slot, then a finish punch.
    Move {
        from: (f32, f32),
        tick: f32,
    },
}

/// Running per-slot animations, advanced in game ticks.
#[derive(Default, Debug)]
pub struct SlotMotion {
    anims: HashMap<usize, Anim>,
    same_tick: f32,
}

/// Transform of one slot's item: uniform scale about its centre and a translation in GUI pixels.
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct SlotFx {
    pub scale: f32,
    pub offset: (f32, f32),
}

impl SlotFx {
    pub const IDENTITY: SlotFx = SlotFx {
        scale: 1.0,
        offset: (0.0, 0.0),
    };
}

impl SlotMotion {
    pub fn clear(&mut self) {
        self.anims.clear();
        self.same_tick = 0.0;
    }

    pub fn is_idle(&self) -> bool {
        self.anims.is_empty()
    }

    /// Starts animations for classified changes. `pos` gives the top-left of a slot in GUI pixels.
    pub fn start(
        &mut self,
        changes: &[Change],
        cfg: &ItemMotion,
        pos: impl Fn(usize) -> Option<(f32, f32)>,
    ) {
        for c in changes {
            match *c {
                Change::Pickup(s) if cfg.pickup => {
                    self.anims.insert(s, Anim::Pickup(0.0));
                }
                Change::Quick(s) if cfg.quick => {
                    self.anims.insert(s, Anim::Quick(0.0));
                }
                Change::Move { from, to } if cfg.move_item => {
                    if let (Some(a), Some(b)) = (pos(from), pos(to)) {
                        self.anims.insert(
                            to,
                            Anim::Move {
                                from: (a.0 - b.0, a.1 - b.1),
                                tick: 0.0,
                            },
                        );
                    }
                }
                _ => {}
            }
        }
    }

    /// Advances every animation by `dt` ticks; a finished flight turns into a finish punch.
    pub fn advance(&mut self, dt: f32, cfg: &ItemMotion) {
        self.anims.retain(|_, a| match a {
            Anim::Pickup(t) => {
                *t += dt;
                *t < cfg.pickup_duration
            }
            Anim::Quick(t) => {
                *t += dt;
                *t < cfg.quick_duration
            }
            Anim::Finish(t) => {
                *t += dt;
                *t < cfg.finish_duration
            }
            Anim::Move { tick, .. } => {
                *tick += dt;
                if *tick >= cfg.move_duration {
                    if !cfg.finish {
                        return false;
                    }
                    *a = Anim::Finish(0.0);
                }
                true
            }
        });
    }

    /// Advances the same-item cycle while the carried stack stays the same (`renderContentsBefore`).
    pub fn advance_same_item(&mut self, carrying: bool, changed: bool, dt: f32, cfg: &ItemMotion) {
        if changed || !carrying {
            self.same_tick = 0.0;
        } else {
            self.same_tick = (self.same_tick + dt) % cfg.same_item_cycle().max(0.0001);
        }
    }

    /// The transform for `slot`; `same_item` tells whether it holds the carried kind.
    pub fn fx(&self, slot: usize, same_item: bool, click_scale: f32, cfg: &ItemMotion) -> SlotFx {
        let mut fx = SlotFx::IDENTITY;
        match self.anims.get(&slot) {
            Some(Anim::Pickup(t)) => {
                fx.scale = tween(
                    click_scale,
                    1.0,
                    t / cfg.pickup_duration.max(0.0001),
                    cfg.pickup_ease,
                );
            }
            Some(Anim::Quick(t)) => {
                fx.scale = tween(
                    click_scale,
                    1.0,
                    t / cfg.quick_duration.max(0.0001),
                    Ease::InOutSine,
                );
            }
            Some(Anim::Finish(t)) => {
                fx.scale = punch(cfg.finish_strength, 1, t / cfg.finish_duration.max(0.0001));
            }
            Some(Anim::Move { from, tick }) => {
                let p = tick / cfg.move_duration.max(0.0001);
                // Upstream draws the flying copy at integer positions.
                fx.offset = (
                    tween(from.0, 0.0, p, cfg.move_ease).trunc(),
                    tween(from.1, 0.0, p, cfg.move_ease).trunc(),
                );
            }
            None => {}
        }
        if cfg.same_item && same_item {
            let t = self.same_tick - cfg.same_item_delay;
            let d = cfg.same_item_shake_duration;
            if t > 0.0 && t < d {
                let seed = crate::ease::DEFAULT_SHAKE_SEED + slot as i64 * 100;
                let (s, f) = (cfg.same_item_shake_strength, cfg.same_item_shake_frequency);
                fx.offset.0 += shake_with(0, t, d, s, f, seed);
                fx.offset.1 += shake_with(1, t, d, s, f, seed);
            }
        }
        fx
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn m(v: &[(usize, Content<u8>)]) -> HashMap<usize, Content<u8>> {
        v.iter().cloned().collect()
    }

    #[test]
    fn shift_click_moves() {
        let b = m(&[(0, Some((1, 64))), (9, None), (10, None)]);
        let a = m(&[(0, None), (9, Some((1, 64))), (10, None)]);
        assert_eq!(
            classify(&b, &a, &None, &None),
            vec![Change::Move { from: 0, to: 9 }]
        );
    }

    #[test]
    fn placing_is_pickup_and_spreading_is_quick() {
        let b = m(&[(0, None), (1, None)]);
        let one = m(&[(0, Some((1, 64))), (1, None)]);
        assert_eq!(
            classify(&b, &one, &Some((1, 64)), &None),
            vec![Change::Pickup(0)]
        );
        let two = m(&[(0, Some((1, 32))), (1, Some((1, 32)))]);
        assert_eq!(
            classify(&b, &two, &Some((1, 64)), &None),
            vec![Change::Quick(0), Change::Quick(1)]
        );
        // Taking the whole stack leaves the slot empty: no pickup animation (upstream checks the slot after).
        assert!(classify(&one, &b, &None, &Some((1, 64))).is_empty());
    }

    #[test]
    fn swap_moves_both_ways() {
        let b = m(&[(0, Some((1, 5))), (5, Some((2, 1)))]);
        let a = m(&[(0, Some((2, 1))), (5, Some((1, 5)))]);
        assert_eq!(
            classify(&b, &a, &None, &None),
            vec![
                Change::Move { from: 0, to: 5 },
                Change::Move { from: 5, to: 0 }
            ]
        );
    }

    #[test]
    fn flight_ends_in_finish_punch() {
        let cfg = ItemMotion::default();
        let mut s = SlotMotion::default();
        s.start(&[Change::Move { from: 0, to: 9 }], &cfg, |i| {
            Some((i as f32 * 18.0, 0.0))
        });
        let fx = s.fx(9, false, 1.2, &cfg);
        assert_eq!(fx.offset, (-162.0, 0.0));
        s.advance(cfg.move_duration, &cfg);
        assert_eq!(s.fx(9, false, 1.2, &cfg).offset, (0.0, 0.0));
        s.advance(cfg.finish_duration, &cfg);
        assert!(s.is_idle());
    }

    #[test]
    fn same_item_shakes_only_inside_its_window() {
        let cfg = ItemMotion::default();
        let mut s = SlotMotion::default();
        s.advance_same_item(true, false, cfg.same_item_delay + 2.5, &cfg);
        assert_ne!(s.fx(3, true, 1.2, &cfg).offset, (0.0, 0.0));
        assert_eq!(s.fx(3, false, 1.2, &cfg).offset, (0.0, 0.0));
        s.advance_same_item(true, false, cfg.same_item_shake_duration, &cfg);
        assert_eq!(s.fx(3, true, 1.2, &cfg).offset, (0.0, 0.0));
    }
}
