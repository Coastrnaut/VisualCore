# Requirements Quality Checklist: R03-G04-03 — Harmonic Archipelago compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G04-03. Areas: completeness, clarity, determinism, uniqueness and
fairness, teaching order, persistence, limits, reuse, licensing, originality, paid content, privacy, no-ads, and
testing and evidence.
**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-04
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-R03G0403-001]
- [x] CHK002 Is every band's shape given with numbers (islands, tuned islands with mode and step counts, stones per
  bridge, volumes, clearance, overtone bridges, drift, segments, tunes, slack)? [Clarification 2; FR-R03G0403-003]
- [x] CHK003 Is every rejection reason named, with one reason per failing check? [Spec §Edge Cases; data model; plan
  §Architecture]
- [x] CHK004 Is the treatment of an authored level outside its band's tune range stated? [Spec §Edge Cases]
- [x] CHK005 Is every band's tune range reachable from its shape (the largest tune distance stated)? [Clarification 2]
- [x] CHK006 Is every setting count within the certificate limit, with the numbers given? [Clarification 2]
- [x] CHK007 Are anchor, amplitude, phase and coordinate draws bounded so that every generated value lies inside the
  level ranges of R03-G04-01? [Research D2; corrected 2026-12-04: lattice cells limited to −3 … 3 so anchors stay
  within the 200,000 anchor plane]

## Clarity
- [x] CHK008 Is "unique" defined exactly (a solving count of 1 over the whole space, proven by a certificate)?
  [FR-R03G0403-006]
- [x] CHK009 Is "uses an idea" defined for each idea tag with one condition each? [Clarification 3; data model]
- [x] CHK010 Are the digest lines and the geometry key exactly specified? [Clarification 4; FR-R03G0403-010]
- [x] CHK011 Is the level ordering within a band stated with its tie-break, and are the ids fixed? [Clarification 4]
- [x] CHK012 Is the mirror-tie rule for phase offsets stated as a number (residue 1,024 … 7,168 modulo 8,192 for 4
  steps)? [Clarification 2; research D2]

## Determinism and persistence
- [x] CHK013 Are all inputs to compilation listed, and are the clock, system randomness and file input excluded?
  [FR-R03G0403-002]
- [x] CHK014 Are the per-level and per-attempt seed derivations stated (the shared filler's)? [Clarification 5;
  research §0]
- [x] CHK015 Is the stored resource versioned, and is the refusal of another schema or digest stated? [Clarification
  1; FR-R03G0403-010]
- [x] CHK016 Is drift between the resource and the compiler ruled out by a byte-equality requirement that fits the
  short-test rule (one band per test case)? [Clarification 1; research D6]

## Uniqueness and fairness
- [x] CHK017 Are solvability over all 7 membrane ticks, tune range, budget, contrast and witness replay required for
  every level? [FR-R03G0403-004, 005; counterexample 2]
- [x] CHK018 Is the independent confirmation of uniqueness scoped to what the short-test rule allows (bands 1–4, at
  most 4,096 settings), with the certificate re-check on all 100? [FR-R03G0403-006; SC-R03G0403-002]
- [x] CHK019 Is the uniqueness repair bounded (at most 3 rounds, within the 6-per-bridge, 24-stone and 16-volume
  limits)? [Spec §Edge Cases; research D3]
- [x] CHK020 Is the difficulty progression measurable (non-decreasing tunes within a band, strictly rising medians)?
  [SC-R03G0403-006]
- [x] CHK021 Are duplicates defined both by fingerprint and by geometry key, across bands? [FR-R03G0403-007;
  contract]

## Failure handling and limits
- [x] CHK022 Is the failure of an unfillable band specified with its report, and partial catalogs ruled out?
  [FR-R03G0403-009; clarification 4 fallback path]
- [x] CHK023 Are attempts, solver work, repairs, start and volume draws, setting counts and resource size bounded
  with numbers? [Spec §Limits; plan §Fail-closed paths]
- [x] CHK024 Is the band-5 test-time risk measured before tuning, with a stated fallback? [Plan §Pre-mortem;
  research D6]

## Reuse
- [x] CHK025 Is the shared text's scope stated (five game-free helpers), with the three earlier games' byte-identical
  adoption as its proof and the band filler reused unchanged? [Clarification 5; FR-R03G0403-012]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK026 Are the recipes and generator original, offline, free of external data, ads and purchase code? [Plan
  §Constitution Check]

## UX, accessibility and GLSL portability
- [x] CHK027 Is it stated that this feature has no UI, no accessibility surface and no shader, and which later
  feature owns them (R03-G04-04 and later)? [Spec §Replay, invalid actions, UI and limits; procedural art acceptance]

## Testing and evidence
- [x] CHK028 Does every success criterion carry a count or a pinned value? [SC-R03G0403-001 … 008]
- [x] CHK029 Are the evidence types named: run-check exits, certificate re-check (independent replay proof), brute
  force and certify, byte equality with the source resource, a pinned digest on 3 platforms (host and two simulator
  runs), the earlier games' unchanged resources? Final render screenshots and signed device samples are out of scope
  (no frames, no device items). [Plan §Tests]

## Consistency
- [x] CHK030 Do the spec, contract and data model agree on names, reasons and the reason codes `r3-g04.curriculum`
  and `vc.curriculum.*`? [Contract; data model]
- [x] CHK031 Is the reuse of R03-F07, R03-G04-01/02, the shared filler and the stored JSON value traced, with the only
  changes to earlier code named (the three curricula's forwards)? [FR-R03G0403-012; plan §Project Structure]

## Notes
- `/speckit-implement` reads these markers and does not change them.
