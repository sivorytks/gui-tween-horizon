# Feature Coverage

Status values: not started / implemented / functionally verified / visually compared / parity verified.
Source: upstream README at the pinned commit. Horizon maps every container (chest, furnace, crafting...) to `Screen::Inventory`, plus `Screen::Creative`.

| Area | Feature | Status |
| --- | --- | --- |
| Window | Open slide + fade, backdrop fade | visually compared with Java; tested in Horizon inventory |
| Window | Close slide + fade (Escape / inventory key), quick open/close | visually compared with Java; tested in Horizon inventory |
| Window | Per-screen exclusion | implemented as two Horizon toggles (inventory/containers, creative); Horizon exposes no per-class screen names, so upstream `disableNames` cannot be matched one to one |
| Window | Debug window (slot index labels) | not ported (developer aid) |
| Window | JEI/REI/EMI panel animation | out of scope on Horizon |
| Items | Tooltip fade-in | visually compared across frame sequences of a chest tooltip |
| Items | Hover scale | visually compared across frame sequences; count glyphs and 3D scissors follow the transform |
| Items | Click pulse, output-slot bounce, drag rotation + spring | visually compared for chest pickup, sway and return, and crafting result; furnace (302) and anvil (650) results functionally verified in Horizon |
| Items | Same-item shake, quick-craft pulse, shift-click/swap flight with arrival punch, place pulse | visually compared with Java 3.4.2 frame sequences (flight path and count text, place pulse, twin shake); quick-craft and swap functionally verified in Horizon. Changes are classified from slot contents between frames because Horizon has no click-packet hook |
| Items | PICKUP_ALL (double click) fly-to-cursor; destination keeps old contents until arrival | not ported |
| Input | Cursor, click targets, drag-and-drop during animation | functionally verified; the cursor is adjusted for the window offset, and the final candidate moved both a crafting result and a carried stack successfully |
| Hotbar | Selected item zoom and name, attack and item use, empty hand | visually compared with Java, including opt-in zoom rewind |
| Hotbar | Selector movement and wheel wrap | implemented; tested in the combined build with Smooth Scrolling owning selector movement |
| HUD | Experience number and armor | visually compared with Java, including armor removal to zero |
| Chat | Open/close, new message slide-in | visually compared with Java; Escape and Enter verified in Horizon, and closure uses the last rendered input panel with the normal send path |
| Boss bar | Appear, disappear, hurt shake | visually compared across Java and Horizon frame sequences |
| Easing | 31 easing types (Linear + 10 families x 3) | parity verified against upstream Java (31 x 201 samples) |
| Data | `window_slots` JSON | not applicable: Horizon reports slot ids and positions directly |
| Config | Horizon setting toggles, offsets, durations, scale, chat close speed and boss shake strength | registered in native builds; settings used through isolated fixtures |
| Compat | Other Horizon packages (jade, resourcify, zoom) | not tested: packages are not cached locally; testing needs a download |
| Compat | Smooth Scrolling 0.1.0-rc.3 | combined alpha.3 builds tested with static and moving selectors, wheel wrap in both directions and number selection |
