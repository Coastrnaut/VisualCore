# Requirements Quality Checklist: R03-G07-03 — Bessel Fountain compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G07-03. Areas: completeness, clarity, determinism, uniqueness and
fairness, teaching order, persistence, limits, reuse, licensing, originality, paid content, privacy, no-ads, and
testing and evidence.
**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-06
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-R03G0703-001]
- [x] CHK002 Is every band's shape given with numbers (rings, slots, adjustable, full and mode counts, fixed, limit,
  pump rule, crowns and half-widths, lids, moves, slack)? [Spec §Band shapes; second pass 1; FR-R03G0703-003]
- [x] CHK003 Are the probe's measured figures recorded, with the narrowing order fixed in advance and the outcome
  (no narrowing, two twin-exclusion rules) stated? [Clarification 2 fallback; research D6]
- [x] CHK004 Is every rejection reason named, with one reason per failing check, including `untaught` and the witness
  target check? [Spec §Edge Cases; data model; contract §Compiler]
- [x] CHK005 Is the treatment of an authored level outside its band's move range stated? [Spec §Edge Cases]
- [x] CHK006 Are the draws of the generator ordered and bounded (kinds, modes, target terms, pump, crowns, lids, at
  most 64 start draws) so every value lies inside the R03-G07-01 ranges? [Research D2; second pass 1, 2]
- [x] CHK007 Is the uniqueness repair defined with its competitor, its ring, its half-width and why the target survives
  it? [Clarification 2; second pass 1; research D3]
- [x] CHK008 Is the acceptance order written out, one check per rejection reason? [Contract §Compiler; plan
  §Architecture]

## Clarity
- [x] CHK009 Is "unique" defined exactly (one raising setting within the pump over the whole adjustable space, proven
  by a certificate)? [FR-R03G0703-006]
- [x] CHK010 Is "uses an idea" defined for each idea tag with one condition each? [Spec §Ideas; contract]
- [x] CHK011 Is "moves" defined (the witness's step count) and the budget derived from it (steps + slack ≤ 60)? [Spec
  §Band shapes]
- [x] CHK012 Is the geometry key defined exactly (the slot sort order, the fields included and excluded), and is the
  absence of other symmetries argued? [Clarification 4; contract §Geometry key]
- [x] CHK013 Are the digest's line format and the target's text form defined exactly? [Clarification 4; research D4]
- [x] CHK014 Is the brute force's limit a number tied to an existing rule (4,096 settings, the judgement digest's
  limit)? [FR-R03G0703-006; research D9]
- [x] CHK015 Are the profile twins that no crown can separate named, with a rule that keeps the generator from
  drawing them? [Corrected 2026-12-06 at checklist: clarification 2 now states the twin exclusion of research D2 step
  2; the band arithmetic's largest space corrected from 8,575 to 1,372 settings to match it]

## Determinism and fairness
- [x] CHK016 Is compilation stated as a pure function of the manifest and authored levels, with no clock, system
  random source or file input? [FR-R03G0703-002]
- [x] CHK017 Is each band's move range reachable by its slots and limits and within the budget limit? [Spec §Band
  shapes arithmetic; research D6 step histograms]
- [x] CHK018 Is difficulty growth measurable (non-decreasing steps within a band, strictly rising band medians)?
  [SC-R03G0703-006]
- [x] CHK019 Is every idea a band's shape can produce introduced by that band or earlier (no lid before band 2, no
  trough or binding pump before band 4, no wide basin before band 5)? [Spec §Ideas; band table; second pass 5]

## Teaching order
- [x] CHK020 Are the 10 authored levels, their positions, idea tags and note length stated? [FR-R03G0703-008;
  clarification 3; research D7]
- [x] CHK021 Is the order of the generated levels within a band defined, with a tie-break? [Clarification 4]

## Persistence and limits
- [x] CHK022 Is the stored resource's schema, key set, encoding and refusal on a mismatch defined? [Clarification 1;
  research D5; contract §FountainCurriculum]
- [x] CHK023 Is the fallback when a band cannot be filled defined (no partial catalog, the stored resource kept)?
  [Clarification 4; FR-R03G0703-009]
- [x] CHK024 Are the work budget, certificate limit, attempt limit, repair rounds and resource size bounded with
  numbers? [Spec §Limits; plan §Fail-closed]
- [x] CHK025 Are invalid manifests and authored levels refused with a typed error naming the first bad value, with the
  check order stated? [FR-R03G0703-012; contract §Manifest checks]

## Reuse
- [x] CHK026 Is the lifted band assembly named exactly, with its order and refusals equal to the copies it replaces,
  and its adopters (and the one game that keeps its own) listed? [Clarification 5; second pass 3; contract; research
  D1]
- [x] CHK027 Is byte-identity of the five earlier stored curricula and digests a stated, measurable requirement?
  [FR-R03G0703-012; SC-R03G0703-008]
- [x] CHK028 Is it stated that the R03-G07-01/02 code keeps its behaviour and new game code goes into new files?
  [FR-R03G0703-012; plan §Summary]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK029 Are the levels code-generated or authored as code, with no external or generated art, data or service?
  [Spec §Product meaning; constitution IV]
- [x] CHK030 Is entitlement left to the shared purchase controller, with nothing in this feature touching it? [Spec
  §Canonical overrides]
- [x] CHK031 Is the feature free of advertising, tracking, accounts and network use (pure logic, offline)? [Plan
  §Constitution Check]

## Testing and evidence
- [x] CHK032 Does every success criterion carry a count or a pinned value? [SC-R03G0703-001 … 008]
- [x] CHK033 Are the evidence types named: run-check exits, certificate re-check (independent replay proof), brute
  force and certify, byte equality with the stored resource, a pinned digest on 3 platforms (host and two simulator
  runs), the earlier games' unchanged resources, the probe's printed figures? Final render screenshots, GLSL
  portability, accessibility and signed device samples are out of scope (no frames, no UI, no device items; owned by
  R03-G07-04 … 10). [Plan §Tests; spec §Procedural art acceptance]

## Consistency
- [x] CHK034 Do the spec, contract and data model agree on names, reasons and the reason codes `r3-g07.curriculum`
  and `vc.curriculum.*`? [Contract; data model]
- [x] CHK035 Do the spec's band table, the probe's shapes and the contract's shape ranges agree? [Spec §Band shapes;
  research D6; contract §FountainBandShape]

## Notes
- `/speckit-implement` reads these markers and does not change them.
- Gap fixed while evaluating (2026-12-06): the twin exclusion and the largest space (CHK015), corrected in the spec's
  clarification 2 and band arithmetic.
