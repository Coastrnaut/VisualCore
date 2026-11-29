# Requirements Quality Checklist: R02-G24-08 visual golden and solver regression

**Purpose**: Unit tests for the requirements of feature 538 (solver fixtures, alterations, golden set and description,
tolerances, memory, CI and local command, determinism, evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 528's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Solver checks

- [x] CHK001 Are the per-level checks (generated level equal to the witness level, witness replay to a win on exactly
  the final commit and not before, the solve at the band's length equal to the witness actions with its depth counts,
  nearest miss and work) stated for all 100 levels? [Completeness, Spec §Clarifications Q1]
- [x] CHK002 Is the work check counted (work equal to the stored difficulty and at most 50,000), never timed? [Clarity,
  Spec §Clarifications Q1]
- [x] CHK003 Are all sixteen alteration kinds named, the levels they apply to (1, 41, 81), the fixed seed and the
  naming rule for failures? [Completeness, Spec §Clarifications Q2]
- [x] CHK004 Is the split into tests of 10 levels stated so each test stays short? [Non-Functional, Spec
  §Clarifications Q1]
- [x] CHK005 Is the fingerprint list's shape (after `begin`, after `dismissTutorial` on levels 1 … 3, then one per
  action) stated? [Clarity, Spec §Clarifications Q1]

## Golden frames

- [x] CHK006 Are the 17 frames, their size, camera, lift fraction and contents (positions, counts, values, the whole
  palette and material table) stated, with the reason for the failed frame? [Completeness, Spec §Clarifications Q3]
- [x] CHK007 Is regeneration restricted to an explicit switch, and a missing or incomplete baseline a named failure?
  [Clarity, Spec §Clarifications Q3; Edge Cases]
- [x] CHK008 Are the simulator tolerances taken from feature 533's frame checks? [Measurability, Spec
  §FR-R02G2408-004; Clarifications Q3]
- [x] CHK009 Does every count the description lists have a source in the scene code (the gauge ticks through an
  extracted helper with unchanged output; targets exposed as the target nodes among the exposed nodes; broken elements
  from the failure marks)? [Traceability, Spec §Clarifications Q3; Plan §Research]

## Memory

- [x] CHK010 Are the cycle steps, the count (12), the 16 MB bound and the cycle-1 reference stated, with the isolation
  rule for the footprint bound and the board scene's live-object count? [Clarity, Spec §Clarifications Q4]

## CI and timing

- [x] CHK011 Are CI's named step, its half and the local command with its options and exit code specified?
  [Completeness, Spec §Clarifications Q5]
- [x] CHK012 Is it stated when the baseline is pinned (after R02-G24-05 … 07 are recorded, while the solver, memory and
  CI parts may proceed)? [Consistency, Spec §Clarifications Q5]
- [x] CHK013 Is the test-only golden code kept out of the Release binary? [Coverage, Plan §Constitution Check]

## Player impact, licensing and evidence

- [x] CHK014 Is the player impact of each part (an unwinnable or non-minimal level, a misdrawn fracture, gem or gauge,
  a leak) stated? [Coverage, Spec §User Scenarios]
- [x] CHK015 Are baselines stated to be code-computed descriptions, never pictures or third-party material? [Licensing,
  Spec §Canonical overrides]
- [x] CHK016 Are device-only measurements deferred to D1–D3 after ImplementationLock-100 with simulator results never
  counted as device evidence? [Completeness, Spec §SC-R02G2408-007]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK009 failed at plan time: the description listed gauge ticks, targets exposed and broken elements, which have no
  count field in the scene code; the plan sources each (a `gaugeTicks(_:)` helper extracted from the gauge drawing with
  unchanged output, the target nodes among the exposed nodes, the layout's failure marks). Every other item passed at
  first reading.
