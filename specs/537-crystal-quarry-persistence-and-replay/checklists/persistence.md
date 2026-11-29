# Requirements Quality Checklist: R02-G24-07 persistence and replay

**Purpose**: Unit tests for the requirements of feature 537 (saves, traces, reconciliation, migration, replay,
settings, determinism, error handling, accessibility, simulator proof, future D1/D2/D3 evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 527's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Player impact

- [x] CHK001 Is it stated what survives a save (level, plan records, selected plane, actions spent, mode, stars, open
  levels, tutorial step, sound choice; the lift fraction, cursor, previews, inspection, orbit, hint level and eased
  lights not saved) and what the player hears and sees when results are dropped? [Completeness, Spec §US1;
  FR-R02G2407-001; Edge Cases; Clarifications Q1, Q3]

## Deterministic invariants

- [x] CHK002 Is the trace defined exactly (the splits and lifts still in the final plan in the order accepted, each by
  its piece's name cell, a `select` only where the split's plane is not the selected one, then the commit; no undo,
  redo, rotate, unsplit or unlift) and when a result is replaced (fewer actions; a tie keeps the earlier trace)?
  [Clarity, Spec §Clarifications Q2]
- [x] CHK003 Is the reconciliation rule stated as a checkable condition (wins on a fresh campaign play of its level,
  equals the winning trace of its own replay, spends no more than the recorded actions spent, stars matching 535's
  rule) with the frontier kept as saved and no budget bound on actions spent (535 counts undone records)?
  [Measurability, Spec §FR-R02G2407-003; Clarifications Q3]
- [x] CHK004 Are the inputs of the state listed so determinism is testable (seed, catalog, date action, actions; no
  clock)? [Clarity, Spec §FR-R02G2407-005; Clarifications Q5]
- [x] CHK005 Is it stated what digest v3 covers (level, play fingerprint, progress with traces, mode) and that the
  sound choice, the tutorial step and the dropped count never enter it? [Consistency, Spec §Clarifications Q1]

## Empty and error states

- [x] CHK006 Are interrupted writes, damaged, edited and newer saves, traces over 64 actions, traces without a final
  commit and verified results with empty traces covered with named outcomes? [Coverage, Spec §Edge Cases;
  Clarifications Q3, Q5]
- [x] CHK007 Are replay refusals (`r02-g24.no-replay`, `r02-g24.replay-end`, `r02-g24.replay`) and the controls still
  allowed during replay (the replay controls, `tutorial.dismiss`, `settings.sound`; orbit, inspection and preview are
  presentation, not controls) defined, with every play action refused? [Coverage, Spec §Clarifications Q4;
  FR-R02G2407-006]
- [x] CHK008 Is a save taken during a replay defined (restored only when its records are an exact prefix of the
  verified trace, else damaged)? [Edge Case, Spec §Clarifications Q4]
- [x] CHK009 Is the replay step defined consistently (one step per trace action, a select its own step, matching the
  witness fingerprints offset by `begin` and the tutorial dismissal)? [Consistency, Spec §FR-R02G2407-004;
  Clarifications Q4]

## Restore work

- [x] CHK010 Is the restore work bounded by count (at most 100 results × 64 actions, the certifying generator run at
  most once per level per process within the solver's bound)? [Measurability, Spec §Edge Cases; Clarifications Q3]

## Source licence and layout

- [x] CHK011 Is it stated that no network, accounts or third-party content are involved? [Consistency, Spec §Negative
  Requirements; Assumptions]
- [x] CHK012 Are the replay controls placed in the existing accessible panel on both form factors, with announcements?
  [Coverage, Spec §FR-R02G2407-008]

## Changed tests

- [x] CHK013 Are the existing assertions that change named (schema version, digest domain and control list in the
  core, progression, orbit and identity tests; the newer-schema literals), with tests that do not pin them left
  unchanged? [Traceability, Spec §Clarifications Q5; Plan §Project Structure]

## Simulator proof

- [x] CHK014 Are sample sizes stated for round trips (500), migrations (100 + 100), edited saves (200) and certified
  traces (100), and the simulator replay proof through the experience port? [Measurability, Spec §SC-R02G2407-001 …
  006; Clarifications Q5]

## Future D1/D2/D3 evidence

- [x] CHK015 Is a save surviving a real termination deferred to D1–D3 after ImplementationLock-100? [Completeness, Spec
  §SC-R02G2407-007]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK003 failed at plan time and was corrected in the spec: the clarification bounded actions spent by the level's
  budget, which would drop honest results because 535 counts undone split and lift records. Every other item passed at
  first reading.
