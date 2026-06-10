# TRACKS — {plan name}

**Date:** {YYYY-MM-DD}
**Mode:** recursive autonomy
**Width:** {N tracks} {(if 1: degraded to plain autonomous mode — note why)}

## Dependency DAG

| Track | PLAN items | File footprint (disjoint!) | Depends on | Worktree branch |
|---|---|---|---|---|
| A | {items} | {paths/globs} | — | phaseloop/track-A |
| B | {items} | {paths/globs} | {A?} | phaseloop/track-B |

## Conventions contract
*(Embedded VERBATIM in every track subagent prompt. Divergent-but-plausible
decisions across tracks are the fleet's killer failure — this is the antidote.)*

- **Error / loading / empty states:** {how async states are handled, error
  boundary idiom}
- **Naming / component & module layout:** {conventions in force}
- **State management:** {which store/context owns what — two tracks must
  never both claim a global concern}
- **Test layout:** {where tests live, RTL idioms}
- **Track seams (exact interfaces):** {prop contracts, API shapes, shared
  types BOTH sides must honor}

## Integration log

| K | Tracks merged | Validation | Reviewers | Commit |
|---|---|---|---|---|
| 1 | {A+B} | {green/red → fix phase} | {N, verdict} | {hash} |

## Escalations
- {date} — {trigger: merge conflict | seam mismatch | split panel} — {what the
  human must decide}
