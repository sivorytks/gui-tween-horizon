// SPDX-License-Identifier: MIT
//! Runtime settings with upstream defaults (`guitween-client.default.toml` of GUI Tween 3.4.2).

use crate::ease::Ease;
use std::cell::Cell;

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Settings {
    pub enable: bool,
    pub debug_window: bool,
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
    pub items: ItemMotion,
    /// Per-screen exclusions (upstream `disableNames`); Horizon distinguishes the inventory/containers and creative.
    pub screen_inventory: bool,
    pub screen_creative: bool,
    pub hud_zoom: bool,
    pub hud_zoom_rewind: bool,
    pub hud_name: bool,
    pub hud_attack: bool,
    pub hud_use: bool,
    pub hud_selector: bool,
    pub hud_lack: bool,
    pub hud_experience: bool,
    pub hud_armor: bool,
    pub hud: HudParams,
    pub overlay: OverlaySettings,
}

/// Durations, strengths, scales and easing curves for HUD effects (`hotbarGroup` in 3.4.2).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct HudParams {
    pub zoom_in_duration: f32,
    pub zoom_in_ease: Ease,
    pub zoom_scale: f32,
    pub zoom_out_duration: f32,
    pub zoom_out_ease: Ease,
    pub name_move_duration: f32,
    pub name_move_y: f32,
    pub name_move_ease: Ease,
    pub name_alpha_duration: f32,
    pub name_alpha_ease: Ease,
    pub attack_max_angle: f32,
    pub use_strength: f32,
    pub lack_duration: f32,
    pub lack_shake_strength: f32,
    pub selector_speed: f32,
    pub exp_duration: f32,
    pub exp_ease: Ease,
    pub exp_scale: f32,
    pub armor_duration: f32,
    pub armor_up_scale: f32,
    pub armor_up_ease: Ease,
    pub armor_down_strength: f32,
}

impl Default for HudParams {
    fn default() -> Self {
        Self {
            zoom_in_duration: 8.0,
            zoom_in_ease: Ease::OutQuint,
            zoom_scale: 1.4,
            zoom_out_duration: 2.0,
            zoom_out_ease: Ease::OutQuart,
            name_move_duration: 4.0,
            name_move_y: 5.0,
            name_move_ease: Ease::InOutSine,
            name_alpha_duration: 6.0,
            name_alpha_ease: Ease::InOutSine,
            attack_max_angle: 15.0,
            use_strength: 0.2,
            lack_duration: 8.0,
            lack_shake_strength: 3.0,
            selector_speed: 1.5,
            exp_duration: 4.0,
            exp_ease: Ease::OutBack,
            exp_scale: 4.0,
            armor_duration: 4.0,
            armor_up_scale: 1.5,
            armor_up_ease: Ease::InOutSine,
            armor_down_strength: 3.0,
        }
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct OverlaySettings {
    pub chat_open: bool,
    pub chat_close: bool,
    pub chat_message: bool,
    pub chat_move: f32,
    pub chat_move_ease: Ease,
    pub chat_fade: f32,
    pub chat_fade_ease: Ease,
    pub chat_close_speed: f32,
    pub message_move: f32,
    pub message_move_ease: Ease,
    pub message_fade: f32,
    pub message_fade_ease: Ease,
    pub boss_show: bool,
    pub boss_hide: bool,
    pub boss_shake: bool,
    pub boss_show_move: f32,
    pub boss_show_ease: Ease,
    pub boss_show_fade: f32,
    pub boss_show_fade_ease: Ease,
    pub boss_hide_move: f32,
    pub boss_hide_ease: Ease,
    pub boss_hide_fade: f32,
    pub boss_hide_fade_ease: Ease,
    pub boss_shake_duration: f32,
    pub boss_shake_strength: f32,
}

impl Default for OverlaySettings {
    fn default() -> Self {
        Self {
            chat_open: true,
            chat_close: true,
            chat_message: true,
            chat_move: 4.0,
            chat_move_ease: Ease::InOutSine,
            chat_fade: 6.0,
            chat_fade_ease: Ease::InOutSine,
            chat_close_speed: 1.2,
            message_move: 4.0,
            message_move_ease: Ease::InOutSine,
            message_fade: 6.0,
            message_fade_ease: Ease::InOutSine,
            boss_show: true,
            boss_hide: true,
            boss_shake: true,
            boss_show_move: 10.0,
            boss_show_ease: Ease::InOutSine,
            boss_show_fade: 10.0,
            boss_show_fade_ease: Ease::InOutSine,
            boss_hide_move: 6.0,
            boss_hide_ease: Ease::InOutSine,
            boss_hide_fade: 6.0,
            boss_hide_fade_ease: Ease::InOutSine,
            boss_shake_duration: 4.0,
            boss_shake_strength: 1.5,
        }
    }
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            enable: true,
            debug_window: false,
            window_open: true,
            window_move_x: 0.0,
            window_move_y: 50.0,
            window_move_duration: 6.0,
            window_move_ease: Ease::OutBack,
            window_gradient_duration: 8.0,
            window_gradient_ease: Ease::InOutSine,
            // Upstream 3.4.2 ships `enableCloseWindow = false`.
            window_close: false,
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
            drag_params: crate::drag::DragParams {
                max_angle: 15.0,
                sensitivity: 8.0,
                stiffness: 26.0,
                damping: 0.25,
            },
            output: true,
            output_duration: 5.0,
            output_ease: Ease::OutBack,
            items: ItemMotion::default(),
            screen_inventory: true,
            screen_creative: true,
            hud_zoom: true,
            hud_zoom_rewind: false,
            hud_name: true,
            hud_attack: true,
            hud_use: true,
            hud_selector: true,
            hud_lack: true,
            hud_experience: true,
            hud_armor: true,
            hud: HudParams::default(),
            overlay: OverlaySettings::default(),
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

/// Container item motion beyond hover/click (upstream `ContainerItemTween` and the same-item shake).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct ItemMotion {
    pub same_item: bool,
    pub same_item_delay: f32,
    pub same_item_shake_duration: f32,
    pub same_item_shake_wait: f32,
    pub same_item_shake_strength: f32,
    pub same_item_shake_frequency: f32,
    pub quick: bool,
    pub quick_duration: f32,
    pub move_item: bool,
    pub move_duration: f32,
    pub move_ease: Ease,
    pub finish: bool,
    pub finish_strength: f32,
    pub finish_duration: f32,
    pub pickup: bool,
    pub pickup_duration: f32,
    pub pickup_ease: Ease,
}

impl Default for ItemMotion {
    /// Defaults of GUI Tween 3.4.2 (`guitween-client.toml`).
    fn default() -> Self {
        Self {
            same_item: true,
            same_item_delay: 8.0,
            same_item_shake_duration: 8.0,
            same_item_shake_wait: 20.0,
            same_item_shake_strength: 1.5,
            same_item_shake_frequency: 1.0,
            quick: true,
            quick_duration: 4.0,
            move_item: true,
            move_duration: 6.0,
            move_ease: Ease::InOutSine,
            finish: true,
            finish_strength: 0.2,
            finish_duration: 6.0,
            pickup: true,
            pickup_duration: 4.0,
            pickup_ease: Ease::InOutSine,
        }
    }
}

impl ItemMotion {
    pub fn same_item_cycle(&self) -> f32 {
        self.same_item_delay + self.same_item_shake_duration + self.same_item_shake_wait
    }
}
