# PHASE-{N} — {short title}

**Status:** ✅ SHIPPED | 🔴 BLOCKED
**Date:** {YYYY-MM-DD}
**Track:** {— (single-track) | A/B/C (recursive autonomy — worktree branch)}
**PLAN item:** {the line/section from the PLAN this phase delivered}

## What shipped
{2–4 sentences. What now exists that did not before. Component/module paths.}

## Decisions made (and why)
- ✅ {decision} — {one-line rationale}. {Note rejected alternatives if load-bearing.}

## Validation
- Types: `tsc --noEmit` → clean. Lint: {eslint/prettier status}.
- Tests: {vitest/jest command} → {N passed}. New tests: {paths}.
- Build: {next/vite build} → ok.
- Adversarial review: {N reviewers, verdict, any findings that were fixed}.
- Scope record: SCOPE-{N}.md ({gated | autonomous — panel verdicts inside}). Commit: {hash | n/a}.

## State for the NEXT agent (continuation token)
- **Where we are:** {what's done, what's the current edge}
- **Next PLAN item:** {the very next thing to pick up}
- **Gotchas / landmines:** {non-obvious things — prop contracts, context
  providers required, env vars, feature flags, SSR boundaries, codegen}
- **Files to start from:** {paths the next phase will build on}

## Open questions for the human (if any)
- {question} — surfaces at the next planification checkpoint.
