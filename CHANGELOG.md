# Changelog

## 0.1.2

- New mod icon.
- Smooth scrolling on the settings screen.
- The window close snapshot is no longer drawn over pause, options, chat or other mods' screens.
- Hover follows the slot instead of screen coordinates (window resize, recipe book, Creative scrolling); scales no longer multiply; the front slot highlight is hidden while hovering.
- An item under the cursor is no longer mistaken for the carried stack.
- The tooltip no longer fades again between filled slots; the click pulse only plays on slots; quick-craft previews scale while dragging.
- Dropping with an empty hand shakes the slot; no spurious hotbar zoom after pause; alpha is clamped for overshooting easings.
- Boss bar state is cleared on leaving a world, and an untitled bar no longer stops the others.
- Hotbar and chat effects yield to Smooth Scrolling only when those options are enabled there.
- Cooperates with Inventory Dynamics instead of animating the same stack twice.

Checked in game on Windows x64, Nightly `11cd443`. Not checked: comparisons at different frame rates, Inventory Dynamics with flight or swing turned off, boss bars across world exits.

## 0.1.1

- Added a package for Horizon Nightly 2026-12-06 (`11cd443`, commit `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be`), the build the Horizon mod registry is pinned to.
- The close-tick hook now targets `Game::hud_layers_into`: in that build `hud_layers` is `#[cfg(test)]`-only and the mixin engine rejects it (`E_MIXIN_NOT_REPLACEABLE`). No other source change.
- Packages for Nightlies `0b14f8a` and `f1bb66f` stay available from the `0.1.0` release.

## 0.1.0 (stable)

- Promoted the beta.2 feature set to the first stable release.
- Includes the categorized in-game settings screen, editable settings with reset controls, tooltips, and save/discard behavior.
- Provides separate exact-build packages for Horizon Nightly `0b14f8a` (2026-11-18) and `f1bb66f` (2026-11-22).
- Retains the documented compatibility limits and installation guidance.

## 0.1.0-beta.2 (closed beta)

- Redesigned the in-game settings screen (`Options -> Mods -> GUI Tween -> Config`) as a custom categorized screen with purple-accented section headers, sliders, toggles, 31-curve easing cyclers, per-row `Reset` buttons, hover tooltips, header icon, and `Exit without saving` / `Save and exit` footer. Removed the temporary `Settings view` filter.
- Added a DonationAlerts support card at the bottom of the settings screen (`https://www.donationalerts.com/r/sivorytks`) using Horizon's link confirmation prompt.
- Added a separate native package for Horizon Nightly 2026-11-22 (`f1bb66f`) alongside the 2026-11-18 (`0b14f8a`) package.
- Added a repeatable in-game smoke test for window, item, HUD, chat, and boss-bar effects, with checks for inventory and chat state.

## 0.1.0-beta.1 (closed beta)

- Added style presets, an in-game reset, and grouped settings with tooltips.
- Improved item-flight reconciliation during rapid actions, and reduced per-frame container rendering work.
- Added packaged icon and MIT attribution for the port and original artwork.

## 0.1.0-alpha.5 (development)

- Added container item motion: shift-click and swap flight with an arrival punch, place pulse, quick-craft pulse and same-item shake while carrying.
- Added per-screen toggles for the inventory/containers and the creative inventory.
- Added settings for each item motion effect.
- Fix: player movement, camera and keys return immediately after closing a screen. The close animation is now drawn from a
  snapshot of the last screen frame after the real close; close-to-control latency equals vanilla Horizon.
- Fix: a close during an opening starts from the rest pose, as upstream.
- Change: the window close animation is off by default, matching the shipped GUI Tween 3.4.2 config.
- Fix: the tooltip fade applies to text only, as rendered by GUI Tween 3.4.2 on Minecraft 26.3.
- Fix: a stack placed under the pointer returns from the hover scale.
- Dev aids: `GUI_TWEEN_PROBE` (animation tick in a corner pixel), timed Java/Horizon capture and analysis scripts.

## 0.1.0-alpha.4 (development)

- Added the chat panel entrance and exit and the new-message slide and fade.
- Added boss bar entrance and exit, a title fade, and a shake on decreasing progress.
- Added settings for each effect, with separate movement and fade durations and adjustable close speed and shake strength.

## 0.1.0-alpha.3 (development)

- Added the Java-style selected item zoom, selected name entrance, attack rotation, item-use scale, experience level pulse, armor transitions and empty-hand selector shake.
- Added selector movement with wheel wrapping. A loaded Smooth Scrolling package owns selection movement in a combined build.
- Added a Java reference fixture that captures inventory effects from the game framebuffer.
- Added the optional Java zoom rewind transition and reduced inventory render bookkeeping.

## 0.1.0-alpha.2 (unreleased, not published)
- Fix: 3D item scissors follow sliding windows; output bounce stays scoped to the result and its count.
- Fix: the window fade now applies to text and item models only; panel sprites stay opaque, as upstream (`pushAlpha`). Found by frame comparison with GUI Tween 3.4.2.
- Carried item: scale (click_scale, default 1.2) and drag sway with spring return (port of DragTween), click pulse.
- Output slot bounce for crafting result (200), furnace family (302) and anvil, smithing, loom, stonecutter, grindstone (650); slot ids measured in game.
- Item scale also moves the 3D-model scissor and count text; cursor aligned to the animated window.
- New settings: click pulse, carried scale, strength, duration, drag sway, output bounce and duration.
- Dev aids: `GUI_TWEEN_TIME_SCALE`, `GUI_TWEEN_LOG_SLOTS`.

## 0.1.0-alpha.1 (unreleased, not published)
- Easing core: all 31 upstream curves, bit-compatible within 1e-6 with the Java implementation (`scripts/parity/run.ps1`), frame-rate independent tweens.
- Inventory / creative screens: open (slide + fade + backdrop fade) and close (animated, intercepts Escape / inventory key) animations; quick open/close safe.
- Item tooltip fade-in; item hover scale.
- Horizon settings page entries to disable each effect (general, open, close, tooltip, hover) and tune offsets/durations/scale.
- Coexists with Smooth Scrolling 0.1.0-rc.3 in one build.
