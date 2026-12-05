# Requirements Quality Checklist: R03-G05-03 — Color Alchemy Spires compiler and curriculum

**Purpose**: Unit tests for the requirements of R03-G05-03. Areas: completeness, clarity, determinism, uniqueness and
fairness, teaching order, persistence, limits, reuse, licensing, originality, paid content, privacy, no-ads, and
testing and evidence.
**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-04
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are the level count, band count and per-band count all stated? [Spec §FR-R03G0503-001]
- [x] CHK002 Is every band's shape given with numbers (board, heights, kinds, beams and their axes, rocks, fixed
  spires, spare per kind, moves, slack)? [Spec §Band shapes; FR-R03G0503-003]
- [x] CHK003 Is the narrowing of the drafted shapes recorded with the measured figures that justify it, and is the
  narrowing order fixed in advance? [Clarification 2; research D6]
- [x] CHK004 Is every rejection reason named, with one reason per failing check, including `untaught`? [Spec §Edge
  Cases; data model; contract §Compiler]
- [x] CHK005 Is the treatment of an authored level outside its band's move range stated? [Spec §Edge Cases]
- [x] CHK006 Are the draws of the generator ordered and bounded (stack draws, start draws, beam count, tray counts
  at most 9) so every generated value lies inside the R03-G05-01 ranges? [Research D2]
- [x] CHK007 Is each uniqueness repair step defined with the condition under which it applies and why the target
  survives it? [Research D3]
- [x] CHK008 Is the acceptance order written out, one check per rejection reason? [Contract §Compiler; plan
  §Architecture]

## Clarity
- [x] CHK009 Is "unique" defined exactly (a solving count of 1 over the whole space, proven by a certificate)?
  [FR-R03G0503-006]
- [x] CHK010 Is "uses an idea" defined for each idea tag with one condition each? [Spec §Ideas; data model]
- [x] CHK011 Is "moves" defined (the witness's move distance, lifts plus places) and the budget derived from it?
  [Spec §Band shapes]
- [x] CHK012 Is the geometry key defined byte-exactly, and is its existence argued for every catalog level?
  [Clarification 4]
- [x] CHK013 Are the digest's line format and the target's text form defined exactly? [Clarification 4; research D4]
- [x] CHK014 Is "the brute force's limit" stated as a number tied to an existing rule (4,096 boards, the judgement
  digest's limit)? [FR-R03G0503-006; research D9]

## Determinism and fairness
- [x] CHK015 Is compilation stated as a pure function of the manifest and authored levels, with no clock, system
  random source or file input? [FR-R03G0503-002]
- [x] CHK016 Is the move range of each band reachable by the start draws and within the level budget limit
  (moves + slack ≤ 50)? [Spec §Band shapes; research D2.6]
- [x] CHK017 Is difficulty growth measurable (non-decreasing moves within a band, strictly rising band medians)?
  [SC-R03G0503-006]
- [x] CHK018 Can a generated level use an idea before its band? Is every idea a band's shape can produce introduced by
  that band or earlier? [Spec §Ideas; corrected 2026-12-04: band 1 has no rock and row beams only, `deepStack` moved
  to band 4 and band 5 introduces `wideBoard`, so no producible idea is untaught]

## Teaching order
- [x] CHK019 Are the 10 authored levels, their positions, idea tags and note length stated? [FR-R03G0503-008;
  clarification 3]
- [x] CHK020 Is the order of the generated levels within a band defined, with a tie-break? [Clarification 4]

## Persistence and limits
- [x] CHK021 Is the stored resource's schema, key set, encoding and refusal on a mismatch defined? [Clarification 1;
  research D5]
- [x] CHK022 Is the fallback when a band cannot be filled defined (no partial catalog, the stored resource kept)?
  [Clarification 4; FR-R03G0503-009]
- [x] CHK023 Are the work budget, certificate limit, attempt limit, repair rounds and resource size bounded with
  numbers? [Spec §Limits; plan §Fail-closed]
- [x] CHK024 Are invalid manifests and authored levels refused with a typed error naming the first bad value, with the
  check order stated? [FR-R03G0503-012; contract §Manifest checks]

## Reuse
- [x] CHK025 Are the lifted helpers named exactly, with their behaviour equal to the copies they replace, and their
  adopters listed? [Clarification 5; contract §VisualCoreSimulation; research D1]
- [x] CHK026 Is byte-identity of the four earlier stored curricula and digests a stated, measurable requirement?
  [FR-R03G0503-012; SC-R03G0503-008]
- [x] CHK027 Is it stated that the R03-G05-01/02 code keeps its behaviour and new game code goes into new files?
  [FR-R03G0503-012; plan §Summary]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK028 Are the levels code-generated or authored as code, with no external or generated art, data or service?
  [Spec §Product meaning; constitution IV]
- [x] CHK029 Is entitlement left to the shared purchase controller, with nothing in this feature touching it?
  [Spec §Canonical overrides]
- [x] CHK030 Is the feature free of advertising, tracking, accounts and network use (pure logic, offline)? [Spec
  §Canonical overrides; plan §Constitution Check]

## Testing and evidence
- [x] CHK031 Does every success criterion carry a count or a pinned value? [SC-R03G0503-001 … 008]
- [x] CHK032 Are the evidence types named: run-check exits, certificate re-check (independent replay proof), brute
  force and certify, byte equality with the source resource, a pinned digest on 3 platforms (host and two simulator
  runs), the earlier games' unchanged resources, the probe's printed figures? Final render screenshots and signed
  device samples are out of scope (no frames, no device items). [Plan §Tests; spec §Procedural art acceptance]

## Consistency
- [x] CHK033 Do the spec, contract and data model agree on names, reasons and the reason codes `r3-g05.curriculum`
  and `vc.curriculum.*`? [Contract; data model]
- [x] CHK034 Do the spec's band table, the clarification's tray rule and the probe's kept shapes agree (spare 1 in
  bands 1–2, 0–1 in bands 3–4, 0 in band 5)? [Clarification 2; spec §Band shapes; research D6]

## Notes
- `/speckit-implement` reads these markers and does not change them.
- Gaps fixed while evaluating (2026-12-04): the idea plan (CHK018), the `untaught` rejection (CHK004) and the band-1
  shape (no rock, row beams only).
