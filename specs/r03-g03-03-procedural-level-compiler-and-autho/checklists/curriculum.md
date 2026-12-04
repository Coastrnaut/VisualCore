# Requirements Quality Checklist: R03-G03-03 — Prism Symphony compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G03-03. Areas: completeness, clarity, determinism, uniqueness and
fairness, teaching order, persistence, limits, reuse, licensing, originality, paid content, privacy, no-ads, and
testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-001]
- [x] CHK002 Is every band's shape given with numbers (adjustable prisms and list lengths, fixed and shared prisms,
  junctions, chord kinds, fixed roots, listed pairs, turns, slack)? [Clarification 2; FR-003]
- [x] CHK003 Is every rejection reason named, with one reason per failing check? [Spec §Edge Cases; data model;
  corrected 2026-12-03: an over-budget candidate is `overBudget`, not `outOfBand`, as in the plan's check order]
- [x] CHK004 Is the treatment of an authored level outside its band's turn range stated? [Spec §Edge Cases]
- [x] CHK005 Is every band's turn range reachable from its shape (the largest fewest-turn distance stated)?
  [Clarification 2]
- [x] CHK006 Is every setting count within the certificate limit, with the numbers given? [Clarification 2]

## Clarity
- [x] CHK007 Is "unique" defined exactly (a solving count of 1 over the whole space, proven by a certificate)?
  [FR-006]
- [x] CHK008 Is "uses an idea" defined for each idea tag without an ambiguous conjunction? [Clarification 3; FR-008;
  corrected 2026-12-03: `twoChords` and `fixedRoot` read "or", matching the data model]
- [x] CHK009 Are the digest lines and the geometry key exactly specified? [Clarification 4; FR-010]
- [x] CHK010 Is the level ordering within a band stated with its tie-break, and are the ids fixed? [Clarification 4]
- [x] CHK011 Is the input schema's root field a count, consistent with the band table? [Spec §Input schema; corrected
  2026-12-03: "fixed-root share" became "fixed-root count"]

## Determinism and persistence
- [x] CHK012 Are all inputs to compilation listed, and are the clock, system randomness and file input excluded?
  [FR-002]
- [x] CHK013 Are the per-level and per-attempt seed derivations stated exactly? [Clarification 5; research D1]
- [x] CHK014 Is the stored resource versioned, and is the refusal of another schema or digest stated? [Clarification
  1; FR-010]
- [x] CHK015 Is drift between the resource and the compiler ruled out by a byte-equality requirement that fits the
  short-test rule (one band per test case)? [Clarification 1; research D6]

## Uniqueness and fairness
- [x] CHK016 Are solvability, turn range, budget, contrast and witness replay required for every level? [FR-005]
- [x] CHK017 Is the independent confirmation of uniqueness scoped to what the short-test rule allows (bands 1–4, at
  most 4,096 settings), with the certificate re-check on all 100? [FR-006; SC-002]
- [x] CHK018 Is the uniqueness repair bounded (at most 3 additions, only within the shape's pair and root ranges)?
  [Spec §Edge Cases; research D3]
- [x] CHK019 Is the difficulty progression measurable (non-decreasing turns within a band, strictly rising medians)?
  [SC-006]
- [x] CHK020 Are duplicates defined both by fingerprint and by geometry key, across bands? [FR-007; contract]

## Failure handling and limits
- [x] CHK021 Is the failure of an unfillable band specified with its report, and partial catalogs ruled out?
  [FR-009; Clarification 4 fallback path]
- [x] CHK022 Are attempts, solver work, repairs, setting counts and resource size bounded with numbers? [Spec §Limits;
  plan §Fail-closed paths]

## Reuse
- [x] CHK023 Is the shared filler's scope stated (game-free loop only), with Ripple's byte-identical adoption as its
  proof and Helix's exclusion justified? [Clarification 5; FR-012]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK024 Are the recipes and generator original, offline, free of external data, ads and purchase code? [Plan
  §Constitution Check]

## Testing and evidence
- [x] CHK025 Does every success criterion carry a count or a pinned value? [SC-001 … 008]
- [x] CHK026 Are the evidence types named: run-check exits, certificate re-check, brute force and certify, byte
  equality, a pinned digest on 3 platforms, Ripple's unchanged resource? No frames, no device items. [Plan §Tests]

## Consistency
- [x] CHK027 Do the spec, contract and data model agree on names, reasons and the reason codes `r3-g03.curriculum`
  and `vc.curriculum.*`? [Contract; data model]
- [x] CHK028 Is the reuse of R03-F07, R03-G03-01/02 and the shared filler traced, with the only change to earlier code
  named (Ripple's compiler)? [FR-012; plan §Project Structure]

## Notes
- `/speckit-implement` reads these markers and does not change them.
