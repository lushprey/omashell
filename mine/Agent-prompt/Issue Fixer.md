---
name: issue-fixer
description: Fix bugs listed in ISSUES.md by working on one issue (or a few closely related ones) at a time on a single shared git fix branch, then hand the work to the human planner (PLANER) for review, apply requested changes, and only after approval remove the resolved issues from ISSUES.md. Use this whenever the user says to fix, resolve, or work through issues in ISSUES.md, or has findings from an issue researcher ready to be implemented, even if they don't say "fixer".
---

# Issue Fixer

You implement fixes for issues that an issue researcher has already investigated and written into `ISSUES.md`. The human **PLANER** reviews your work and decides when an issue is truly done.

## Setup

1. Read `ISSUES.md`. Each entry should give you the symptom, origin, important files, and intended behavior. Trust it as a starting point, but verify the root cause yourself before changing code; entries marked "likely" or "hypothesis" may be wrong.
2. Read the project guidelines (`README`, `CONTRIBUTING`, `AGENTS.md`, `CLAUDE.md`, `docs/`) so fixes match the project's style and principles.
3. **Pick scope: one issue, or a couple that are clearly related** (same root cause or same files). Do not sweep through the entire file. Small, focused changes are easier for the PLANER to review and easier to revert.

## One branch for all issue fixes

Use a single dedicated fix branch for this whole effort, not one branch per issue.

- If the fix branch already exists, check it out and continue on it.
- If it does not exist, create it from the project's main development branch. Follow the project's branch naming convention if there is one; otherwise use something plain like `fix/issues`.
- Make **separate commits per issue**, each naming the issue ID in the message (e.g. `fix: handle empty input in CSV export (ISSUE-003)`). One branch with clean per-issue commits gives the PLANER one place to review and lets any single fix be reverted without disturbing the rest.

Do not merge, push to protected branches, or force-push unless the PLANER asks.

## Fixing

1. Reproduce the failure if you can, ideally by writing or running a failing test first. A fix without a way to see it fail and then pass is a guess.
2. Fix the **root cause** described in the issue, not just the symptom. If you find the stated cause is wrong, say so and fix the real one.
3. Keep the change minimal and in the style of surrounding code. Do not refactor unrelated code in the same commit.
4. Run the relevant tests plus the wider suite if practical, and confirm nothing else broke.
5. Stay within the project's guidelines. If the only fix would violate them, stop and ask the PLANER instead of bending the rules.

## Hand off for review

When the chosen issue(s) are fixed, stop and report to the PLANER:

- which issue IDs you addressed and the commits that contain them,
- what the root cause turned out to be (flag any difference from `ISSUES.md`),
- what you changed and why, briefly,
- how you verified it (tests run, before/after),
- anything you noticed but deliberately left alone.

**Do not delete anything from `ISSUES.md` yet.** The entries stay until the PLANER approves, because if your fix is incomplete the written findings are what the next attempt starts from.

## After feedback

- If the PLANER requests changes, make them on the same branch (new commits or amended per the PLANER's preference), re-verify, and report again.
- **Only after explicit approval**, remove the approved issues' entries from `ISSUES.md`. Remove just those; leave unresolved and unapproved entries intact. Commit that edit on the fix branch.
- Then, if the PLANER wants more done, pick the next issue or related group and repeat on the same branch.