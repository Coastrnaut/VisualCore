# Requirements Quality Checklist: R03-G19-01 — Pendulum Timeglass rules

**Purpose**: Unit tests for the requirements of R03-G19-01, modelled on the rules.md files of R03-G17-01 and
R03-G18-01. Areas covered: completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3
portability, determinism, numeric robustness, memory, performance, the shared `ShuttleStep` and `BodyContact` lifts
and reuse, the run bound, the contact rule with swaps, the repeating loop of holds, the prefix-sound constraint form
over hold bits, licensing, originality, paid content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (width 2 … 24, 1 … 4 pendulums with pivot,
  amplitude 1 … 4, offset, direction and mark, loop 2 … 8, start holds, locked, horizon 1 … 120, window, budget
  1 … 40, certifiedImpossible) and the derived rules (track inside the line, inward direction at an end, marks
  distinct and on their own tracks, some pendulum unlocked)? [FR-R03G1901-001; Spec §Input schema; data-model]
- [x] CHK002 Is every refusal named with a stable code, in a fixed check order, including the start-run refusals
  (`startContact`, `startSolved`) and the decode-only `encoding`? [FR-R03G1901-003; US1/AC2–3; data-model]
- [x] CHK003 Are all four judgement outcomes (`synced`, `contact`, `unsynced`, `impossible`) defined with their tick
  and pair data? [FR-R03G1901-007; Spec §Decisions 4, 6; contract §Texts]
- [x] CHK004 Are the normalized actions (toggle, undo, redo, restart, commit) and every rejection reason with its cue
  listed? [FR-R03G1901-008; Spec §Replay, invalid actions]
- [x] CHK005 Is every new file named, including the two shared files and their tests? [Spec §Proposed files; plan
  §Project Structure]
- [x] CHK006 Are the three counterexamples given with complete level data and the exact expected reports?
  [Spec §Counterexamples; data-model §Fixed levels]

## Clarity
- [x] CHK007 Is the step of a bob unambiguous at an end and when held (reverse on reaching an end; a held bob keeps
  offset and direction)? [Spec §Decision 1; Clarifications Q4]
- [x] CHK008 Is a contact defined exactly, including a swap between two ticks, the pair order and the order of the
  shared-position and swap tests? [Spec §Decision 3; Clarifications Q1; contract `BodyContact`]
- [x] CHK009 Is it explicit that holds repeat at every tick of their slot for the whole run? [Spec §Decision 2;
  Clarifications Q3]
- [x] CHK010 Is it explicit that a contact after the synchronization tick does not count, and that the first
  qualifying tick is reported? [Spec §Decision 4; Clarifications Q2; FR-R03G1901-007]
- [x] CHK011 Is the archived "held for 5 fixed ticks" explicitly superseded with a reason? [Spec §Canonical overrides;
  Clarifications Q5]
- [x] CHK012 Is the constraint form defined prefix-soundly over hold bits, with locked pendulums decided from the
  start and full-prefix agreement with the judgement? [Spec §Decision 7; contract §Constraint form]

## Consistency
- [x] CHK013 Do the fixture numbers agree across spec, data model, research and quickstart (4,096 schedules, one
  synced, shortest 3 by 6 sequences, 3,775 contacts, 320 unsynced, 2,510 within budget)? [Spec §Certified fixture;
  research S5; quickstart]
- [x] CHK014 Do the names agree across spec, plan, data model and contract (`TimeglassSchedule`, `TimeglassToggle`,
  `TimeglassJudgement`, `PendulumTimeglassRun`, `p<k>` ids)? [contract; plan §Architecture]
- [x] CHK015 Does the spec's account of shared pieces match the plan's two lifts and the API baseline exit gate?
  [Spec §Canonical overrides, §Exit gates; plan §Summary]

## Input and action semantics
- [x] CHK016 Is the tick on an action only checked for monotonicity, and the play fingerprint free of it?
  [Spec §Replay strategy]
- [x] CHK017 Are undo, redo and restart semantics (refund, snapshot, restart as an undoable step) defined?
  [FR-R03G1901-009; contract §Play]
- [x] CHK018 Is the behaviour of an ended level and of a commit that does not synchronize defined? [US4/AC2;
  data-model §State transitions]

## UX clarity and accessibility
- [x] CHK019 Is every mark, hold, contact and tick required to be readable without colour (symbols and numbers,
  `describe` texts)? [Spec §UI behaviour; contract §Texts]
- [x] CHK020 Is UI explicitly out of scope here with the feature that owns it named? [Spec §UI behaviour]

## GLSL 3 portability and rendering boundary
- [x] CHK021 Is it stated that this feature has no GLSL, that shaders only portray CPU truth, and where the boundary
  is first drawn? [Spec §UI behaviour; plan §Architecture]
- [x] CHK022 Is renderer acceptance required from actual GL screenshots, never mockups, with code-only art?
  [Spec §UI behaviour]

## Determinism and numeric robustness
- [x] CHK023 Are random sources, wall clocks and floating-point truth excluded? [FR-R03G1901-012]
- [x] CHK024 Are all values integers with stated bounds, and the shuttle's step total and overflow-free?
  [plan §Fail-closed paths; contract `ShuttleStep`]
- [x] CHK025 Is the behaviour on malformed schedules defined (missing slots empty, extra ignored, bad indices
  ignored, no trap)? [contract §Malformed schedules]

## Memory and performance
- [x] CHK026 Is the run bounded (480 steps, 726 pair tests) and the digest limited to 4,096 schedules?
  [Spec §Limits; plan §Technical Context]
- [x] CHK027 Is a memory budget stated for readouts and digests? [plan §Parallel work]
- [x] CHK028 Is it stated that host timing is measured, not asserted, and no hardware claim is made?
  [plan §Technical Context; Spec §Input]

## Reuse, originality and duplication
- [x] CHK029 Is each lift justified by a named second user and checked against existing code? [research S1]
- [x] CHK030 Is the duplicate rule stated against every related game, with a rejection condition? [Spec §Rejection
  as a duplicate]

## Licensing, paid content, privacy, no-ads
- [x] CHK031 Are premium entitlement from the shared controller, no ads, no tracking and no accounts stated?
  [Spec §Canonical overrides, §Input; plan §Constitution Check XII]
- [x] CHK032 Is provenance recorded (archived design lines, catalog entry, golden seed)? [Spec §Assumptions]

## Testing and evidence
- [x] CHK033 Does every success criterion name a measurable count or pin and its platforms? [SC-R03G1901-001 … 008]
- [x] CHK034 Are evidence types named: command exits with run-check records, independent replay proof, source
  hashes (fingerprints, readout hash, judgement digest), simulator xcresults, and screenshots and signed device
  samples deferred to their features and ImplementationLock-100? [Spec §Exit gates; plan §Tests and commands]
- [x] CHK035 Are pins required to be predicted independently before the first build and pinned only after two
  agreeing host runs? [research S7; plan §Deterministic fixture format]

## Notes

- CHK015 failed at first: the spec still said a helper would be lifted "unless the plan's copy check finds" one,
  while the plan lifts `ShuttleStep` and `BodyContact`. Spec §Canonical overrides, §Exit gates and §Proposed files
  now name both lifts (2026-12-23).
- All other items passed on the first reading.
