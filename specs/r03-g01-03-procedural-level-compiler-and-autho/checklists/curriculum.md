# Requirements Quality Checklist: R03-G01-03 — Harmonic Helix compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G01-03. Areas: completeness, clarity, determinism, uniqueness and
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
- [x] CHK002 Is every band's shape given with numbers (spirals, dials, steps, rings, volumes, spin, moves, slack)?
  [Clarification 4; research D3]
- [x] CHK003 Is every rejection reason named? [Spec §Edge Cases; corrected 2026-12-03: `noCandidate`,
  `invalidLevel`, `targetFails`, `outOfBand`, `unverified` added]
- [x] CHK004 Is the treatment of an authored level outside its band's move range stated? [Spec §Edge Cases;
  corrected 2026-12-03]

## Clarity
- [x] CHK005 Is "unique" defined exactly (one solving setting at the minimal move count) with its per-spiral check?
  [Clarification 2; FR-006]
- [x] CHK006 Is "uses a feature" defined for each idea tag? [FR-008; corrected 2026-12-03]
- [x] CHK007 Are the digest lines and the geometry key exactly specified? [Clarification 5; FR-010]
- [x] CHK008 Is the level ordering within a band stated with its tie-break? [Clarification 5]

## Determinism and persistence
- [x] CHK009 Are all inputs to compilation listed, and are the clock and system randomness excluded? [FR-002]
- [x] CHK010 Is the stored resource versioned, and is the refusal of another schema or digest stated? [Clarification
  1; FR-010]
- [x] CHK011 Is drift between the resource and the compiler ruled out by a stated byte-equality requirement?
  [Clarification 1]

## Uniqueness and fairness
- [x] CHK012 Are solvability, budget, contrast and witness replay required for every level? [FR-005]
- [x] CHK013 Is the difficulty progression measurable (non-decreasing moves within a band, rising medians)?
  [SC-006]
- [x] CHK014 Are duplicates defined both by fingerprint and by geometry? [FR-007]

## Failure handling and limits
- [x] CHK015 Is the failure of an unfillable band specified with its report, and partial catalogs ruled out?
  [FR-009; User Story 5]
- [x] CHK016 Are attempts, solver work and resource size bounded with numbers? [Spec §Limits; plan Technical
  Context]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK017 Are the recipes and generator original, offline, free of external data, ads and purchase code? [Plan
  §Constitution]

## Testing and evidence
- [x] CHK018 Does every success criterion carry a count or a pinned value? [SC-001 … 008]
- [x] CHK019 Are the evidence types named: run-check exits, brute force, byte equality, a pinned digest on 3
  platforms, the measured compile time? No frames, no device items. [Plan §Tests]

## Consistency
- [x] CHK020 Do the spec, contract and data model agree on names, reasons and the reason code? [Contract;
  data-model]
- [x] CHK021 Is the reuse of R03-F07 and R03-G01-02 traced, with the only change to earlier code named? [Spec
  §Canonical overrides; FR-012]

## Notes
- `/speckit-implement` reads these markers and does not change them.
