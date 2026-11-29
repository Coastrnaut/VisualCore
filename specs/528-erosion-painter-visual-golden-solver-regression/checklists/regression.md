# Requirements Quality Checklist: R02-G23-08 visual golden and solver regression

**Purpose**: Unit tests for the requirements of feature 518 (solver fixtures, alterations, golden set and description,
tolerances, memory, CI and local command, determinism, evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 518's checklist, after the
items were generated in this skill invocation; failures were corrected in the artifacts.

## Solver checks

- [x] CHK001 Are the per-level checks (generated level equal to the witness level, witness replay to a win on exactly
  the final run and not before, the solve at the band's length equal to the witness actions with its depth count,
  nearest miss and work) stated for all 100 levels? [Completeness, Spec §Clarifications Q1]
- [x] CHK002 Is the work check counted (work at most 20,000), never timed? [Clarity, Spec §Clarifications Q1]
- [x] CHK003 Are all sixteen alteration kinds named, the levels they apply to and the naming rule for failures?
  [Completeness, Spec §Clarifications Q2]
- [x] CHK004 Is the split into tests of 10 levels stated with its reason so each test stays short? [Non-Functional,
  Spec §Clarifications Q1]
- [x] CHK005 Is the fingerprint list's shape (after begin, after the tutorial on levels 1 … 3, then one per action)
  stated? [Clarity, Spec §Clarifications Q1]

## Golden frames

- [x] CHK006 Are the 17 frames, their size, camera, shown epoch and contents (positions, counts, values, the whole
  palette and material table) stated, with the reason for the failed frame? [Completeness, Spec §Clarifications Q3;
  Plan §Research R7]
- [x] CHK007 Is regeneration restricted to an explicit switch, and a missing or incomplete baseline a named failure?
  [Clarity, Spec §Clarifications Q3; Edge Cases]
- [x] CHK008 Are the simulator tolerances taken from feature 523's frame checks? [Measurability, Spec §FR-R02G2308-004;
  Clarifications Q3]

## Memory

- [x] CHK009 Are the cycle steps, the count (12), the 16 MB bound and the cycle-1 reference stated, with the isolation
  rule for the footprint bound? [Clarity, Spec §Clarifications Q4]

## CI and timing

- [x] CHK010 Are CI's named step, its half and the local command with its options and exit code specified?
  [Completeness, Spec §Clarifications Q5]
- [x] CHK011 Is it stated when the baseline is pinned (now: features 514 … 517 are recorded)? [Consistency, Spec
  §Clarifications Q5; Plan §Research R12]
- [x] CHK012 Is the test-only golden code kept out of the Release binary? [Coverage, Plan §Research R11]

## Player impact, licensing and evidence

- [x] CHK013 Is the player impact of each part (an unwinnable or non-minimal level, a misdrawn streak, outline or gauge, a
  leak) stated? [Coverage, Spec §User Scenarios]
- [x] CHK014 Are baselines stated to be code-computed descriptions, never pictures or third-party material? [Licensing,
  Spec §Canonical overrides]
- [x] CHK015 Are device-only measurements deferred to D1–D3 after ImplementationLock-100 with simulator results never
  counted as device evidence? [Completeness, Spec §SC-R02G2308-007]
- [x] CHK016 Are the code names the spec cites real (`heroEpoch(_:)` of `ErosionPainterScenarios`, the palette
  module-internal, `solve(_:maxDepth:)`)? [Traceability, Spec §Clarifications]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK005 failed at first reading: Q1 said only "per-action fingerprints"; it now states the list's shape as the witness
  files hold it (level 1: 2 actions, 4 fingerprints; level 4: 2 actions, 3 fingerprints). Every other item passed at
  first reading.
