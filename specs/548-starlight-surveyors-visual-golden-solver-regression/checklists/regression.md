# Requirements Quality Checklist: R02-G25-08 visual golden and solver regression

**Purpose**: Unit tests for the requirements of feature 548 (player impact, solver fixtures, alterations, golden set
and description, tolerances, memory, CI and local command, determinism, empty and error states, source licence and
code-only feasibility, iPad and iPhone layout, simulator proof, future D1/D2/D3 evidence)
**Created**: 2026-11-30
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-30, following feature 538's checklist, after the
items were generated in this skill invocation; every item but CHK008, CHK009, CHK011 and CHK015 passed at first
reading; they were fixed in the spec the same day. Facts were read against the installed code
(`StarlightSurveyorsSceneGeometry.paintOrder(_:)` laying out at tier 0, the broken marks set only in stage `failed` or
`result`, `StarlightSurveyorsSceneSnapshot.failure` carrying the report's prediction while playing,
`StarlightSurveyorsTest.settledTime(_:)` with its 0.25 s settle margin, `StarlightSurveyorsWitness.decode(_:)`).

## Player impact

- [x] CHK001 Is the player impact of each part (an unwinnable or non-minimal level, a star, lens or pip drawn in the
  wrong place or colour, an app that grows until the system ends it, a regression caught before a gate) stated?
  [Coverage, Spec §User Scenarios]

## Solver checks

- [x] CHK002 Are the per-level checks (generated level equal to the witness level part by part and by fingerprint,
  witness replay to a win on exactly the final commit and on no proper prefix, fingerprints, state digests and commit
  report, the solve at the band's plan length equal to the witness actions with its depth counts, nearest miss, poses
  settled, passing and work) stated for all 100 levels? [Completeness, Spec §Clarifications Q1; FR-R02G2508-001]
- [x] CHK003 Is the work check counted (work equal to the stored difficulty and at most 486,031), never timed, with the
  largest catalog work (3,234, level 92) named? [Clarity, Spec §Clarifications Q1; Edge Cases]
- [x] CHK004 Are all sixteen alteration kinds named, with their candidate rule, the fallbacks (the checkpoint repeated
  where every lens is used), the levels they apply to (1, 41, 81), the fixed seed 2_549 and the naming rule for
  failures? [Completeness, Spec §Clarifications Q2; FR-R02G2508-002]
- [x] CHK005 Is it shown that every alteration kind has an accepted candidate on levels 1, 41 and 81 (from the catalog
  shape), so no kind is silently skipped? [Consistency, Spec §Facts; Assumptions]
- [x] CHK006 Is the split into 10 tests of 10 levels stated so each test stays under 10 seconds? [Non-Functional, Spec
  §Clarifications Q1; FR-R02G2508-007]

## Golden frames

- [x] CHK007 Are the 17 frames, their size, camera, play state (the witness less the final lock and commit, the hero,
  the failed commit), crystal fraction and contents (positions, counts, values, the whole palette and material table)
  stated, with the reason for the level-frame state and the failed frame? [Completeness, Spec §Clarifications Q3]
- [x] CHK008 Is the failure value read by stage, so a playing snapshot's predicted failure is not described and `depth`
  and `edge` stay apart? [Clarity, Spec §Clarifications Q3; Plan §Research R8] (fixed 2026-11-30: the spec said
  "the failure kind (null unless failed)", while a playing snapshot carries the report's predicted failure
  (`unfinished` on every level frame) and the broken marks need stage `failed` or `result`; Q3 now names the failure's
  case name only in stage `failed` or `result`, null otherwise, as research R8 and the data model say)
- [x] CHK009 Is it unambiguous which counts are tier-independent and which tier-only parts are left out? [Clarity, Spec
  §Clarifications Q3; Edge Cases; Plan §Research R9] (fixed 2026-11-30: the spec counted `paintOrder` by its 28 kinds,
  which include stardust, sparkle and glow, while also saying sparkle, stardust and glow shells are not described;
  Q3 now states that `paintOrder` lays out at tier 0 for every tier, so its stardust, sparkle and glow entries are the
  tier-0 lists shared by the three tiers, and that only what each tier actually draws is left out)
- [x] CHK010 Is regeneration restricted to an explicit switch, and a missing, unreadable or incomplete baseline a named
  failure, with the pinned digest self-check? [Clarity, Spec §Clarifications Q3; Edge Cases; FR-R02G2508-003]
- [x] CHK011 Is the frame time of each golden frame stated for the description and for the simulator, including the
  hero frame? [Clarity, Spec §Clarifications Q3; Plan §Research R15] (fixed 2026-11-30: the spec gave time 0 for the
  level frames only, while research R15 draws the hero at the settled time; Q3 now states that every description is
  computed at time 0 (the geometry never reads the time) and that the simulator draws the hero frame at the
  feature-543 settled time, crystal start plus 0.5 s plus the 0.25 s settle margin, the others at time 0)
- [x] CHK012 Are the simulator tolerances taken from feature 543's frame checks and a fallback frame a failure with its
  reason? [Measurability, Spec §FR-R02G2508-004; Clarifications Q3]
- [x] CHK013 Does every count the description lists have a source in the scene code (element kinds from `paintOrder`,
  pairs and held lenses from the snapshot, broken elements from the drawn pieces' broken mark), so no existing source
  changes? [Traceability, Plan §Research R4; Contract]

## Memory

- [x] CHK014 Are the cycle steps, the count (12), the 16 MB bound and the cycle-1 reference stated, with the isolation
  rule for the footprint bound, `liveObjectCount` 0 after each close and warning, and `fallbackReason` nil? [Clarity,
  Spec §Clarifications Q4; FR-R02G2508-005]

## Empty and error states

- [x] CHK015 Are the failures for absent or damaged inputs specified (an unreadable witness, a nil or over-bound
  search, a refused alteration copy, a point that does not project, an unavailable footprint)? [Coverage, Spec §Edge
  Cases] (fixed 2026-11-30: a missing or unreadable witness file had no stated outcome; the edge cases now say the
  level's check fails naming the level and the file with the decoder's `malformed` or `newerSchema` reason, never
  skipped)

## CI and timing

- [x] CHK016 Are CI's named step, its half and position, the unchanged filters and the local command with its options,
  summary lines and exit code specified? [Completeness, Spec §Clarifications Q5; FR-R02G2508-006]
- [x] CHK017 Is it stated when the baseline is pinned (after R02-G25-05 … 07 are recorded, while the solver, memory and
  CI parts proceed)? [Consistency, Spec §Clarifications Q5; Assumptions]
- [x] CHK018 Is the regression deterministic (fixed seeds, no clock, no random source, no wall-clock assertion on CI)
  and free of changes to rules, levels, witnesses, saves or state? [Non-Functional, Spec §FR-R02G2508-007; Edge Cases]

## Licence, code-only feasibility and layout

- [x] CHK019 Are baselines stated to be code-computed descriptions, never pictures or third-party material, with
  originality unchanged from R02-G25-03 and 06? [Licensing, Spec §Canonical overrides; Traceability; Excluded Scope]
- [x] CHK020 Is the golden description feasible from the existing CPU geometry alone (no new renderer, GLSL or
  geometry helper) and the test-only code kept out of the Release binary? [Feasibility, Spec §FR-R02G2508-008; Plan
  §Constitution Check]
- [x] CHK021 Is the iPad and iPhone layout scope stated (no interface change; golden frames at one size, 1,152 × 768,
  and the authored orbit)? [Coverage, Spec §Edge Cases]

## Simulator proof and device evidence

- [x] CHK022 Are the simulator proofs named (the golden-frame and memory classes on `sim-27.2` through the local
  command), with simulator bounds called conservative and device bounds left to the device campaign? [Measurability,
  Spec §Clarifications Q5; Assumptions]
- [x] CHK023 Are device-only measurements (frame time and memory at each tier) deferred to D1–D3 after
  ImplementationLock-100, with no device touched in this feature? [Completeness, Spec §SC-R02G2508-007; Excluded Scope]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK008, CHK009 and CHK011 settled the plan's three wording points (failure value read by stage, tier-only counts,
  simulator time for the hero frame) in the spec's Q3; CHK015 added the unreadable-witness edge case. Every other item
  passed at first reading.
