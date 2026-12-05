# GUI Tween for Horizon

<p align="center">
  <img src="icon.png" alt="GUI Tween for Horizon Icon" width="128" height="128">
</p>

**Unofficial Horizon port of GUI Tween** — a native Rust port of [GUI Tween](https://github.com/remarxk/GUI-Tween) (originally created for Minecraft Java Edition by **remarxk**) for **Horizon**.

[![Support on DonationAlerts](https://img.shields.io/badge/Support-DonationAlerts-ff7b00)](https://www.donationalerts.com/r/sivorytks)

> **Disclaimer:** This is an unofficial community port. It is not affiliated with, sponsored by, or endorsed by **remarxk** or the **Horizon** team.

## Target Compatibility

- **Mod version**: `0.1.0-beta.2`
- **Horizon versions**: `Nightly 2026-11-18` (`0b14f8a`) and `Nightly 2026-11-22` (`f1bb66f`), with a separate package for each exact build.
- **Minecraft version**: `26.3`
- **Mod API**: `0.2` (client-side native Rust mod)
- **Visual & default settings reference**: GUI Tween `3.4.2` (pinned upstream source commit `574b43878f15dbc3f85ed7ce3f57a25b24c4a664`)

## Features

- **Window & Container animations**: Smooth slide-in and item/text fade on inventory, creative, chest, barrel, crafting table, furnace, anvil, and villager trading screens. Optional Ghost close animation (`window_close`, off by default as in 3.4.2) plays independently without delaying WASD or camera input.
- **Container item animations**: Hover scale, tooltip text fade, carried item click pulse, spring-physics drag sway, output slot bounce (`create` and `add` variants), same-item shake, quick-craft pulse, shift-click / number-key swap / double-click `PICKUP_ALL` item flights with destination fake-item protection, arrival punch, and place pulse.
- **Hotbar & HUD animations**: Selected item zoom (with optional rewind), item name entrance, attack swing rotation, item use pulse, smooth hotbar selector glide (yields automatically to Smooth Scrolling), empty-slot shake, experience level pop, and armor equip/remove feedback.
- **Chat & Boss Bar overlays**: Chat input open/close animations, incoming chat message slide-in (yields to Smooth Scrolling), and boss bar show, hide, and damage shake.
- **Configuration**: Open `Options -> Mods -> GUI Tween -> Config` for the custom categorized settings screen (8 purple-accented categories: General, Window, Items, Container Motion, Hotbar, HUD, Chat, and Boss Bar). Includes sliders, toggles, 31 easing curves, per-row `Reset` buttons, `Style` presets (`Default` / `Simple` / `Complete`), `Reset all settings`, hover tooltips, `Exit without saving` / `Save and exit`, and a DonationAlerts support card at the bottom.

## Downloads

Download the `.hmod` for your exact Horizon nightly from [GitHub Releases](https://github.com/sivorytks/gui-tween-horizon/releases). Beta.2 is the current testing release. Selected alpha builds and Beta.1 are available as historical milestones.

See [docs/CLOSED_BETA_TESTING.md](docs/CLOSED_BETA_TESTING.md) for installation instructions, package checksums, known limitations, and bug-reporting guidelines.

## Documentation

- [docs/CLOSED_BETA_TESTING.md](docs/CLOSED_BETA_TESTING.md) — Tester guide (install, known limitations, bug reports)
- [docs/FEATURE_COVERAGE.md](docs/FEATURE_COVERAGE.md) — Feature parity & verification matrix
- [docs/VISUAL_COMPARISON.md](docs/VISUAL_COMPARISON.md) — Timed visual comparison against Java GUI Tween 3.4.2
- [docs/SDK_LIMITATIONS.md](docs/SDK_LIMITATIONS.md) — Horizon native SDK differences and constraints
- [docs/BENCHMARKS.md](docs/BENCHMARKS.md) — Performance profiles and close-to-control latency measurements

## Credits & License

- **Original Java mod**: **GUI Tween** by **remarxk** (`Copyright (c) 2024 GUITween`), https://github.com/remarxk/GUI-Tween — **MIT License**.
- **Native Rust port**: All development work on this port was carried out by AI coding agents **Codex**, **Claude Code**, and **Antigravity** — **MIT License**.
- **Icon (`icon.png`)**: 256×256 Horizon-purple variant derived from the MIT-licensed upstream icon (`common/src/main/resources/assets/guitween/icon.png`).

See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md) for full license terms and attribution.
