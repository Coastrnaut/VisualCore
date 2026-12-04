# Pushes held: two unpushed commits carry an absolute home path (2026-12-03)

**Status: resolved 2026-12-04.** The owner chose option 2 and pushed the commits as they are. Pushes by the agent
resume, each behind a passing scan of its own outgoing commits. Recorded originally as `BLOCKED_OWNER_ACTION` on
2026-12-03 during R03-G02-10. Work continues on `main` locally; nothing
is pushed until the owner decides how the two commits are handled (CLAUDE.md rules 6 and 11: history is never
rewritten without an explicit owner instruction).

## What the pre-push scan found

`python3 scripts/prepush_scan.py` scans every outgoing commit on its own. Five findings, all of the kind "absolute
home path", in files recorded at R03-G02-09:

| Commit | Files |
|---|---|
| `24783f97d` (Ripple goldens on iOS 27.2 and 26.5) | `.autonomy/migration/checks/R03-G02-09.sim27-golden.json`, `.autonomy/migration/checks/R03-G02-09.sim26-golden.json` |
| `079c8bf81` (R03-G02-09 record) | `.autonomy/migration/evidence/R03-G02-09.json` (the sealed copy of the same commands) |

Cause: the golden-still runs were recorded with the environment assignment `TEST_RUNNER_VC_WRITE_STILLS=` followed by
the repository's absolute path, so the recorded command names the local home folder. No secret, device identifier or
e-mail address is involved. Later evidence commands use the regression script, whose recorded argument list has no
absolute path.

## Owner decision (BLOCKED_OWNER_ACTION)

Choose one and tell the agent:

1. **Rewrite the two unpushed commits, then push** (the 2026-11-30 precedent). The agent replaces the absolute prefix
   with the repository-relative path in the three files, folds the change into `24783f97d` and `079c8bf81` with a
   non-interactive rebase, keeps the old history as a local-only backup branch that is never pushed, reruns the
   scan and pushes. The sealed R03-G02-09 evidence then records pre-rewrite revisions, resolvable through the backup
   branch only.
2. **Push as they are**: the owner pushes them personally (the agent's push always runs the scan).

Until then every gate is recorded and committed locally; CI runs on the next push.
