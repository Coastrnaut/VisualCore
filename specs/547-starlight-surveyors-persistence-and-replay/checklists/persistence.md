# Requirements Quality Checklist: R02-G25-07 persistence and replay

**Purpose**: Unit tests for the requirements of feature 547 (player impact, saves, traces, reconciliation, migration,
replay, settings, determinism, empty and error states, source licence and code-only feasibility, iPad and iPhone
layout, simulator proof, future D1/D2/D3 evidence)
**Created**: 2026-11-30
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-30, following feature 537's checklist, after the
items were generated in this skill invocation; every item but CHK011 and CHK013 passed at first reading; they were fixed
in the spec and research the same day. Facts were read against the installed code (`StarlightSurveyorsPresenter`
`crystalAtOnce`, `StarlightSurveyorsControls.readableWidth`, `StarlightSurveyorsMode.budget(base:)`, the witness files'
action form).

## Player impact

- [x] CHK001 Is it stated what survives a save (level, pose, locked checkpoints, actions left, mode, stars, open levels,
  tutorial step, sound choice; the crystal fraction, preview, grabbed ring, inspected target, orbit, hint level, eased
  lights and quality tier not saved, a won play shown crystallized) and what the player hears and sees when results are
  dropped (the words of the one `state` announcement)? [Completeness, Spec §US1; FR-R02G2507-001; Edge Cases;
  Clarifications Q1, Q3]
- [x] CHK002 Is it stated what the player sees in a replay (one step per action, "Step p of n", the commit judging the
  locked poses and the constellations crystallizing, orbit, inspection and preview available, the hint empty) and that
  a replay never changes progress or claims stars? [Clarity, Spec §US3; FR-R02G2507-004; Clarifications Q4]

## Deterministic invariants

- [x] CHK003 Is the trace defined exactly (the turns, zooms and locks of the winning play's effective actions in the
  order accepted, every undone action, every lock taken back with its unlock and every undone failed commit left out,
  then the one commit) with its bounds (64 to verify, 31 for an honest play, 5 … 12 certified) and when a result is
  replaced (fewer turns and zooms; a tie keeps the earlier trace)? [Clarity, Spec §Clarifications Q2; Research R2, R6]
- [x] CHK004 Is the reconciliation rule stated as a checkable condition (a fresh campaign-budget play of the certified
  level accepts 1 … 64 actions ending in its only commit with a win, the trace equals `winningTrace` of the replayed
  play, it spends at most `actionsSpent` turns and zooms, the stars match the rule against the certified length) with
  the frontier kept as saved and no budget bound on `actionsSpent` (undone turns and zooms count)? [Measurability, Spec
  §FR-R02G2507-003; Clarifications Q3; Research R3, R4, R7]
- [x] CHK005 Are the inputs of the state listed so determinism is testable (the opening seed, the certified catalog,
  the date given to `mode.daily`, the recorded actions; no clock or random source), and does a daily result replay with
  the budget it was won under (daily uses the campaign budget)? [Clarity, Spec §FR-R02G2507-005; Clarifications Q3, Q5;
  Edge Cases]
- [x] CHK006 Is it stated what digest v3 covers (level, play fingerprint, progress with traces and verified flags,
  mode) and that the sound choice, the tutorial step, the dropped count and every presentation value never enter it,
  while the sound choice is in the payload and `==`? [Consistency, Spec §Clarifications Q1; Research R9, R10]
- [x] CHK007 Is the replay step defined consistently across spec, research and data model (one step per trace action,
  a lock its own step, step i matching witness fingerprint i + 1, or i + 2 on the tutorial levels 1 … 3)?
  [Consistency, Spec §Clarifications Q4; Research R5; Data model §Replay]

## Empty and error states

- [x] CHK008 Are interrupted writes, damaged payloads (unknown trace action, invalid progress, unknown mode or tutorial
  step), schema 4 or newer saves, traces over 64 actions, illegal, failing, commit-less or unlock-holding traces,
  verified results with empty traces and levels that cannot be generated covered with named outcomes? [Coverage, Spec
  §Edge Cases; Clarifications Q3, Q5; Research R6, R13]
- [x] CHK009 Are replay refusals (`r02-g25.no-replay`, `r02-g25.replay-end`, `r02-g25.replay`) with their words, the
  controls still allowed during replay (the three replay controls, `tutorial.dismiss`, `settings.sound`) and the
  fractional values of the new controls (`r02-g25.not-whole`) defined, with every play action refused and nothing
  recorded? [Coverage, Spec §Clarifications Q1, Q4; FR-R02G2507-006]
- [x] CHK010 Are a save taken during a replay (restored only when its action records are an exact prefix of the
  verified trace with no unlock, undo or redo, else `damaged`) and a restored replay whose result was dropped or is
  unverified (back to campaign at that level or the frontier) defined? [Edge Case, Spec §Clarifications Q4; Research
  R12]
- [x] CHK011 Is the crystallization of a replayed win stated with the same accessibility treatment as any won commit
  (at once under Reduce Motion or Reduce Flashing, as feature 546 defines it)? [Consistency, Spec §Clarifications Q4;
  Research R8] (fixed 2026-11-30: the spec's Q4 and research R8 named only Reduce Motion, while feature 546 and the
  presenter's `crystalAtOnce` (`reduceMotion || reduceFlashing`) show it at once under either; both now name Reduce
  Flashing too)

## Restore work

- [x] CHK012 Is the restore work bounded by count (at most 100 results × 64 actions, each level certified at most once
  per process within the solver's 486,031 states settled, no other search)? [Measurability, Spec §Edge Cases;
  Clarifications Q3; Plan §Technical Context]

## Source licence, code-only feasibility and layout

- [x] CHK013 Are the replay controls placed in the existing accessible panel with its layout on both form factors
  (button rows that become columns at accessibility text sizes, wrapping text, the 520-point readable width on iPad),
  with labels, values, identifiers and announcements? [Coverage, Spec §FR-R02G2507-008] (fixed 2026-11-30: FR-008
  named only "the control panel"; it now says the replay controls are laid out as the rest of the panel on iPhone and
  iPad, as `StarlightSurveyorsControls` does today with `readableWidth` 520)
- [x] CHK014 Is it stated that all texts are original and that no network, accounts, third-party content, new art,
  model, shader or renderer are involved, so the feature is code only on the existing path? [Consistency, Spec
  §Negative Requirements; Assumptions; Plan §Constitution Check I, X, XIII]

## Changed tests

- [x] CHK015 Are the existing assertions that change named (schema version, newer-schema literals, digest domain and
  control list in the core, progression and identity tests; the Sound button's action and identifier list in the
  accessibility tests), with tests that do not pin them (feedback plan, gesture controller and wiring) left unchanged
  or only gaining cases? [Traceability, Spec §Clarifications Q5; Plan §Project Structure]

## Simulator proof

- [x] CHK016 Are sample sizes stated for round trips (500), migrations (100 + 100), edited saves (200) and certified
  traces (100), and the simulator proof through the experience port on iOS 27 (replay fingerprints, refusals, the
  dropped count once, the restored sound choice)? [Measurability, Spec §SC-R02G2507-001 … 006; Quickstart 2 … 4]

## Future D1/D2/D3 evidence

- [x] CHK017 Is a save surviving a real termination deferred to D1–D3 after ImplementationLock-100, with no simulator
  result standing in for it? [Completeness, Spec §SC-R02G2507-007; Plan §Constitution Check V]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK011 and CHK013 failed at first reading and were corrected (fixes F1x … F3x). Every other item passed at first
  reading.
