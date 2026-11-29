# Requirements Quality Checklist: R02-G23-07 persistence and replay

**Purpose**: Unit tests for the requirements of feature 517 (saves, traces, reconciliation, migration, replay,
settings, determinism, error handling, accessibility, simulator proof, future D1/D2/D3 evidence)
**Created**: 2026-11-28
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-28, following feature 517's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Player impact

- [x] CHK001 Is it stated what survives a save (level, placements, seeds, actions left, mode, stars, open levels,
  tutorial step, sound choice; the shown epoch, cursor, tool, previews, inspection, hint level, view and eased lights
  not saved) and what the player hears and sees when results are dropped? [Completeness, Spec §US1; FR-R02G2307-001;
  Edge Cases; Clarifications Q2]

## Deterministic invariants

- [x] CHK002 Is the trace defined exactly (effective raise, lower, spillway, rain and clearRain actions, then the run; no
  undo or redo; actions spent still counting undone actions) and when a result is replaced (fewer actions; a tie keeps
  the earlier trace)? [Clarity, Spec §Clarifications Q1]
- [x] CHK003 Is the reconciliation rule stated as a checkable condition (wins on a fresh campaign play, the trace's
  actions no more than the recorded actions spent, stars matching the stars rule) with the frontier kept as saved?
  [Measurability, Spec §FR-R02G2307-003; Clarifications Q2]
- [x] CHK004 Are the inputs of the state listed so determinism is testable (seed, catalog, date action, actions; no
  clock)? [Clarity, Spec §FR-R02G2307-005; Clarifications Q5]
- [x] CHK005 Is it stated what digest v3 covers (level, play fingerprint, progress with traces, mode) and that the
  sound choice, the tutorial step, the shown epoch and the dropped count never enter it? [Consistency, Spec
  §Clarifications Q5]

## Empty and error states

- [x] CHK006 Are interrupted writes, damaged, edited and newer saves, traces over 64 actions, traces without a final run
  and verified results with empty traces covered with named outcomes? [Coverage, Spec §Edge Cases; Clarifications Q2,
  Q3]
- [x] CHK007 Are replay refusals (`r02-g23.no-replay`, `r02-g23.replay-end`, `r02-g23.replay`) and the actions still
  allowed during replay (epoch scrubbing, sound, tutorial dismissal, presentation) defined, with any arrangement action
  refused? [Coverage, Spec §Clarifications Q4; FR-R02G2307-006]
- [x] CHK008 Is a save taken during a replay defined (restored only when its records are the start of the verified
  trace, else damaged)? [Edge Case, Spec §Clarifications Q4]
- [x] CHK009 Is the shown epoch during replay defined consistently in FR-004 and the clarification (the epochs run after
  each step, `erosion.show` allowed)? [Consistency, Spec §FR-R02G2307-004; Clarifications Q4]

## Restore work

- [x] CHK010 Is the restore work bounded by count (at most 100 results × 64 actions, the certifying solver run at most
  once per level per process with at most 20,000 arrangements judged)? [Measurability, Spec §Edge Cases;
  Clarifications Q2]

## Source licence and layout

- [x] CHK011 Is it stated that no network, accounts or third-party content are involved? [Consistency, Spec §Negative
  Requirements; Assumptions]
- [x] CHK012 Are the replay controls placed in the existing accessible panel on both form factors, with announcements?
  [Coverage, Spec §FR-R02G2307-008]

## Changed tests

- [x] CHK013 Are the existing assertions that change named, the newer-schema literal versions and every schema version
  assertion included? [Traceability, Spec §Clarifications Q5; SC-R02G2307-005]

## Simulator proof

- [x] CHK014 Are sample sizes stated for round trips (500), migrations (100), edited saves (200) and certified traces
  (100), and the simulator replay proof through the experience port? [Measurability, Spec §SC-R02G2307-001 … 004, 006]

## Future D1/D2/D3 evidence

- [x] CHK015 Is a save surviving a real termination deferred to D1–D3 after ImplementationLock-100? [Completeness, Spec
  §SC-R02G2307-007]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK009, CHK010 and CHK013 failed at first reading and were corrected in the spec: FR-004 said the replay keeps the
  shown epoch while the clarification shows the epochs run after each step (fixed in the plan step); the Restore work
  edge case omitted the certifying solver's first run per level (at most 20,000 arrangements judged); and the changed
  tests named only the newer-schema literals, not the schema assertions of the core, progression and identity tests.
