# Feature Coverage

Status values: not started / implemented / functionally verified / visually compared / parity verified.
Source: upstream README at the pinned commit. Horizon maps every container (chest, furnace, crafting...) to `Screen::Inventory`, plus `Screen::Creative`.

| Area | Feature | Status |
| --- | --- | --- |
| Window | Open slide + fade, backdrop fade | visually compared with Java; tested in Horizon inventory |
| Window | Close slide + fade (Escape / inventory key), quick open/close | visually compared with Java; tested in Horizon inventory |
| Window | Per-screen exclusion list, debug window | not started |
| Window | JEI/REI/EMI panel animation | out of scope on Horizon |
| Items | Tooltip fade-in | visually compared across frame sequences of a chest tooltip |
| Items | Hover scale | visually compared across frame sequences; count glyphs and 3D scissors follow the transform |
| Items | Click pulse, output-slot bounce, drag rotation + spring | visually compared for chest pickup, sway and return, and crafting result; furnace (302) and anvil (650) results functionally verified in Horizon |
| Items | Same-item shake and quick-craft | not started |
| Input | Cursor, click targets, drag-and-drop during animation | functionally verified; the cursor is adjusted for the window offset, and the final candidate moved both a crafting result and a carried stack successfully |
| Hotbar | Selected item zoom and name, attack and item use, empty hand | functionally verified in Horizon alpha.3 candidate using number selection, a sword, bow and dropping the last stack item |
| Hotbar | Selector movement and wheel wrap | implemented; tested in the combined build with Smooth Scrolling owning selector movement |
| HUD | Experience number and armor | functionally verified in Horizon alpha.3 candidate, including armor removal to zero |
| Chat | Open/close, new message slide-in | not started |
| Boss bar | Appear, disappear, hurt shake | not started |
| Easing | 31 easing types (Linear + 10 families x 3) | parity verified against upstream Java (31 x 201 samples) |
| Data | `window_slots` JSON | not started |
| Config | Horizon settings entries (toggles, offsets, durations, scale) | implemented, in-game UI not opened/verified |
| Compat | Smooth Scrolling 0.1.0-rc.3 | combined alpha.3 build tested with wheel wrap in both directions and number selection; static selector mode pending |
