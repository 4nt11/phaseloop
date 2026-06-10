---
name: phaseloop-web
description: >-
  Autonomously develop a PLAN.md / TODO-style roadmap to completion across
  context-window resets, for JavaScript / TypeScript / React projects. Each
  phase runs in fresh subagent contexts and hands off via a durable PHASE-N.md
  continuation file, so the next agent starts clean. Toolchain-aware:
  tsc / eslint / vitest|jest / build. Gated mode (default): human approves
  scope. Autonomous mode (user says "autonomous", "unattended", "full auto"):
  an adversarial scope panel — architect / pentester / systems engineer, each
  with a distinct lens and distinct evidence — replaces the human gate; the
  human becomes an escalation handler. Recursive autonomy (user says
  "recursive autonomy", "fleet", "parallel tracks"): partitions the PLAN into
  disjoint-footprint tracks and runs the autonomous loop across all of them
  in parallel git worktrees, with an integration gate. Trigger when the user
  points at a PLAN/roadmap/ROADMAP.md/TODO for a JS/TS/React/Node/Next
  project and asks to "develop it", "work the plan", "continue the build",
  or "run the loop".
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

## Modes — who holds the scope gate
- **Gated (default).** Step 3 stops for human approval. Use when the user
  didn't ask for autonomy, or the PLAN is loose.
- **Autonomous.** The user said "autonomous" / "unattended" / "full auto" /
  "no gate". Step 3 routes to the adversarial SCOPE PANEL instead of a human.
  The human becomes an exception handler, reachable two ways: interrupt
  anytime (Esc Esc) while watching, or trailing audit while away — every
  scope decision is on disk in `SCOPE-N.md` and every phase is its own git
  commit, so the override is `git revert`, not a meeting.
- **Recursive autonomy (v3).** The user said "recursive autonomy" / "fleet" /
  "parallel tracks". It IS autonomous mode — scope panels, guardrails,
  one-phase-one-commit, all of it — multiplexed across independent TRACKS of
  the PLAN, each in its own git worktree, joined by an integration gate. See
  the "Recursive autonomy" section. Requires autonomous mode's precondition
  plus one more: the PLAN must have genuine width (see Partition).
- **Autonomy precondition: the PLAN item must be adjudicable** — acceptance
  criteria or an unambiguous deliverable. If Explore returns material
  `open_questions`, ESCALATE before paneling. Never pay Opus reviewers to
  argue about a vague sentence; the plan is the only oracle scope review has.

## Model assignment (dynamic, per subagent)
Pass `model:` on every `Agent` call. Cheap models for mechanical work, the
strong model for judgment. **Default split:**

| Subagent | Model | Why |
|---|---|---|
| Explore (step 1+2) | `sonnet` | Surveying + summarizing, not deciding. |
| Implementer (step 4) | `sonnet` | Executes an ALREADY-APPROVED, tightly-scoped plan. Cheap workhorse. |
| Validator (step 5) | **NO agent** | Deterministic command chain, output filtered to a tiny result. Exit codes are the gate — don't pay a model to read them. |
| Adversarial reviewers (step 6) | `opus` | Refuting stale closures, missing effect deps, type-`any` escape hatches needs the strongest reasoning. A cheap refuter rubber-stamps garbage → the gate becomes theater. NEVER downgrade these. |
| Scope panel (step 3, autonomous) | `opus` | It REPLACES the human gate. Downgrading it is downgrading the human. |
| Partitioner (step -1, recursive autonomy) | `opus` | One wrong dependency edge poisons every track downstream. |
| Integration reviewers (recursive autonomy) | `opus` | Cross-track seams are exactly where plausible-but-divergent decisions hide. |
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

### 3. Plan + scope the phase — THE GATE (mode decides who holds it)
Write a tight phase plan from the Explore summary: goal, scope boundary
(what's IN, what's explicitly OUT), **files/components to touch — this becomes
the ALLOWLIST**, the acceptance test, new dependencies (or "none"), and the
adversarial-review angle. Decisions are cheapest to correct here.

**Gated mode:** 🔴 STOP and present it to the user. Do not execute until they
approve. If the user revises scope, fold it in and re-present.

**Autonomous mode — adversarial SCOPE PANEL.** Spawn the panel in parallel
(single message, multiple Agent calls), all `opus`. Composition is **routed by
what the scope touches** — a pentester reviewing a CSS phase is wasted money:

| Role | Sits when scope touches | Lens (its ONLY question) | Evidence it inspects |
|---|---|---|---|
| Architect | ALWAYS | Is this exactly the PLAN item — nothing more, nothing less? What coupling will phase N+k regret? | PLAN item + acceptance criteria; proposed file list vs component/module layout; the last 2 `PHASE-N.md` (compounding-drift check) |
| Pentester | auth/session, API routes/middleware, cookies/CORS/headers, input parsing, secrets/env exposed to client bundle, file upload, **new deps** | What attack surface does this scope CHANGE? What leaks to the client, what fails open? | dependency delta; allowlist vs server/client boundary; routes/middleware the scope adds or widens |
| Systems engineer | config (`next.config`/`vite.config`), env handling, data fetching/caching/ISR, edge vs node runtime, build/deploy, DB/migrations | Failure modes: half-deployed, hydration-mismatched, raced, cache-stale? | config/env files in scope; SSR/CSR boundaries; the validation toolchain itself |

**A persona is NOT a lens.** The distinct question + distinct evidence is what
de-correlates the verdicts — three identical refuters in costumes share one
blind spot. Each reviewer returns STRICT JSON:
`{ verdict: "APPROVE"|"REVISE"|"ESCALATE", reasons[], required_changes[] }`.

**Routing is deterministic — never merge verdicts by vibes:**
- **All APPROVE** → write `SCOPE-N.md` from `SCOPE_TEMPLATE.md`, proceed to 4.
- **Any REVISE** → fold `required_changes` into the scope ONCE, re-run the
  panel. A second REVISE round on the same phase = ESCALATE.
- **Any ESCALATE, or a split vote** → write `SCOPE-N.md` with status
  ESCALATED stating exactly what the human must decide, notify
  (`PushNotification` if available, else stop and report), and HALT the loop.
  A split vote IS the signal "a human is needed" — it's the routing function,
  not noise to average away.
- **Auth / payments / security-sensitive phase:** pentester is MANDATORY and
  the panel must be unanimous APPROVE.

`SCOPE-N.md` is always written BEFORE execution — it is the audit trail the
trailing human reviews over coffee.

### 4. Execute — DELEGATE (fresh context)
Spawn an implementation subagent with the approved plan. It writes
components/hooks/modules + tests, runs the toolchain locally, and returns:
`{ files_changed[], summary, tests_added[], self_reported_status }`. Tests are
NOT optional — every behavioral change ships with a vitest/jest (+ React
Testing Library) test, or a documented reason it can't.

**Deterministic guardrails (autonomous mode — free, no agent):** when the
implementer returns, check `files_changed[]` against the `SCOPE-N.md`
allowlist (+ new test files), and `package.json` against declared deps.
Any file outside the allowlist, any undeclared dependency, or a diff beyond
~600 changed lines → automatic red: back to step 4 with the violation named,
or ESCALATE if the implementer insists it's necessary. An agent debating
another agent is theater; a cap is free.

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

**Autonomous mode:** also commit the phase —
`git add -A && git commit -m "phaseloop: phase N — <title>"` (NEVER push).
One phase = one commit is what makes `git revert` the human override.

### 8. Loop
Return to step 1 for the next PLAN item. Stop when the PLAN is exhausted, at
the next planification checkpoint, or (autonomous mode) on any ESCALATE.
Report progress to the user between phases.

## Recursive autonomy (v3) — several loops, one plan

### -1. Partition — DELEGATE (opus, once, before Bootstrap)
Spawn a **Partitioner**. It reads the WHOLE plan and returns the dependency
DAG: `{ tracks: [{id, plan_items[], file_footprint[], depends_on[]}], width,
conventions }`. Hard rules:
- **Two items that touch the same files = SAME track.** Footprints are
  disjoint or it is not a track — no exceptions, no "mostly disjoint". Watch
  the web-specific shared hot spots: routing tables, global stores/providers,
  `package.json`, design-system components, shared types — items touching
  those almost always belong together.
- **`width == 1` → degrade to plain autonomous mode and SAY SO.** A serial
  plan parallelized is N orchestrators building on assumptions that don't
  exist yet. Most plans are width 1–2; that's not failure, it's physics.
- **Cap at 3 tracks** unless the user overrides. Token burn multiplies by
  width; merge pain multiplies faster.

Write `TRACKS.md` from `TRACKS_TEMPLATE.md`, including the **CONVENTIONS
CONTRACT** (error/loading-state handling, naming, component/module layout,
test layout, the exact prop/API shapes at track seams). The killer failure of
a fleet is not merge conflicts — it is two tracks making
divergent-but-individually-plausible architectural decisions. **Every track
subagent prompt embeds the contract verbatim.**

### Fleet topology — flat, NOT nested
"Recursive" names the loop structure, not the process tree. YOU remain the
single meta-orchestrator, multiplexing the SAME 8-step loop across tracks;
every subagent is spawned flat from you, in parallel across tracks (single
message, multiple Agent calls). Orchestrators do not spawn orchestrators —
nesting breaks the thin-context discipline and the harness.

- Per track: a git worktree + branch (`phaseloop/track-A`), created at
  partition time. Track A's explorers/implementers run inside track A's
  worktree (`isolation` / explicit cwd). `node_modules` is per-worktree —
  install once per track at creation, not per phase.
- Per-track continuation chains: `TRACK-A/PHASE-N.md`. `PHASELOOP.md` lines
  carry a track prefix. Validation logs: `.phaseloop/track-A/validate-N.log`,
  run agentless per worktree exactly as step 5 (full chain: types → lint →
  tests → build).
- **Each round:** for every track with a pending item and satisfied
  `depends_on`, run steps 1→7 — explores in parallel, scope panels in
  parallel, implementers in parallel (worktrees keep them off each other's
  files). Tracks never wait for each other except at declared `depends_on`
  edges and the integration gate. You hold only thin JSON per track.

### Integration — the NEW serial gate
Green-in-isolation ≠ green-together. When tracks complete (or at a
`depends_on` edge):
1. **Merge** track branches into `phaseloop/integration`. A conflict the
   merge can't resolve mechanically → ESCALATE — never let an agent
   improvise a resolution on auth/payment/security-relevant files, lockfiles
   included.
2. **Re-run the FULL validation suite** on the merged tree (agentless, full
   log to `.phaseloop/integration/validate-K.log`) — types, lint, tests, AND
   the framework build; hydration and bundle errors only show up here.
3. **Spawn 2–3 adversarial INTEGRATION reviewers** (opus, parallel) hunting
   specifically: divergence from the conventions contract, duplicated
   components/hooks, prop/API mismatches at track seams, conflicting global
   state or route registrations, tests that pass in isolation but encode
   contradictory assumptions.
4. Green + sign-off → one integration commit to the working branch, log the
   round in `TRACKS.md`. Red → the fix is a NORMAL phase assigned to the
   track that owns the broken seam — back through its own scope panel.

Amdahl applies: speedup is bounded by DAG width and integration cost, not by
enthusiasm. Report per-track progress between rounds.

## Rules
- **Fail closed on ambiguity** — if validation or adversarial review is
  inconclusive, the phase is NOT done. Loop, don't ship.
- **One PLAN item per phase.** Resist scope creep — that's what the gate guards.
- **A green build + green tsc are non-negotiable gates** — not warnings to defer.
- **PHASE-N.md is small** — a continuation token, not a transcript. Decisions,
  status, what's next. No code dumps.
- **Destructive ops** (DB migrations/drops, `git push`, deleting routes, secret
  rotation) require explicit user OK even inside an approved phase — IN BOTH
  MODES. The panel may approve scope; it may never approve destruction.
- **Escalation is success, not failure.** A halted loop with a precise
  `SCOPE-N.md` beats a confidently wrong phase that three more phases build on.
- Don't let a subagent flood your context — heavy reads/greps stay in subagents.
