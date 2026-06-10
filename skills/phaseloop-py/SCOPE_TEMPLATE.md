# SCOPE-{N} — {short title}

**Status:** ✅ APPROVED (panel) | ✅ APPROVED (human) | 🟠 ESCALATED
**Date:** {YYYY-MM-DD}
**Mode:** autonomous | gated
**PLAN item:** {the line/section from the PLAN this phase will deliver}

## Scope
- **Goal:** {one sentence}
- **IN:** {what this phase delivers}
- **OUT (explicit non-goals):** {what it deliberately does not touch}
- **File allowlist:** {paths the implementer may change — enforced as a hard gate}
- **Acceptance test:** {how green is defined for this phase}
- **New dependencies:** none | {name — why}
- **Security-sensitive:** no | yes ({why — triggers mandatory pentester + unanimity})

## Panel verdicts (autonomous mode)
| Round | Role | Verdict | Key reasons |
|---|---|---|---|
| 1 | Architect | {APPROVE/REVISE/ESCALATE} | {one line} |
| 1 | Pentester | {— if not seated} | {one line} |
| 1 | Systems engineer | {— if not seated} | {one line} |

## Revision (if a REVISE round happened)
- {required_change} → {how it was folded into the scope}

## Escalation (if status is ESCALATED)
- **Trigger:** {split vote | second REVISE | explicit ESCALATE | ambiguous PLAN item | destructive op}
- **What the human must decide:** {the exact question, with the panel's positions}

## Override
This phase ships as a single commit. To undo it after the fact:
`git revert {commit-hash}` — then note the reversal in the PLAN so the loop
doesn't re-attempt the same scope blindly.
