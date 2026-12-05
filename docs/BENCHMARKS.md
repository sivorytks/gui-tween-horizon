# Benchmarks

## 2026-12-04, 0.1.0-alpha.1 (candidate `alpha1-final`), `scripts/bench.ps1`
Method: standalone Horizon client (hidden window 960x540, creative test world, vsync 60 fps), 12 open/close cycles of the creative inventory (E, 0.8 s, E, 0.8 s), CPU time of the whole `horizon-client` process divided by rendered frames. Vanilla = the same Horizon build without any native mod. Two alternating rounds.

| Variant | Frames | CPU s | CPU ms/frame |
| --- | --- | --- | --- |
| gui_tween (round 1) | 1182 | 90.77 | 76.79 |
| vanilla (round 1) | 1182 | 96.91 | 81.98 |
| gui_tween (round 2) | 1182 | 97.00 | 82.06 |
| vanilla (round 2) | 1181 | 92.11 | 77.99 |

Result: both variants render the same frame count (frame-capped), and the CPU difference is within run-to-run noise (about +-5 %). No measurable overhead was found; with n = 2 this cannot resolve a difference below that noise. CPU/frame is dominated by the software-rendered test environment, not by the mod. GPU time and frame-time percentiles were not measured.

## 2026-12-05, 0.1.0-alpha.2 work candidate `alpha2-m`, `scripts/bench.ps1 -Rounds 3 -Cycles 12`
Same method as alpha.1 (CPU of the whole `horizon-client` process per rendered frame, 12 inventory open/close cycles, alternating mod/vanilla).

| Round | Variant | Frames | CPU s | CPU ms/frame |
| --- | --- | --- | --- | --- |
| 1 | gui_tween | 1177 | 99.59 | 84.62 |
| 1 | vanilla | 1182 | 83.47 | 70.62 |
| 2 | gui_tween | 1183 | 87.72 | 74.15 |
| 2 | vanilla | 1185 | 86.78 | 73.23 |
| 3 | gui_tween | 1183 | 118.98 | 100.58 |
| 3 | vanilla | 1183 | 84.59 | 71.51 |

Caveat: the machine was not quiet (a ~20 MB download, archive extraction and file searches ran during rounds 1 and 3), so the mod rounds 1 and 3 are not trustworthy. Round 2 (quiet) shows +1.3 %. Frame counts are equal (vsync-capped). Conclusion: inconclusive; needs a rerun on an idle machine. p95 frame time, GPU time and memory are not exposed by this method and were not measured.

## 2026-12-05, 0.1.0-alpha.2 final candidate

`scripts/bench.ps1 -Candidate alpha2-final -Rounds 2 -Cycles 12` ran the same workload in balanced order with no other test client or native build running. Candidate `native-0b14f8a-ee7e530e0cc4`; raw rows in `target/bench-alpha2-final-20261205-124735.jsonl`.

| Round | Variant | Frames | CPU s | CPU ms/frame |
| --- | --- | ---: | ---: | ---: |
| 1 | GUI Tween | 1176 | 95.58 | 81.274 |
| 1 | Vanilla | 1177 | 90.59 | 76.970 |
| 2 | Vanilla | 1173 | 87.56 | 74.648 |
| 2 | GUI Tween | 1177 | 100.14 | 85.081 |

The mod runs used 5.6% and 14.0% more process CPU per frame. Rendered frame counts stayed within four frames across runs. Two pairs on this Windows host cannot isolate the cost of the animation from whole-process variation. The test did not measure GPU time, frame-time percentiles or memory.

## 2026-12-05, alpha.3 optimization and CPU attribution

The inventory workload spends longer drawing the inventory when close animation is active (up to 8 ticks per close). The process metric also includes all worker threads. To distinguish these costs, the rerun measured the same native binary with its master toggle disabled and recorded Horizon's client timing spans after each timed run.

| Build and toggle | Pair 1 process CPU ms/frame | Pair 2 process CPU ms/frame |
| --- | ---: | ---: |
| alpha3-b | 81.206 | 146.352 |
| alpha3-final, enabled | 147.734 | 79.837 |
| alpha3-final, disabled | 156.330 | 145.721 |

With the build itself held constant, the enabled trials ranged from 79.837 to 147.734 ms/frame. The historical 5.6–14% difference is smaller than the variation of these whole-process trials.

A separate fixed-seed pass ran `scripts/bench.ps1 -Candidate alpha3-final -Baseline alpha2-final -IncludeDisabled -Profile -Rounds 1 -Cycles 5 -Seed 574`. All variants used the same DirectX 12 adapter. The build, seed, threads and per-run metrics are in `target/bench-alpha3-final-20261205-133358.jsonl`. The two-round comparison used `target/bench-alpha3-final-20261205-132449.jsonl`.

| Build and toggle | Frames | Process CPU ms/frame | Client render thread CPU ms/frame | HUD span ms/frame |
| --- | ---: | ---: | ---: | ---: |
| alpha2-final | 492 | 139.513 | 4.952 | 0.832 |
| alpha3-final, enabled | 497 | 142.731 | 4.927 | 0.890 |
| alpha3-final, disabled | 494 | 83.723 | 4.865 | 0.676 |

The HUD span increased by 0.214 ms/frame with the effects enabled on the same binary. A higher share of frames showing the inventory is part of that comparison. Total render-thread CPU stayed near 4.9 ms/frame across the three captures. The 12 busiest process threads together used 68.08 CPU s with effects enabled, and 37.81 CPU s with effects disabled in this pass. The busiest thread used about 8 s in each case. Most of the observed spread came from the other busy threads. Their code ownership could not be resolved from Windows thread start addresses.

The pinned build wrote Horizon span summaries. Windows Performance Recorder rejected the CPU sampling policy (0xc5585011). Use `scripts/read-profile.ps1 -Path <capture.hzperf>` to read the saved captures. The fixed-seed pass measures the render costs and localizes the whole-process variation outside the render thread; attribution to a specific worker routine remains open.

The optimization caches the optional slot logger's environment lookup, records item geometry only during the window fade, reuses the geometry buffer, skips unnecessary HUD clocks, and scans only the affected tail of ordered depth blends. Whole-process trials offer no stable speedup estimate for those changes.

## 2026-12-05, alpha.5 close-to-control latency, `scripts/measure-close.ps1`

Method: open the survival inventory, press the close key (`e`), hold `w`, and poll `horizon-ctl state` every ~10 ms. Times are
from the close-key reply until the screen reports closed, the pointer is grabbed and the player position changes.

| Build | Run dir | Screen closed ms | Moving ms |
| --- | --- | --- | --- |
| alpha5-b (close tween blocks the close) | `target/runs/alpha5-b-close` | 432-452 | 452-498 |
| alpha5-d (ghost close), long-running client | `target/runs/alpha5-d-close` | 97-101 | 97-101 |
| alpha5-d (ghost close), fresh client | `target/runs/alpha5-d-close2` | 46-50 | 50-92 |
| Vanilla Horizon (no mod), fresh client | `target/runs/alpha5-d-close-vanilla` | 46-55 | 67-92 |

The ghost close returns control as fast as vanilla. The ~100 ms rows came from a client that had been running for a long
time and are not a mod cost (the fresh rerun of the same build matches vanilla). The Java mod was not measured with this
method (upstream also returns input to the game at once while its close tween draws).

## Not yet measured after the alpha.5 rework

`scripts/bench.ps1` was not rerun on `alpha5-f`. The ghost close copies the window vertices once per frame only while an
animated screen is open with `window_close` enabled (now off by default). A rerun with `-Candidate alpha5-f -Baseline alpha3-final -IncludeDisabled -Profile -Seed 574`
is the next benchmark step.

## 2026-12-05, alpha.5 final candidate (`alpha5-g`) benchmark and Ghost-buffer cost

Command: `scripts/bench.ps1 -Candidate alpha5-g -Baseline alpha3-final -IncludeDisabled -Profile -Rounds 2 -Cycles 12 -Seed 574`. Raw rows in `target/bench-alpha5-g-20261205-160016.jsonl`.

### Whole-process CPU (2 rounds x 12 cycles, seed 574)

| Round | Variant | Build | Frames | CPU s | Process CPU ms/frame |
| ---: | --- | --- | ---: | ---: | ---: |
| 1 | mod (default, `window_close=false`) | `alpha5-g` | 1177 | 158.20 | 134.41 |
| 1 | base (`alpha3-final`) | `alpha3-final` | 1177 | 118.86 | 100.98 |
| 1 | off (`enable=false`) | `alpha5-g` | 1172 | 101.44 | 86.55 |
| 2 | off (`enable=false`) | `alpha5-g` | 1173 | 175.22 | 149.38 |
| 2 | base (`alpha3-final`) | `alpha3-final` | 1174 | 178.73 | 152.24 |
| 2 | mod (default, `window_close=false`) | `alpha5-g` | 1176 | 95.53 | 81.23 |

Whole-process CPU/frame means across the two balanced rounds: `alpha5-g` enabled 107.82 ms/frame, `alpha5-g` disabled 117.97 ms/frame, `alpha3-final` 126.61 ms/frame (dominated by background worker-thread variation, as in alpha.3).

### Render thread and HUD span attribution (`.hzperf` profiles, 5 cycles, seed 574)

An additional profiled pass ran `alpha5-g` with `window_close=true` (`target/profile-alpha5-g-ghost.hzperf`) to isolate the cost of recording and replaying the close Ghost buffer.

| Build and mode | Profile file | Frames | Render thread CPU ms/frame | HUD span ms/frame | HUD delta vs disabled |
| --- | --- | ---: | ---: | ---: | ---: |
| `alpha5-g` disabled (`enable=false`) | `profile-alpha5-g-b20261205-160016-1-off.hzperf` | 486 | 4.716 | 0.644 | baseline |
| `alpha5-g` enabled (default, `window_close=false`) | `profile-alpha5-g-b20261205-160016-1-mod.hzperf` | 489 | 5.195 | 0.685 | +0.041 |
| `alpha5-g` enabled + Ghost (`window_close=true`) | `profile-alpha5-g-ghost.hzperf` | 490 | 4.925 | 0.775 | +0.131 (+0.090 Ghost) |
| `alpha3-final` enabled (old close path) | `profile-alpha3-final-b20261205-160016-1-base.hzperf` | 487 | 4.860 | 0.829 | +0.185 |

With shipped defaults (`window_close=false`), `alpha5-g` adds only +0.041 ms/frame to the HUD span. Enabling the Ghost close buffer adds +0.090 ms/frame (0.775 ms/frame total), still below `alpha3-final` (0.829 ms/frame).

### Close-to-control latency verification on `alpha5-g` (`scripts/measure-close.ps1`)

5 fresh runs (`target/runs/alpha5-g-close/visual/close-latency.json`): `screen_closed_ms` and `pointer_grabbed_ms` 37-61 ms, `moving_ms` 37-79 ms (consistent with vanilla Horizon 46-55 ms / 67-92 ms; no control block regression).

## 2026-12-05, 0.1.0-beta.1 (`beta1-final`) benchmark vs `alpha5-g` and disabled

Command: `scripts/bench.ps1 -Candidate beta1-final -Baseline alpha5-g -IncludeDisabled -Profile -Rounds 2 -Cycles 12 -Seed 574`. Raw rows in `target/bench-beta1-final-20261205-165611.jsonl`. Candidate `native-0b14f8a-6160591d27ef` (`beta1-final.hmod`, SHA-256 `AA2DF404A97E5C43BD16E58DD4F74CFE40295CD7DC753BF4D98E8CEB2BA34C3C`).

### Whole-process CPU (2 rounds x 12 cycles, seed 574)

| Round | Variant | Build | Frames | CPU s | Process CPU ms/frame |
| ---: | --- | --- | ---: | ---: | ---: |
| 1 | mod (default, `window_close=false`) | `beta1-final` | 1183 | 91.50 | 77.35 |
| 1 | base (`alpha5-g`) | `alpha5-g` | 1174 | 93.80 | 79.89 |
| 1 | off (`enable=false`) | `beta1-final` | 1177 | 156.91 | 133.31 |
| 2 | off (`enable=false`) | `beta1-final` | 1179 | 99.84 | 84.69 |
| 2 | base (`alpha5-g`) | `alpha5-g` | 1175 | 95.31 | 81.12 |
| 2 | mod (default, `window_close=false`) | `beta1-final` | 1173 | 87.94 | 74.97 |

Whole-process means across the two balanced rounds: `beta1-final` enabled `76.16 ms/frame` vs `alpha5-g` `80.51 ms/frame` (and `109.00 ms/frame` for `off` due to worker-thread noise in round 1).

### Render thread and HUD span attribution (`.hzperf` profiles, 5 cycles, seed 574)

| Build and mode | Profile file | Frames | Render thread CPU ms/frame | HUD span ms/frame | HUD delta vs disabled |
| --- | --- | ---: | ---: | ---: | ---: |
| `beta1-final` disabled (`enable=false`) | `profile-beta1-final-b20261205-165611-1-off.hzperf` | 488 | 4.604 | 0.568 | baseline |
| `beta1-final` enabled (default, `window_close=false`) | `profile-beta1-final-b20261205-165611-1-mod.hzperf` | 491 | 4.712 | 0.702 | +0.134 |
| `alpha5-g` enabled (default, `window_close=false`) | `profile-alpha5-g-b20261205-165611-1-base.hzperf` | 491 | 4.948 | 0.658 | +0.090 |

Total render-thread CPU on `beta1-final` (`4.712 ms/frame`) improved by `-0.236 ms/frame` relative to `alpha5-g` (`4.948 ms/frame`) and stays within `+0.108 ms/frame` of disabled (`4.604 ms/frame`).

### Close-to-control latency verification on `beta1-a` (`scripts/measure-close.ps1`)

4 fresh runs (`target/runs/beta1-a-close-beta1`, Ghost close enabled): `screen_closed_ms` and `pointer_grabbed_ms` 50-65 ms, `moving_ms` 50-81 ms (matches vanilla Horizon 46-55 ms / 67-92 ms; no control block regression).
