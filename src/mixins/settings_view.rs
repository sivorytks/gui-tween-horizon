// SPDX-License-Identifier: MIT
fn settings_view(_original: (), game: &mut Game<'_>, index: usize) {
    crate::game::options::gui_tween_host::filter_settings_view(game, index);
}
