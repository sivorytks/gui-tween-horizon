# GUI Tween -> Horizon native Rust port

## Communication rules (mandatory, permanent)
- Always talk to the user in **Russian**: progress updates, explanations, questions, warnings, reports.
- All subagents must report back in **Russian**.
- Keep **source code, code comments, commit messages and public project documentation in English**.
- Re-read these rules every session and follow them.

## Scope
Port GUI Tween (upstream: github.com/remarxk/GUI-Tween, MIT, pinned in `docs/PORTING_PLAN.md`) to a native Horizon mod in Rust.
Current state and next steps live in `docs/PROGRESS.md`; the full handoff (commands, evidence, dead ends) is `HANDOFF.md`.
Other agents (Codex, Gemini in Antigravity) follow `AGENTS.md`, which defers to these rules.

## Read-only neighbours (never modify)
`C:\Users\admin\Desktop\smooth scrolling port` (reference: SDK, launcher, scripts, Java sources), Particular, every other mod project.
Also read-only: upstream sources, SDK caches and user game profiles (Prism instances other than `GUI-Tween-Reference`). Build and test only with the project-local launcher home (`target/launcher-home`) and temporary worlds.
Copy small needed scripts into this project; reference big files in place (`docs/PORTING_PLAN.md` lists paths). Never re-download cached SDKs/toolchains.

## Toolchain
- Rust `1.99.1-x86_64-pc-windows-gnu` (SDK-pinned via `rust-toolchain.toml`; rustfmt, clippy, rust-analyzer installed). Git 2.56. JDK 25 from Prism Launcher; JDTLS in `tools/`.
- `scripts/cargo.ps1 <args>`: offline cargo with the cached SDK toolchain/linker. Upstream Java source: `upstream/GUI-Tween/` (pinned, read-only).

## Workflow
- On resume read `docs/PROGRESS.md` first; update it after each meaningful task (date, state, next command).
- Search with Grep/Glob/LSP first; read only the needed line ranges. No whole-repo dumps.
- Filter build output to diagnostics (`scripts/cargo.ps1` limits output). Do not re-analyse verified code.
- Fast check after edits; full build/Clippy/tests only at milestones (feature done, before checkpoint/release).
- Verification states: implemented / functionally verified / visually compared / parity verified. Never claim more than was measured; never invent token or speed numbers.
- Compact context at task boundaries; keep findings in `docs/` files, not in chat.
- Use skills only when relevant (TDD for logic, systematic-debugging for bugs, verification-before-completion before claiming done).

## Models (subagents in `.claude/agents/`)
- `rust-dev` (Sonnet): default for implementation, Java->Rust porting, tests, optimisation.
- `architect` (Opus): architecture, complex rendering, hard debugging, final review. Only when justified.
- `scout` (Haiku): file navigation, routine research, docs, simple checks.
No subagents without a concrete need. One agent at a time by default; no recursive delegation; no duplicated research. Codex- and Gemini-side rules are in `AGENTS.md`.

## Safety
Keep permission prompts on. No credentials in files. Hooks block writes outside this folder. Leave `.claude/` intact for handoffs; the post-edit hook only runs rustfmt (no automatic cargo check). Do not publish, push or release without explicit approval.

## Licensing
Upstream is MIT (c) GUITween: keep the copyright notice and licence text in the port (`NOTICE.md`/`LICENSE`).
## Efficiency rules (mandatory, permanent)
- Exclude `target/`, `launcher-home`, caches and binary files from recursive search (Grep/Glob/grep/find); never scan them.
- Reuse build results: do not rebuild Horizon or re-fetch SDKs/toolchains without a reason.
- Terminate every test process you started (clients, launchers) once the check is done.
- Bound diagnostic commands with timeouts; run long ones in the background.
- Do not repeat passing tests unless the related code changed.
- Use incremental compilation where it is safe (cargo check/test; full native build only at milestones).

## Task list rule (mandatory, permanent)
- Mark every finished task-list item as completed immediately after finishing it (not in batches), and keep the list matching real progress. Never redo finished work just to update statuses.
