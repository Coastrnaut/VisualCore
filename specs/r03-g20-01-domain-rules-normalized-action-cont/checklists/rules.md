# Requirements Quality Checklist: R03-G20-01 — Time-Lock Labyrinth rules

**Purpose**: Unit tests for the requirements of R03-G20-01, modelled on the rules.md of R03-G19-01. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the reuse of `ShuttleStep`, `BodyContact` and `CellGrid`, the run bound, the
contact rule with swaps, the departure-slot gate rule, the hold window, the corridor rules, the prefix-sound
constraint form over gate slots, licensing, originality, paid content, privacy, no-ads, and testing and evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (grid 2 … 12 by 2 … 12, route 2 … 32 cells, 1 … 6
  gates with patterns of `loop` slots, loop 2 … 8, locked gates, 1 … 3 sentinels with pivot, axis, amplitude 1 … 4,
  offset and direction, hold 0 … 6, horizon 1 … 120, budget 1 … 40, certifiedImpossible) and the derived rules
  (neighbouring distinct route cells, gates off the entry, corridors inside the grid and disjoint, inward direction at
  an end, some gate unlocked)? [FR-R03G2001-001; Spec §Decisions 1–3, §Input schema; data-model]
- [x] CHK002 Is every refusal named with a stable code, in a fixed check order, including the start-run refusals
  (`startContact`, `startSolved`) and the decode-only `encoding`? [FR-R03G2001-003; US1/AC2–3; data-model]
- [x] CHK003 Are all four judgement outcomes (`escaped`, `caught`, `stranded`, `impossible`) defined with their tick
  and sentinel data? [FR-R03G2001-007; Spec §Decisions 5, 7; contract §Texts]
- [x] CHK004 Are the normalized actions (toggle, undo, redo, restart, commit) and every rejection reason with its cue
  listed? [FR-R03G2001-008; Spec §Replay, invalid actions]
- [x] CHK005 Is every new file named? [Spec §Proposed files; plan §Project Structure]
- [x] CHK006 Are the three counterexamples given with complete level data and the exact expected reports?
  [Spec §Counterexamples; data-model §Fixed levels]

## Clarity
- [x] CHK007 Is the traveler's step unambiguous: one route index per tick, a wait only before a closed gate on the
  next index, staying at the exit? [Spec §Decision 2]
- [x] CHK008 Is the gate slot that decides a move fixed (slot t mod L of the departure tick) with the rejected
  reading and its effect named? [Spec §Decision 2; Clarifications Q3]
- [x] CHK009 Is a contact defined exactly, including a swap between two ticks and the body order with the traveler
  first? [Spec §Decision 4; Clarifications Q1]
- [x] CHK010 Is the hold window exact: arrival tick a, escape at a + hold, a contact up to a + hold catches, one after
  does not, and a hold that cannot end by the horizon is `stranded`? [Spec §Decision 5; Clarifications Q2;
  FR-R03G2001-007]
- [x] CHK011 Is it explicit that patterns repeat for the whole run? [Spec §Decision 2; Clarifications Q4]
- [x] CHK012 Are the corridor rules explicit (straight, inside the grid, disjoint, allowed over the entry and exit,
  only a tick-0 shared cell refused)? [Spec §Decision 3; Clarifications Q5; Edge Cases]
- [x] CHK013 Is the constraint form defined prefix-soundly over gate slots, with locked gates decided from the start
  and full-prefix agreement with the judgement? [Spec §Decision 8; contract §Constraint form; research S4]

## Consistency
- [x] CHK014 Do the fixture numbers agree across spec, data model, research and quickstart (4,096 patterns, 4
  escaping, the nearest 3 edits away by 6 sequences, 3,593 caught, 499 stranded, 2,510 within budget)?
  [Spec §Certified fixture; research S5; quickstart]
- [x] CHK015 Do the names agree across spec, plan, data model and contract (`LabyrinthPatterns`, `LabyrinthToggle`,
  `LabyrinthJudgement`, `TimeLockLabyrinthRun`, `g<k>` ids)? [contract; plan §Architecture]
- [x] CHK016 Does the spec's account of shared pieces match the plan's copy check (no lift, no API or reference
  change)? [Spec §Canonical overrides, §Exit gates; plan §Summary; research S1]
- [x] CHK017 Do the certification claims agree (shortest 3 with `.goal` only up to maxLength 3)? [US5/AC1;
  SC-R03G2001-006; research S5]
- [x] CHK018 Do all fixed levels satisfy the level rules the spec states (every grid side at least 2)?
  [Spec §Counterexamples; data-model §Fixed levels]

## Input and action semantics
- [x] CHK019 Is the tick on an action only checked for monotonicity, and the play fingerprint free of it?
  [Spec §Replay strategy]
- [x] CHK020 Are undo, redo and restart semantics (refund, snapshot, restart as an undoable step) defined?
  [FR-R03G2001-009; contract §Play]
- [x] CHK021 Is the behaviour of an ended level and of a commit that does not escape defined? [US4/AC2;
  data-model §State transitions]

## UX clarity and accessibility
- [x] CHK022 Is every gate state, body, contact and tick required to be readable without colour (symbols and
  numbers, `describe` texts)? [Spec §UI behaviour; contract §Texts]
- [x] CHK023 Is UI explicitly out of scope here with the feature that owns it named? [Spec §UI behaviour]

## GLSL 3 portability and rendering boundary
- [x] CHK024 Is it stated that this feature has no GLSL, that shaders only portray CPU truth, and where the boundary
  is first drawn? [Spec §UI behaviour; plan §Architecture]
- [x] CHK025 Is renderer acceptance required from actual GL screenshots, never mockups, with code-only art?
  [Spec §UI behaviour]

## Determinism and numeric robustness
- [x] CHK026 Are random sources, wall clocks and floating-point truth excluded? [FR-R03G2001-012]
- [x] CHK027 Are all values integers with stated bounds, and every sentinel cell kept in the grid by validation?
  [plan §Fail-closed paths; data-model]
- [x] CHK028 Is the behaviour on malformed patterns defined (missing gate or slot closed, extras ignored, no trap)?
  [contract §Malformed patterns]

## Memory and performance
- [x] CHK029 Is the run bounded (120 traveler moves, 360 shuttle steps, 3 · 121 contact tests) and the digest
  limited to 4,096 patterns? [Spec §Limits; plan §Technical Context]
- [x] CHK030 Is a memory budget stated for readouts and digests? [plan §Parallel work]
- [x] CHK031 Is it stated that host timing is measured, not asserted, and no hardware claim is made?
  [plan §Technical Context; Spec §Input]

## Reuse, originality and duplication
- [x] CHK032 Is the reuse of `ShuttleStep`, `BodyContact`, `CellGrid` and `RingTurns` named, and the absence of a
  further lift justified against existing code? [Spec §Canonical overrides; research S1, S6]
- [x] CHK033 Is the duplicate rule stated against every related game, Pendulum Timeglass first, with a rejection
  condition? [Spec §Rejection as a duplicate]

## Licensing, paid content, privacy, no-ads
- [x] CHK034 Are premium entitlement from the shared controller, no ads, no tracking and no accounts stated?
  [Spec §Canonical overrides, §Input; plan §Constitution Check XII]
- [x] CHK035 Is provenance recorded (archived design lines, catalog entry, golden seed)? [Spec §Assumptions]

## Testing and evidence
- [x] CHK036 Does every success criterion name a measurable count or pin and its platforms? [SC-R03G2001-001 … 008]
- [x] CHK037 Are evidence types named: command exits with run-check records, independent replay proof, source
  hashes (fingerprints, readout hash, judgement digest), simulator xcresults, and screenshots and signed device
  samples deferred to their features and ImplementationLock-100? [Spec §Exit gates; plan §Tests and commands]
- [x] CHK038 Are pins required to be predicted independently before the first build and pinned only after two
  agreeing host runs? [research S7; plan §Deterministic fixture format]

## Notes

- CHK016 failed at first: the spec still said a helper might be lifted and the reference regression would run "when
  VisualCore changes", while the plan lifts nothing. Spec §Canonical overrides and §Exit gates now say VisualCore is
  unchanged and no reference regression is needed (2026-12-23).
- CHK017 failed at first: US5/AC1 did not say that `.goal` uniqueness holds only up to maxLength 3 (the fixture has 4
  escaping patterns within its budget). It now names maxLength 3 (2026-12-23).
- CHK018 failed at first (found while planning): counterexample 1 was a 6 × 1 corridor, below the 2-row minimum, and
  FR-R03G2001-001 allowed 0 gates while a level needs an unlocked gate. The counterexample is now 6 × 2 and gates are
  1 … 6 (plan commit, 2026-12-23).
- All other items passed on the first reading.
