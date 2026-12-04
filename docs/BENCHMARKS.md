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
