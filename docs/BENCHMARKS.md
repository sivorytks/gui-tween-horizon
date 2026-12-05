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
