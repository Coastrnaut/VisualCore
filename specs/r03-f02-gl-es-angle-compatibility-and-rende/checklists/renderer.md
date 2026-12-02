# Requirements Quality Checklist: R03-F02 — Round 3 renderer audit

**Purpose**: Unit tests for the requirements of R03-F02 (completeness, clarity, GLSL ES 3.00 portability, determinism,
memory, performance, licensing, originality, paid content, privacy, no-ads, testing and evidence)
**Created**: 2026-12-01
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. Evaluated 2026-12-01 by the lead under the
owner's standing delegation; a failed item was corrected in the specification or plan first and the correction is
named. A checked box is never evidence of an implemented property: every property is proven by the command named in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Is every item of the source contract (interfaces, vendor pins, Xcode source, 26.5/27.2 shader compile
  assumptions) mapped to a requirement? [Spec §FR-R03F02-003, 004, 008]
- [x] CHK002 Does the requirement table name its source fields for each family's needs? [Spec §FR-R03F02-001]
- [x] CHK003 Is the outcome of a family finding defined, including the closures that are not allowed? [Spec
  §FR-R03F02-011]
- [x] CHK004 Is the content of the audit document listed (pins, table, results, hashes, gap verdict, prior completion)?
  [Spec §FR-R03F02-010]
- [x] CHK005 Are all four Round 3 families and their game counts stated from the catalog? [Spec §Overrides; corrected
  2026-12-01: Chromatic logic has 7 games, not 8]

## Clarity
- [x] CHK006 Is "unanswered" distinguished from "failed" and from "passed"? [Spec §FR-R03F02-002]
- [x] CHK007 Are the probe pixel properties stated with measurable thresholds? [Plan §Numeric stability: overlap ≥ 20/255
  brighter, half-float > 1.5 for 2.0, precision ≥ 23 bits]
- [x] CHK008 Is it clear which families need several draw buffers and why? [Clarifications Q5, Plan research D2]

## GLSL ES 3.00 portability
- [x] CHK009 Is shader compilation required on both runtimes, with the existing tests named as the proof? [Spec
  §FR-R03F02-008, SC-R03F02-005]
- [x] CHK010 Is high fragment precision a stated minimum rather than an assumption? [Plan research D2]

## Determinism and replay
- [x] CHK011 Is the probes' replay strategy defined (fixed geometry and clears, no time input, per-runtime hashes not
  compared across runtimes)? [Spec §Replay]
- [x] CHK012 Is the pin check deterministic given its inputs, with injected readers for tests? [Plan research D5]

## Memory and performance
- [x] CHK013 Is the GPU memory bound of the probes quantified? [Spec §Limits: ≤ 16 MiB; Plan: 64 × 64 targets]
- [x] CHK014 Is the run time of the audit bounded? [Spec §Limits: < 60 s per runtime]
- [x] CHK015 Is it stated that simulator values are not device values, and where device values come from? [Spec
  §Assumptions, Overrides]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK016 Are the frames required to be code-drawn with no image assets? [Spec §FR-R03F02-006]
- [x] CHK017 Is it stated that the feature touches no purchase, no advertising and no data collection? [Spec
  §Overrides (superseded "no IAP"); Plan Constitution XII]
- [x] CHK018 Does the pin record hold only commits, versions and builds, never a device identifier? [Data model §Pin
  record]

## Testing and evidence
- [x] CHK019 Does each success criterion carry a count? [Spec §SC-R03F02-001…008]
- [x] CHK020 Are the evidence types named: exact command exit (run-check), probe frame hash (PROBE line), simulator
  result bundle (XCTAttachment), source hash (pin record), and device samples later? [Clarifications Q3, Q4; Spec
  §Overrides]
- [x] CHK021 Are the invalid-table cases and the altered pin cases specified with the counts to be refused? [Spec
  §SC-R03F02-002, 006]

## Scenarios and edge cases
- [x] CHK022 Is context loss during a probe defined (one retry, then failure)? [Spec §Edge Cases]
- [x] CHK023 Is the unavailable-feature path defined (report, no frame)? [Spec §FR-R03F02-007, SC-R03F02-004]
- [x] CHK024 Is the duplicate-rejection condition stated? [Spec §Rejection as a duplicate]

## Notes
- `/speckit-implement` reads these markers and does not change them.
