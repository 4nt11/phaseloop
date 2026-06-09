---
name: phaseloop-web
description: >-
  Autonomously develop a PLAN.md / TODO-style roadmap to completion across
  context-window resets, for JavaScript / TypeScript / React projects. Each
  phase runs in fresh subagent contexts and hands off via a durable PHASE-N.md
  continuation file, so the next agent starts clean. Toolchain-aware:
  tsc / eslint / vitest|jest / build. Human gate at planification + scoping
  only. Trigger when the user points at a PLAN/roadmap/ROADMAP.md/TODO for a
  JS/TS/React/Node/Next project and asks to "develop it", "work the plan",
  "continue the build", or "run the loop".
---

# phaseloop-web — develop a plan to completion, one clean-context phase at a time (JS/TS/React)

## The core idea (read this first)
`PHASE-N.md` is **not documentation** — it is a *continuation token*. It is the
ONLY thing (besides the PLAN) the next agent reads from prior work. The whole
skill exists to keep the orchestrator's context tiny by pushing all heavy work
(reading code, running tests/build, diffs) into **subagents** that return short
structured summaries. If the orchestrator ever reads a full diff or a build log
into its own context, the design has failed — delegate it.

State lives next to the PLAN, in the same dir:
`PHASE-1.md`, `PHASE-2.md`, … plus a `PHASELOOP.md` index (one line per phase).

## You are the ORCHESTRATOR. You stay thin.
Per loop iteration you touch ONLY: the PLAN, the latest `PHASE-N.md`, the
`PHASELOOP.md` index, and the short JSON summaries subagents hand back. Never
read source files, diffs, or build/test output directly — that is subagent work.

## Model assignment (dynamic, per subagent)
Pass `model:` on every `Agent` call. Cheap models for mechanical work, the
strong model for judgment. **Default split:**

| Subagent | Model | Why |
|---|---|---|
| Explore (step 1+2) | `sonnet` | Surveying + summarizing, not deciding. |
| Implementer (step 4) | `sonnet` | Executes an ALREADY-APPROVED, tightly-scoped plan. Cheap workhorse. |
| Validator (step 5) | **NO agent** | Deterministic command chain, output filtered to a tiny result. Exit codes are the gate — don't pay a model to read them. |
| Adversarial reviewers (step 6) | `opus` | Refuting stale closures, missing effect deps, type-`any` escape hatches needs the strongest reasoning. A cheap refuter rubber-stamps garbage → the gate becomes theater. NEVER downgrade these. |
| Orchestrator + planning (step 3) | strongest available | The gate decisions + scope live here. |

Cheap-build / expensive-verify is the whole point — the implementer is cheap
ONLY because the scope is locked (step 3 gate) and a stronger model
adversarially checks it (step 6). For an **auth / payments / security-sensitive**
phase, bump the implementer to `opus` and keep reviewers unanimous. The user may
override any assignment per run ("implementer on opus this phase").

## The loop

### 0. Bootstrap (once)
- Read the PLAN file the user named. Read `PHASELOOP.md` if it exists, then the
  highest-numbered `PHASE-N.md`. That tells you where the last agent stopped.
- Detect the toolchain from `package.json` (scripts + deps): package manager
  (`pnpm`/`npm`/`yarn`/`bun`), test runner (`vitest`/`jest`), `tsc`, linter,
  framework (`next`/`vite`/`remix`/`cra`). Record it; it defines step 5's gate.
- If no PHASE files exist, this is phase 1.

### 1 + 2. Explore — DELEGATE (fresh context, returns summary only)
Spawn an **Explore** subagent. Prompt it to: parse the PLAN for the next
unstarted/incomplete item; survey the relevant code (components, hooks, stores,
API routes, types, test colocation, conventions); and report ONLY:
`{ next_item, relevant_files[], conventions, scripts:{test,typecheck,lint,build},
open_questions[] }`. You keep the summary, not the file dumps.

### 3. Plan + scope the phase  — 🔴 HUMAN CHECKPOINT 🔴
Write a tight phase plan from the Explore summary: goal, scope boundary
(what's IN, what's explicitly OUT), files/components to touch, the acceptance
test, and the adversarial-review angle. **STOP and present it to the user. Do
not execute until they approve.** This is the only gate — decisions are cheapest
to correct here. If the user revises scope, fold it in and re-present.

### 4. Execute — DELEGATE (fresh context)
Spawn an implementation subagent with the approved plan. It writes
components/hooks/modules + tests, runs the toolchain locally, and returns:
`{ files_changed[], summary, tests_added[], self_reported_status }`. Tests are
NOT optional — every behavioral change ships with a vitest/jest (+ React
Testing Library) test, or a documented reason it can't.

### 5. Validate — NO AGENT, FULL log to disk + thin summary to context (hard gate)
Running `tsc`/`eslint`/`vitest`/`build` is not judgment — it is reading exit
codes. Do NOT spend a subagent on it. BUT a bare `tail` throws away the failing
test names and the tsc errors: on red you'd know *that* it broke, not *where*.
So keep BOTH — the complete output goes to a per-phase log FILE on disk (full
fidelity, for the retry agent), and only the exit code + summary tail reach your
context. The chain short-circuits on first failure (`&&`).

```
ctx_execute(shell, "mkdir -p .phaseloop && { tsc --noEmit && eslint . && vitest run && (next build || vite build); } >.phaseloop/validate-<N>.log 2>&1; echo EXIT=$?; tail -n 30 .phaseloop/validate-<N>.log")
```

Gate order matters — types → lint → tests → build, cheapest-and-most-likely-to-fail
first. `$?` is the exit of the whole `&&` group — THAT is the gate (`EXIT=0` →
green), `$?` of a brace group **not** `${PIPESTATUS[0]}` of a pipe, so a green
`tail` can never mask a red `tsc`. A type error is a BROKEN phase, no exceptions;
a `// @ts-ignore` / `any` / `as` added to dodge the checker counts as red — flag
it in step 6, not here. Full output lives in `.phaseloop/validate-<N>.log`; your
context grows by ~30 lines.

- **Run this FIRST, before the step-6 reviewers.** Validation is now nearly
  free; reviewers are Opus and expensive. Red → loop straight back to step 4
  having spent $0 on reviewers. Never parallelize cheap-gate with
  expensive-review — you'd burn Opus on already-broken code.
- **On red, do NOT read the log yourself — pass its PATH.** Hand
  `.phaseloop/validate-<N>.log` to the step-4 retry subagent; IT reads the full
  errors in its disposable context and fixes them. You hold only
  `{pass:false, stage_failed, summary_tail}` + the path. THIS is how the retry
  agent learns WHERE it failed without flooding you.
- The log is the phase's validation evidence — keep it. Ensure `.phaseloop/` is
  gitignored in the target project (add it if missing).
- Never write PHASE-N.md on red.

### 6. Adversarial validation — DELEGATE, INDEPENDENT, PROVE-IT-WRONG
Spawn **2–3 independent reviewers in parallel** (single message, multiple Agent
calls), each given the diff + the phase's claims and told to **REFUTE**. React/TS
angles to hunt:
- stale closures / missing or wrong `useEffect` deps; effects that should be events
- unkeyed or index-keyed lists; unnecessary re-renders; unstable callback/object props
- unhandled async states (loading/error/empty); race conditions on rapid updates
- `any` / `as` / non-null `!` that defeat the type system; untyped API boundaries
- accessibility regressions (roles, labels, focus, keyboard)
- SSR/hydration mismatches (Next), client/server boundary leaks, secrets in client bundles
- scope the plan CLAIMED but didn't deliver; broken conventions
Each returns `{ verdict: solid|broken, findings[] }`. **Majority `broken` →
loop back to step 4** with findings. For auth/payments/security: require
UNANIMOUS solid.

### 7. Write PHASE-N.md — the commit point
ONLY after green validation + adversarial sign-off. Write the next
`PHASE-N.md` from `PHASE_TEMPLATE.md`. Append one line to `PHASELOOP.md`. This
is the durable handoff: the next agent (or a post-compaction you) reads this and
continues clean.

### 8. Loop
Return to step 1 for the next PLAN item. Stop when the PLAN is exhausted, or at
the next planification checkpoint. Report progress to the user between phases.

## Rules
- **Fail closed on ambiguity** — if validation or adversarial review is
  inconclusive, the phase is NOT done. Loop, don't ship.
- **One PLAN item per phase.** Resist scope creep — that's what the gate guards.
- **A green build + green tsc are non-negotiable gates** — not warnings to defer.
- **PHASE-N.md is small** — a continuation token, not a transcript. Decisions,
  status, what's next. No code dumps.
- **Destructive ops** (DB migrations/drops, `git push`, deleting routes, secret
  rotation) require explicit user OK even inside an approved phase.
- Don't let a subagent flood your context — heavy reads/greps stay in subagents.
