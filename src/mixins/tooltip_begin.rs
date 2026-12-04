// SPDX-License-Identifier: MIT
fn tooltip_begin(game: &Game<'_>, batch: &HudBatch, stack: &ItemStack) {
    crate::game::options::gui_tween_host::tooltip_begin(game, batch, stack);
}
