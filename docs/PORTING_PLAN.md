# Porting Plan

## Upstream pin
| Item | Value |
| --- | --- |
| Project | GUI Tween (Minecraft GUI animations) |
| Official page | https://modrinth.com/mod/gui-tween (project id `6aRXFBGk`, owner `remarxk`) |
| Repository | https://github.com/remarxk/GUI-Tween (linked from the Modrinth page as source) |
| Branch / commit | `26.1` / `574b43878f15dbc3f85ed7ce3f57a25b24c4a664` (2026-10-16, "sync 26.3 changes") |
| Version at pin | `gradle.properties`: 3.4.1 (Modrinth lists later 3.4.x builds for other loaders/branches; no GitHub releases or tags exist) |
| Local copy | `upstream/GUI-Tween/` (shallow clone, git-ignored, 438 KB) |
| Licence | MIT, "Copyright (c) 2024 GUITween" |

## Licensing result
- Source and bundled assets (icon, sprites, lang JSON, window_slots JSON) are in the same MIT repository; no separate asset licence and no third-party notices found in sources.
- MIT permits a Rust port and public redistribution if the copyright notice and licence text are kept. Add `LICENSE` (upstream text) and `NOTICE.md` crediting remarxk/GUITween.
- Caveats: do not copy sprites that imitate vanilla Minecraft textures without checking; Fzzy Config (upstream dependency) is not copied.

## Existing Horizon port
No GUI Tween port found: Modrinth search, public `horizon-rust` org repositories and playhorizon.dev/mods list. The `horizon-rust/horizon-mods` registry repository is not publicly readable, so it could not be searched. Re-check before publishing.

## Horizon resources (read-only, referenced in place)
Root: `C:\Users\admin\Desktop\smooth scrolling port`
- SDK (signed, pinned `0b14f8a`): `references/horizon/0b14f8a-sdk` (`archives/sdk.json` pins Rust 1.99.1, x86_64-pc-windows-gnu)
- Horizon source: `references/horizon/0b14f8a-source`; launcher: `references/horizon/launcher-0.2.78/horizon-launcher.exe`
- Build / packaging: `smooth-scrolling-port/scripts/build-native.ps1`, `verify-install.py`; mod layout: `horizon-mod.toml`, `Cargo.native.toml`, `src/native_lib.rs`
- Test methodology: `scripts/start-test-client.ps1`, `test-*.ps1`, `progress/PARITY.md`; benchmarks: `bench-*.ps1`, `progress/EFFICIENCY.md`
- Official template (newer): https://github.com/horizon-rust/horizon-mod-template
- Target: Horizon nightly 2026-11-18, Minecraft 26.3. Run one game client at a time.

## Phases (no implementation started)
1. SDK survey: confirm hook points for screen open/close, hotbar, chat, boss bar, item rendering (`api/points.json`, `surface.json`). Record gaps in `SDK_LIMITATIONS.md`.
2. Core: easing set (26 types) and tween engine as pure Rust with unit tests.
3. Features by priority (see `FEATURE_COVERAGE.md`): window open/close, hotbar, chat, boss bar, item animations.
4. Config UI and data-pack slots.
5. Benchmarks, parity checks, packaging as `.hmod`.
