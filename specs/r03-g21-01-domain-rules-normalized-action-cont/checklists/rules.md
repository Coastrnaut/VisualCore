# Requirements Quality Checklist: R03-G21-01 — Phase Garden rules

**Purpose**: Unit tests for the requirements of R03-G21-01, modelled on the rules.md of R03-G20-01. Areas covered:
completeness, clarity, input and action semantics, UX clarity and accessibility, GLSL 3 portability, determinism,
numeric robustness, memory, performance, the run bound, the same-tick cascade and its order-independence, the
shared-bloom and lone-bloom rules, the hold window and the late-sync rule, the readout covering the whole run, the
prefix-sound constraint form over gust slots, licensing, originality, paid content, privacy, no-ads, and testing and
evidence.
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-23
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named in the notes. A checked box is never evidence of a property. Each property is proven by the
command in quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Does the spec name every level field with its range (2 … 4 flowers, cycle 3 … 12, start phase below the
  cycle, stamina 0 … 6, 0 … 12 links with nudge 1 … 3, loop 2 … 8, gusts 0 … n, locked slots with one left free,
  hold 0 … 6, horizon 1 … 120, budget 1 … 40, certifiedImpossible) and the derived rules (links sorted, no self link,
  no repeated pair)? [FR-R03G2101-001; Spec §Decisions 1–2, §Input schema; data-model]
- [x] CHK002 Is every refusal named with a stable code, in a fixed check order, including `startSolved` and the
  decode-only `encoding`? [FR-R03G2101-003; US1/AC2–3; data-model]
- [x] CHK003 Are all four judgement outcomes (`synced`, `wilted`, `unsynced`, `impossible`) defined with their tick
  and flower data? [FR-R03G2101-007; Spec §Decisions 5–7; contract §Texts]
- [x] CHK004 Are the normalized actions (set gust, undo, redo, restart, commit) and every rejection reason with its
  cue listed? [FR-R03G2101-008; Spec §Replay, invalid actions]
- [x] CHK005 Is every new file named? [Spec §Proposed files; plan §Project Structure]
- [x] CHK006 Are the three counterexamples given with complete level data and the exact expected reports?
  [Spec §Counterexamples; data-model §Fixed levels]

## Clarity
- [x] CHK007 Is growth unambiguous: every phase + 1, the gusted flower + 1 more, the slot of the departure tick?
  [Spec §Decisions 2–3]
- [x] CHK008 Is the cascade defined exactly (index-order blooms, bloom-order processing, links in stored order, at
  most one bloom per flower per tick, reset to 0, excess lost) with the rejected readings named? [Spec §Decision 4;
  Clarifications Q1, Q3]
- [x] CHK009 Is the cascade's order-independence stated, with the order affecting only the readout's bloom list?
  [Spec §Decision 4; Clarifications Q5]
- [x] CHK010 Are lone and shared blooms defined exactly, including that a shared bloom is never lone during the hold?
  [Spec §Decisions 5–6; Clarifications Q2]
- [x] CHK011 Is the hold window exact: sync at T, synced at T + hold, a wilt at T + 1 … T + hold fails, a sync with
  T + hold > horizon is `unsynced` at once? [Spec §Decision 6; Clarifications Q4; FR-R03G2101-007]
- [x] CHK012 Does the readout cover ticks 0 … horizon whatever the judgement? [FR-R03G2101-006; research S3; contract]
- [x] CHK013 Is the constraint form defined prefix-soundly over gust slots, with locked slots decided from the start
  and full-prefix agreement with the judgement? [Spec §Decision 8; contract §Constraint form; research S4]

## Consistency
- [x] CHK014 Do the fixture numbers agree across spec, data model, research and quickstart (4,096 loops, 68 syncing,
  4,028 wilted, the nearest 3 edits away by 6 sequences, 694 within 3 edits)? [Spec §Certified fixture; research S5;
  quickstart]
- [x] CHK015 Do the names agree across spec, plan, data model and contract (`GustLoop`, `GardenEdit`,
  `GardenJudgement`, `PhaseGardenRun`, `s<k>`, `f<k>`, `calm`)? [contract; plan §Architecture]
- [x] CHK016 Does the spec's account of shared pieces match the plan's copy check (no lift, no API or reference
  change)? [Spec §Canonical overrides, §Exit gates; plan §Summary; research S1]
- [x] CHK017 Do the certification claims agree (shortest 3 with `.goal` only up to maxLength 3)? [US5/AC1;
  SC-R03G2101-006; research S5]
- [x] CHK018 Do all fixed levels satisfy the level rules the spec states, and does the CI group named agree across
  spec and plan? [data-model §Fixed levels; Spec §Exit gates; plan research S8]

## Input and action semantics
- [x] CHK019 Is the tick on an action only checked for monotonicity, and the play fingerprint free of it?
  [Spec §Replay strategy]
- [x] CHK020 Are undo, redo and restart semantics (refund, snapshot, restart as an undoable step) defined?
  [FR-R03G2101-009; contract §Play]
- [x] CHK021 Is the behaviour of an ended level, of an unchanged value and of a commit that does not sync defined?
  [US2/AC2; US4/AC2; data-model §State transitions]

## UX clarity and accessibility
- [x] CHK022 Is every phase, bloom, gust and stamina required to be readable without colour (numbers and symbols,
  `describe` texts)? [Spec §UI behaviour; contract §Texts]
- [x] CHK023 Is UI explicitly out of scope here with the feature that owns it named? [Spec §UI behaviour]

## GLSL 3 portability and rendering boundary
- [x] CHK024 Is it stated that this feature has no GLSL, that shaders only portray CPU truth, and where the boundary
  is first drawn? [Spec §UI behaviour; plan §Architecture]
- [x] CHK025 Is renderer acceptance required from actual GL screenshots, never mockups, with code-only art?
  [Spec §UI behaviour]

## Determinism and numeric robustness
- [x] CHK026 Are random sources, wall clocks and floating-point truth excluded? [FR-R03G2101-012]
- [x] CHK027 Are all values integers with stated bounds (phases at most 22 within a tick, ticks ≤ 120)?
  [plan §Fail-closed paths; data-model]
- [x] CHK028 Is the behaviour on malformed loops defined (a missing slot or out-of-range value calm, extras ignored,
  no trap)? [contract §Malformed loops]

## Memory and performance
- [x] CHK029 Is the run bounded (120 ticks of 4 growth steps, 4 blooms and 12 pushes) and the digest limited to 4,096
  loops? [Spec §Limits; plan §Technical Context]
- [x] CHK030 Is a memory budget stated for readouts and digests? [plan §Parallel work]
- [x] CHK031 Is it stated that host timing is measured, not asserted, and no hardware claim is made?
  [plan §Technical Context; Spec §Input]

## Reuse, originality and duplication
- [x] CHK032 Is the reuse of `RingTurns` and the shared puzzle, search, encoding and history pieces named, and the
  absence of a lift justified against existing code (Spectrum Garden's static blooms included)? [Spec §Canonical
  overrides; research S1, S6]
- [x] CHK033 Is the duplicate rule stated against every related game, Pendulum Timeglass and Time-Lock Labyrinth
  first, with a rejection condition? [Spec §Rejection as a duplicate]

## Licensing, paid content, privacy, no-ads
- [x] CHK034 Are premium entitlement from the shared controller, no ads, no tracking and no accounts stated?
  [Spec §Canonical overrides, §Input; plan §Constitution Check XII]
- [x] CHK035 Is provenance recorded (archived design lines, catalog entry, golden seed)? [Spec §Assumptions]

## Testing and evidence
- [x] CHK036 Does every success criterion name a measurable count or pin and its platforms, and is every judgement
  kind SC-R03G2101-004 names reachable on a fixed level? [SC-R03G2101-001 … 008; data-model §Fixed levels]
- [x] CHK037 Are evidence types named: command exits with run-check records, independent replay proof, source
  hashes (fingerprints, readout hash, judgement digest), simulator xcresults, and screenshots and signed device
  samples deferred to their features and ImplementationLock-100? [Spec §Exit gates; plan §Tests and commands]
- [x] CHK038 Are pins required to be predicted independently before the first build and pinned only after two
  agreeing host runs? [research S7; plan §Deterministic fixture format]

## Notes

- CHK012 failed at first: FR-R03G2101-006 did not say the readout covers the whole run whatever the judgement, while
  research S3 and the contract do. FR-R03G2101-006 now says ticks 0 … horizon (2026-12-23).
- CHK016 failed at first: the spec left the lift to the plan and the reference regression "only if VisualCore
  changes", while the plan lifts nothing. Spec §Canonical overrides and §Exit gates now say VisualCore is unchanged
  and no reference regression is needed (2026-12-23).
- CHK018 failed at first: the spec said "a round-three host group" while the plan names group c; the spec now names
  group c in §Exit gates and §Proposed files (2026-12-23).
- CHK036 failed at first: no fixed level showed a wilt during the hold or a run without any sync by the horizon, so
  SC-R03G2101-004's kinds were not all reachable. `r03-g21-tight` was replaced by a level that shows synced, wilted,
  wilted in the hold, a late sync and no sync (data-model, research pins and SC-R03G2101-004 updated, 2026-12-23).
- All other items passed on the first reading.
