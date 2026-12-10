# GUI Tween for Horizon — Installation and Verification (`0.1.1`)

**GUI Tween for Horizon `0.1.1`**, an **unofficial native Rust port** of [GUI Tween](https://github.com/remarxk/GUI-Tween) (originally by **remarxk**) for Horizon.

> This is a stable release; known limitations below still apply. This project is not affiliated with or endorsed by remarxk or the Horizon team.

---

## 1. Exact Compatible Horizon Version

Native Horizon mods are pinned to an exact Horizon build and mixin ABI. Choose the package for your installed nightly.

| Horizon Nightly | Exact commit | Package |
| --- | --- | --- |
| 2026-11-18 | `0b14f8acfd97fa2c750e42795249dcc981178ca4` | `gui-tween-0.1.0-horizon-0b14f8a.hmod` (release `v0.1.0`) |
| 2026-11-22 | `f1bb66f353cf67f2aa4665293fc75c8d91186fc7` | `gui-tween-0.1.0-horizon-f1bb66f.hmod` (release `v0.1.0`) |
| 2026-12-06 | `11cd4438f756aa5ed1fb90802dfde0cf7a9e38be` | `gui-tween-0.1.1-horizon-11cd443.hmod` (release `v0.1.1`) |

- **Mixins ABI**: `e59da9094f0c2fdda6c627fe9eff22dec6a906f0`
- **Minecraft version**: `26.3`
- **Mod API**: `0.2` (client-side)

Attempting to build or load this package on a different Horizon Nightly commit will fail version validation in the launcher.

## 2. Package & Verification

- **SHA-256 for the 2026-11-18 package**: `26D18D139DCE4B617D63B2F18607FA40CD379D68A9393FDFFBE15B7A1EED9DDD`
- **SHA-256 for the 2026-11-22 package**: `2A0C94818AB950557A2FD23F2292AE9F9272B65236A8FC6D5FD068D8E50D612E`
- **SHA-256 for the 2026-12-06 package** (`gui-tween-0.1.1-horizon-11cd443.hmod`): `36294A5AFB3AF704E9D020477352042780B043DC6C7B81F7E9FD4CFCA9EE04FE`
- **Packaged icon**: `icon.png` (`256×256` lossless PNG, `6 023` bytes, SHA-256 `0B65F6CC549DF6848D8BC6BE409091C653EB8C3F35FB3EA0BA9E80829C1A2964`), validated by Horizon Launcher (`horizon-mod-package`) and rendered in both the in-game Mods list and details card.

To verify the checksum on Windows (PowerShell):

```powershell
Get-FileHash .\gui-tween-0.1.0-horizon-0b14f8a.hmod -Algorithm SHA256
```

## 3. Installation Instructions

We recommend testing in a **fresh/separate game profile or instance** first.

1. Open **Horizon Launcher** and select an instance pinned to one of the nightlies listed above.
2. Place the matching `.hmod` into your instance's native mods folder (or install it from local file in Horizon Launcher's Mods page).
3. Start the native build / launch the game (Horizon Launcher compiles native Rust mods once against the pinned Horizon build; this typically takes ~1–2 minutes on first install).
4. Once in-game, open **Options -> Mods**:
   - Confirm **GUI Tween `0.1.0`** appears in the list with its purple `GUI TWEEN` icon.
   - Select **GUI Tween** and click **Config** to inspect or change settings.

### Settings Tips
- Settings are organized into 8 purple-accented categories (`General`, `Window`, `Items`, `Container Motion`, `Hotbar`, `HUD`, `Chat`, and `Boss Bar`) inside a single scrollable screen with per-row `Reset` buttons.
- Hover over any row to see its tooltip and default value from GUI Tween 3.4.2.
- **`Style preset`** switches immediately in the draft between `Default`, `Simple`, and `Complete` (`Complete` turns on the Ghost window close animation).
- **`Reset all settings`** restores every setting in the draft to GUI Tween 3.4.2 defaults.
- **`Debug overlay`** displays the container screen ID and red slot numbers over open inventories (helpful when reporting container bugs).
- Changes are held in a draft until you click **`Save and exit`** (or discarded on **`Exit without saving`** / `Esc`).
- The **DonationAlerts** support card sits at the bottom of the list and opens Horizon's confirmation prompt before opening the link.

## 4. Known Limitations

- **Pinned Horizon commit**: Each package targets one nightly. Other nightly builds require their own exact SDK and a new build.
- **Window close animation off by default**: Matches shipped Java GUI Tween `3.4.2` (`enableCloseWindow = false`). Turning `[Window] Close animation` ON uses Ghost rendering so WASD and camera control return immediately (~50–65 ms, matching vanilla Horizon).
- **Per-screen exclusions**: Horizon maps all container screens (inventory, chest, barrel, furnace, crafting table, anvil, villager trading) to `Screen::Inventory` and Creative to `Screen::Creative`, so upstream's per-class `disableNames` list is exposed as two toggles (`[Window] Animate containers` and `[Window] Animate creative`).
- **JEI / REI / EMI**: Not applicable in Horizon; JEI panel animation settings are omitted.
- **Custom datapack `window_slots` JSON**: Not applicable; Horizon reports slot IDs and container types directly.
- **Mod compatibility**:
  - **Smooth Scrolling `0.1.0`** (published stable for `0b14f8a`): Tested and compatible in normal mode, `Static Selector = true` mode, and Universal Smooth Scrolling on the GUI Tween settings screen (GUI Tween automatically yields hotbar selector glide and chat message slide-in to Smooth Scrolling).
  - **Zoom (`3.0.3`)**: Loads alongside GUI Tween without crashing or affecting GUI Tween, though `zoom-3.0.3` targets Nightly `f00125f` WASM ABI (`3.0.0` for `0b14f8a` is no longer hosted).
  - **Jade / Resourcify**: Not present in Horizon's official mod catalog for `0b14f8a`; untested.

## 5. How to Submit a Bug Report

If you encounter a visual glitch, animation mismatch, input delay, or crash, please include:

1. **Exact Horizon build & mod package** (include the Nightly commit and the package SHA-256).
2. **Display & performance setup**: Window resolution, GUI Scale, Max FPS / VSync setting, and GPU/renderer (Vulkan or DirectX 12).
3. **Other installed mods** (especially Smooth Scrolling or any UI/HUD/tooltip mods).
4. **Steps to reproduce**: Exact container type (chest, barrel, furnace, anvil, villager trading, etc.) or action sequence.
5. **Evidence**:
   - Screenshot or short clip (if a container slot issue, turn on `[General] Debug overlay` so slot IDs are visible).
   - Your game log (`logs/latest.log`).
   - Your modified settings files from `horizon-mods/.horizon-mod-data/gui_tween/` (if non-default).

---

*Original GUI Tween by remarxk (MIT License, https://github.com/remarxk/GUI-Tween). See `LICENSE` and `NOTICE.md` inside the package.*
