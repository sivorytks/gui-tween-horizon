# Feature Coverage

Status values: not started / implemented / functionally verified / visually compared / parity verified.
Source: upstream README at the pinned commit. Horizon maps every container (chest, furnace, crafting...) to `Screen::Inventory`, plus `Screen::Creative`.

| Area | Feature | Status |
| --- | --- | --- |
| Window | Open slide + fade, backdrop fade | functionally verified in game (creative inventory only) |
| Window | Close slide + fade (Escape / inventory key), quick open/close | functionally verified in game (creative inventory only) |
| Window | Per-screen exclusion list, debug window | not started |
| Window | JEI/REI/EMI panel animation | out of scope on Horizon |
| Items | Tooltip fade-in | functionally verified on a chest stack in Horizon; Java curve comparison pending |
| Items | Hover scale | observed in Horizon before and after settling; count glyphs and 3D scissors follow the transform |
| Items | Click pulse, output-slot bounce, drag rotation + spring | crafting-result bounce visually compared with Java; final candidate captures include click and carried motion in Horizon; furnace-family and station results pending; same-item shake and quick-craft not started |
| Input | Cursor, click targets, drag-and-drop during animation | functionally verified; the cursor is adjusted for the window offset, and the final candidate moved both a crafting result and a carried stack successfully |
| Hotbar | All hotbar effects | not started (left to Smooth Scrolling's hotbar; no double animation because this mod does not touch the HUD) |
| Chat | Open/close, new message slide-in | not started |
| Boss bar | Appear, disappear, hurt shake | not started |
| Easing | 31 easing types (Linear + 10 families x 3) | parity verified against upstream Java (31 x 201 samples) |
| Data | `window_slots` JSON | not started |
| Config | Horizon settings entries (toggles, offsets, durations, scale) | implemented, in-game UI not opened/verified |
| Compat | Smooth Scrolling 0.1.0-rc.3 built together, creative scroll + inventory open/close | functionally verified; Smooth Swapping not tested (not available locally) |
