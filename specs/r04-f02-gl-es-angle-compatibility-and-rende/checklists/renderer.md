# Requirements Quality Checklist: R04-F02 — Round 4 renderer audit

**Purpose**: Unit tests for the requirements of R04-F02 (completeness, clarity, GLSL ES 3.00 portability, determinism,
memory, performance, licensing, originality, paid content, privacy, no-ads, testing and evidence)
**Created**: 2026-12-23
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. Evaluated 2026-12-23 by the lead under the
owner's standing delegation; a failed item was corrected in the specification first and the correction is named. A
checked box is never evidence of an implemented property: every property is proven by the command named in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Is every item of the source contract (interfaces, vendor pins, Xcode source, 26.5/27.2 shader compile
  assumptions) mapped to a requirement? [Spec §FR-R04F02-003, 004, 008]
- [x] CHK002 Is the per-game decision behind each of the 48 table entries stated, with the games named by id?
  [Clarifications Q1; Spec §FR-R04F02-001]
- [x] CHK003 Are the three new feature keys named with their minimums and the games that need them? [Clarifications Q1;
  Spec §Input schema]
- [x] CHK004 Is the outcome of a family or framework finding defined, including the closures not allowed?
  [Spec §FR-R04F02-011, Edge Cases]
- [x] CHK005 Are the framework findings (no stencil-carrying target, no depth-texture target) named with their fallback
  and the feature that closes them? [Clarifications Q2]
- [x] CHK006 Is the audit document's content listed (pins, table, results, hashes, verdict, prior completions)?
  [Spec §FR-R04F02-010]
- [x] CHK007 Is every new or changed file named? Gap fixed: the table generator and the pin-check option were added to
  "Proposed files". [Spec §Proposed files]

## Clarity
- [x] CHK008 Is the probe count per runtime fixed as a number, with its split by family and part? [Clarifications Q3;
  Spec §SC-R04F02-003]
- [x] CHK009 Are the pixel properties of the stencil, instancing and depth-texture probes stated as measurable
  conditions? [Clarifications Q3]
- [x] CHK010 Is the toolchain the Round 4 pin record names stated with versions and builds? [Clarifications Q4]
- [x] CHK011 Is it explicit that the Round 3 record and test stay unchanged, and how its Xcode difference is handled?
  [Clarifications Q4, Q5]

## Consistency
- [x] CHK012 Do the success criteria use the same counts as the clarifications (48 entries, 32 parts, 64 lines)?
  [Spec §SC-R04F02-001, 003]
- [x] CHK013 Is the raw-GL decision consistent with the rule that a gap is never closed by a second renderer, a fork or
  a patch? [Spec §FR-R04F02-011; Clarifications Q2]
- [x] CHK014 Is the reuse disposition consistent with the decision to add no public API? [Spec §Overrides,
  §Assumptions, §FR-R04F02-012]

## GLSL ES 3.00 portability, determinism, memory, performance
- [x] CHK015 Are the new features limited to core OpenGL ES 3.0 (no extension), so the probe shaders stay GLSL ES 3.00?
  [Clarifications Q2]
- [x] CHK016 Is the replay rule stated (fixed geometry, no time input, hashes compared per runtime only)? [Spec
  §Replay]
- [x] CHK017 Are memory and time bounded (64 × 64 targets within the 256 × 256 limit, ≤ 16 MiB per probe, ≤ 64 instances, < 60 s per
  runtime)? [Spec §Limits]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK018 Is it stated that frames are drawn by code with no image assets? [Spec §FR-R04F02-006]
- [x] CHK019 Do the requirements keep the one purchase, no advertising, no accounts and no data collection unaffected?
  [Spec §Overrides; Constitution XII]

## Testing and evidence
- [x] CHK020 Are the evidence types named: exact command exits (run-checks), probe hashes, frames in the result bundle,
  the pin record as source hash, and device samples only later? [Spec §FR-R04F02-006, Exit gates; Overrides]
- [x] CHK021 Are the invalid-table cases and the altered pin cases specified with counts? [Spec §SC-R04F02-002, 006]
- [x] CHK022 Is it stated that simulator values are not device values, and that the simulator runs are held by the
  owner's Developer Tools step rather than claimed? [Spec §Edge Cases; Clarifications Q5]

## Scenarios and edge cases
- [x] CHK023 Is context loss during a probe defined? [Spec §Edge Cases]
- [x] CHK024 Is the unavailable-feature path defined (report, no frame)? [Spec §FR-R04F02-007, SC-R04F02-004]
- [x] CHK025 Is the duplicate-rejection condition stated? [Spec §Rejection as a duplicate]

## Notes
- Correction made during evaluation: CHK007 (Proposed files gained the generator and the pin-check option).
- `/speckit-implement` reads these markers and does not change them.
