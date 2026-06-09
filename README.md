# phaseloop

Develop a `PLAN.md` / roadmap / TODO file to completion with Claude Code —
**across context-window resets**. Each phase runs in fresh subagent contexts and
hands off to the next via a durable `PHASE-N.md` continuation file, so no single
agent ever has to hold the whole project in its head.

Two variants, one engine:

| Skill | For | Validation gate |
|---|---|---|
| `phaseloop-py` | Python projects | `pytest` + `ruff` + `mypy` |
| `phaseloop-web` | JavaScript / TypeScript / React / Node / Next | `tsc --noEmit` + `eslint` + `vitest`/`jest` + framework build |

## Why it exists

A long build (a multi-slice feature, a roadmap with 9 milestones) doesn't fit in
one context window. The usual failure mode: the agent's context fills with diffs
and test logs, reasoning degrades, and quality falls off a cliff around the
halfway mark.

`phaseloop` fixes that by treating **`PHASE-N.md` as a continuation token, not
documentation**. The orchestrator stays deliberately thin — it only ever reads
the PLAN, the latest `PHASE-N.md`, and short JSON summaries. All the heavy work
(reading code, running tests, diffing) happens in **subagents** whose context is
disposable.

## The loop

```
0. Bootstrap        read PLAN + latest PHASE-N.md (where did we stop?)
1+2. Explore        [subagent] find next PLAN item + survey the code
3. Plan & scope     🔴 HUMAN CHECKPOINT — approve scope before any code
4. Execute          [subagent] implement the approved plan + tests
5. Validate         [NO agent] full log → .phaseloop/validate-N.log, exit code = gate — hard stop on red
6. Adversarial      [2-3 subagents, parallel] told to REFUTE the work
7. Write PHASE-N.md  commit point — only on green + sign-off
8. Loop             next PLAN item
```

### Two design rules that make it work

1. **Cheap-build / expensive-verify.** The implementer runs on a cheaper model
   (Sonnet) because its scope is locked by the human gate (step 3) and its output
   is adversarially checked by a stronger model (step 6). Reviewers run on Opus —
   **never downgrade them**, or the gate becomes theater. Models are assigned
   per-subagent and can be overridden per run.

2. **One human gate, at scoping.** You approve *what* gets built and *where the
   boundary is* — the cheapest place to catch drift. Execution, validation, and
   review then run unattended. Security-sensitive phases (auth, payments,
   fail-closed logic) bump the implementer back to Opus and require unanimous
   reviewer sign-off.

3. **Validation is agentless, with full logs on disk.** Running the test/build
   toolchain is reading an exit code, not judgment — so it runs as a
   deterministic command, not a paid subagent. The **complete** output is teed
   to a per-phase log file (`.phaseloop/validate-N.log`); only the exit code +
   summary tail reach the orchestrator's context. On red, the retry agent reads
   the log file — full tracebacks, nothing lost — in its own disposable context.
   Validation runs *before* the Opus reviewers, so a red suite costs $0 in
   review tokens.

## Install

```bash
./install.sh            # copies both skills into ~/.claude/skills/
./install.sh --web      # web variant only
./install.sh --python   # python variant only
```

Or manually — copy the skill folder(s) into `~/.claude/skills/`:

```bash
cp -r skills/phaseloop-py   ~/.claude/skills/
cp -r skills/phaseloop-web  ~/.claude/skills/
```

Skills are picked up on the next Claude Code session (no restart of an existing
session needed beyond a new turn).

## Usage

Point it at a plan and ask it to work:

```
/phaseloop-py   work ./ROADMAP.md
/phaseloop-web  continue the build in docs/PLAN.md
```

It explores, then **stops at the scope checkpoint** for your approval before
touching code. Approve, and it executes → validates → adversarially reviews →
writes `PHASE-N.md`, then loops to the next item.

Per-run overrides are just plain English: *"implementer on opus this phase"*,
*"skip the build step, it's a library"*, *"three reviewers, unanimous"*.

## Layout

```
skills/
  phaseloop-py/    SKILL.md + PHASE_TEMPLATE.md   (Python)
  phaseloop-web/   SKILL.md + PHASE_TEMPLATE.md   (JS/TS/React)
install.sh
README.md
```

## Requirements

- [Claude Code](https://claude.com/claude-code)
- A project with a runnable test/validation toolchain (the gate is only as good
  as the tests behind it).
