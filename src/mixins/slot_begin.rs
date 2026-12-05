// SPDX-License-Identifier: MIT
fn slot_begin(
    game: &Game<'_>,
    batch: &mut HudBatch,
    slot: usize,
    stack: &Option<ItemStack>,
    x: f32,
    y: f32,
) -> std::ops::ControlFlow<()> {
    if crate::game::options::gui_tween_host::slot_begin(game, batch, slot, stack, x, y) {
        std::ops::ControlFlow::Break(())
    } else {
        std::ops::ControlFlow::Continue(())
    }
}
