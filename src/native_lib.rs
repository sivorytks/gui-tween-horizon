// SPDX-License-Identifier: MIT
//! Horizon native package entry point.

#![deny(unsafe_code)]

#[path = "lib.rs"]
mod core_logic;

pub use core_logic::{ease, settings, tween, window};

#[derive(Default)]
struct GuiTween;

#[mod_api::horizon_mod]
impl mod_api::Hooks for GuiTween {
    fn register(&self, registrar: &mut dyn mod_api::Registrar, _: &mod_api::RegistrationContext) {
        let d = settings::Settings::default();
        let specs = [
            mod_api::SettingSpec::toggle("enable", "General / Enable GUI Tween", d.enable),
            mod_api::SettingSpec::toggle("window_open", "Window / Open animation", d.window_open),
            mod_api::SettingSpec::range("window_move_y", "Window / Open offset Y (px)", -300.0, 300.0, 5.0, d.window_move_y as f64),
            mod_api::SettingSpec::range("window_duration", "Window / Open duration (ticks)", 0.0, 40.0, 1.0, d.window_move_duration as f64),
        ];
        for spec in specs {
            registrar.register_setting(spec).expect("invalid GUI Tween setting declaration");
        }
    }
}
