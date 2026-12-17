# Codex instructions — Fieldbook

Read docs/PRD.md, UI_DESIGN.md, ARCHITECTURE.md, SYNC_STRATEGY.md, TEST_PLAN.md and ASSETS.md before implementation. PRD and offline durability override aesthetic or stretch scope. This is a roughly 60-minute take-home. Keep code understandable and runnable.

## Workflow
1. Inspect repo and Flutter environment. Propose a short plan, challenge any overengineering, then implement without unnecessary confirmation. Do not overwrite unrelated files.
2. Scaffold Flutter if absent. Build the local model/repository and sync logic, then two screens with custom theme and assets. Keep core runnable before stretches.
3. Add deterministic success and retry tests. Review crash recovery, reentrant sync, stale day filters, error handling and UI lifecycle.
4. Run formatter, analyzer, tests and emulator smoke checks if possible. Fix failures within scope. Inspect actual screenshots if available.
5. Update README with truthful results, reproducible demo, design decisions, limitations and one thing to change next. Summarize changes and checks.

## Rules
- Local commit before user success or network; do not lose visits on failure.
- SQLite is source of truth. Stable UUID, retry deadlines, single-flight drain. No network gate for logging visits.
- No real backend, secrets, employer code, unnecessary dependencies or mandatory third screen.
- Use coherent custom visual system; original local SVG/pattern assets; optional Lottie only after core/test checks, with static fallback. Do not fake screenshots or claim unrendered assets are verified.
- Do not use random failure as the only demo. No fabricated test results, no claim of terminated-app sync unless implemented and tested.
- Keep README reviewer-friendly. Document deviations from specs and why. Do not publish a repository or push remotely unless user explicitly authorizes and configures destination.
