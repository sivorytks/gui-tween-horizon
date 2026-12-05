// SPDX-License-Identifier: MIT
//! Horizon native package entry point.

#![deny(unsafe_code)]

#[path = "lib.rs"]
mod core_logic;

pub use core_logic::{drag, ease, hotbar, settings, tween, window};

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
            mod_api::SettingSpec::toggle("window_close", "Window / Close animation", d.window_close),
            mod_api::SettingSpec::range("close_move_y", "Window / Close offset Y (px)", -600.0, 600.0, 10.0, d.close_move_y as f64),
            mod_api::SettingSpec::toggle("tooltip", "Items / Tooltip fade", d.tooltip),
            mod_api::SettingSpec::range("tooltip_duration", "Items / Tooltip duration (ticks)", 0.0, 40.0, 1.0, d.tooltip_duration as f64),
            mod_api::SettingSpec::toggle("hover", "Items / Hover scale", d.hover),
            mod_api::SettingSpec::range("hover_scale", "Items / Hover scale factor", 1.0, 2.0, 0.05, d.hover_scale as f64),
            mod_api::SettingSpec::toggle("click", "Items / Click pulse", d.click),
            mod_api::SettingSpec::range("click_scale", "Items / Carried item scale", 1.0, 2.0, 0.05, d.click_scale as f64),
            mod_api::SettingSpec::range("click_strength", "Items / Click pulse strength", 0.0, 1.0, 0.05, d.click_strength as f64),
            mod_api::SettingSpec::range("click_duration", "Items / Click pulse duration (ticks)", 0.0, 40.0, 1.0, d.click_duration as f64),
            mod_api::SettingSpec::toggle("drag", "Items / Drag sway", d.drag),
            mod_api::SettingSpec::toggle("output", "Items / Output slot bounce", d.output),
            mod_api::SettingSpec::range("output_duration", "Items / Output bounce duration (ticks)", 0.0, 40.0, 1.0, d.output_duration as f64),
            mod_api::SettingSpec::toggle("hud_zoom", "Hotbar / Selected item zoom", d.hud_zoom),
            mod_api::SettingSpec::toggle("hud_zoom_rewind", "Hotbar / Reverse interrupted zoom", d.hud_zoom_rewind),
            mod_api::SettingSpec::toggle("hud_name", "Hotbar / Selected item name", d.hud_name),
            mod_api::SettingSpec::toggle("hud_attack", "Hotbar / Attack rotation", d.hud_attack),
            mod_api::SettingSpec::toggle("hud_use", "Hotbar / Item use pulse", d.hud_use),
            mod_api::SettingSpec::toggle("hud_selector", "Hotbar / Selection movement", d.hud_selector),
            mod_api::SettingSpec::toggle("hud_lack", "Hotbar / Empty hand shake", d.hud_lack),
            mod_api::SettingSpec::toggle("hud_experience", "HUD / Experience level", d.hud_experience),
            mod_api::SettingSpec::toggle("hud_armor", "HUD / Armor change", d.hud_armor),
        ];
        for spec in specs {
            registrar.register_setting(spec).expect("invalid GUI Tween setting declaration");
        }
    }
}
