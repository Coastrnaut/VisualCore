# Requirements Quality Checklist: R03-G02-03 — Ripple Clockwork compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G02-03. Areas: completeness, clarity, determinism, uniqueness and
fairness, teaching order, persistence, limits, licensing, originality, paid content, privacy, no-ads, and testing and
evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-001]
- [x] CHK002 Is every band's shape given with numbers (gears, dials and steps, selectors and ratio choices, nodes,
  volumes, moves, slack)? [Clarification 4; research D3]
- [x] CHK003 Is every rejection reason named? [Spec §Edge Cases; data model]
- [x] CHK004 Is the treatment of an authored level outside its band's move range stated? [Spec §Edge Cases]
- [x] CHK005 Is every band's move range reachable from its shape (the largest possible cost stated)? [Clarification 4]

## Clarity
- [x] CHK006 Is "unique" defined exactly (one solving setting at the minimal move cost over the whole product)?
  [Clarification 2; FR-006]
- [x] CHK007 Is "uses a feature" defined for each idea tag? [Clarification 4; FR-008]
- [x] CHK008 Are the digest lines, including an empty selector list, and the geometry key exactly specified?
  [Clarification 5; FR-010]
- [x] CHK009 Is the level ordering within a band stated with its tie-break? [Clarification 5]

## Determinism and persistence
- [x] CHK010 Are all inputs to compilation listed, and are the clock and system randomness excluded? [FR-002]
- [x] CHK011 Is the stored resource versioned, and is the refusal of another schema or digest stated? [Clarification
  1; FR-010]
- [x] CHK012 Is drift between the resource and the compiler ruled out by a stated byte-equality requirement that fits
  the short-test rule? [Clarification 1, 5 (one band per test case)]

## Uniqueness and fairness
- [x] CHK013 Are solvability, budget, contrast and witness replay required for every level? [FR-005]
- [x] CHK014 Is the independent confirmation of uniqueness scoped to what the short-test rule allows, with the
  measurement that bounds it? [Clarification 2; SC-002; corrected 2026-12-03 in planning: certify and brute force on
  the 24 levels with at most 256 settings, not all 100]
- [x] CHK015 Is the difficulty progression measurable (non-decreasing moves within a band, rising medians)? [SC-006]
- [x] CHK016 Are duplicates defined both by fingerprint and by geometry? [FR-007]

## Failure handling and limits
- [x] CHK017 Is the failure of an unfillable band specified with its report, and partial catalogs ruled out?
  [FR-009; User Story 5]
- [x] CHK018 Are attempts, solver work, setting counts and resource size bounded with numbers? [Spec §Limits;
  clarification 4, 5]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK019 Are the recipes and generator original, offline, free of external data, ads and purchase code? [Plan
  §Constitution]

## Testing and evidence
- [x] CHK020 Does every success criterion carry a count or a pinned value? [SC-001 … 008]
- [x] CHK021 Are the evidence types named: run-check exits, minimal count, brute force and certify, byte equality, a
  pinned digest on 3 platforms, the measured compile time? No frames, no device items. [Plan §Tests]

## Consistency
- [x] CHK022 Do the spec, contract and data model agree on names, reasons and the reason code `r3-g02.curriculum`?
  [Contract; data model]
- [x] CHK023 Is the reuse of R03-F07 and R03-G02-02 traced, with the only change to earlier code named? [Spec
  §Canonical overrides; FR-012]

## Notes
- `/speckit-implement` reads these markers and does not change them.
