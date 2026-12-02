# Requirements Quality Checklist: R03-F07 — Round 3 generation and proofs

**Purpose**: Unit tests for the requirements of R03-F07, covering completeness, clarity, accessibility, portability,
determinism, memory, performance, licensing, originality, paid content, privacy, no-ads, testing and evidence.
**Created**: 2026-12-02
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-02
under the owner's standing delegation. A failed item was corrected in the specification or plan first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md
and its run-check record.

## Completeness
- [x] CHK001 Are all five pieces named with their inputs and outputs? The pieces are the pipeline, the witness, the
  alteration proof, the progression proof and visual variety. [Spec §FR-R03F07-001…008; contract]
- [x] CHK002 Are the rejection reasons listed so that generation reports are comparable? [research D2; contract]
- [x] CHK003 Does the witness carry everything needed to re-certify a level without the game's generator?
  [research D3, corrected 2026-12-02: the level's canonical JSON was added to the witness fields]
- [x] CHK004 Are the four families' state models mapped to discrete states? [Spec §Overrides, Assumptions]

## Clarity
- [x] CHK005 Is "broken" defined exactly, as a different verdict or a different shortest length? [Clarifications Q3;
  FR-R03F07-006]
- [x] CHK006 Is the band comparison exact (integer cross products) and the "rising" condition stated? [Clarifications
  Q4; FR-R03F07-007]
- [x] CHK007 Is the palette rule deterministic and fully specified? [Clarifications Q5]
- [x] CHK008 Is the witness file format canonical (sorted keys, LF, trailing newline, name pattern)? [Clarifications
  Q2; contract]

## Accessibility and UX
- [x] CHK009 Is it stated that variety never carries game information, and that colour-independent clues stay with
  R03-F08? [Spec §Edge Cases]

## Portability
- [x] CHK010 Is it stated that nothing renders and no GPU is involved (pure CPU, the same on host and simulators)?
  [Plan Constitution I; Spec §Replay]

## Determinism and replay
- [x] CHK011 Are all random sources seeded by a named derivation per level and per attempt, with no wall-clock input?
  [research D2; Spec §Replay]
- [x] CHK012 Is cross-platform replay proven by a pinned digest on the host and both simulators? [Spec §SC-R03F07-001;
  plan §Tests]

## Edge cases
- [x] CHK013 Are these cases addressed: unproven candidates, duplicates, malformed witnesses, alterations that do not
  apply, an exhausted level, and invalid variety ranges? [Spec §Edge Cases; contract errors]

## Memory and performance
- [x] CHK014 Are the limits stated? They are 1,000 levels, 10,000 attempts and a node budget per level, plus the 10 s
  reference measurement (not asserted). [Spec §Limits; plan §Memory budget]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK015 Is it stated that witness files hold no personal data and that nothing touches purchase, ads or network?
  [Plan Constitution VIII, XII]

## Testing and evidence
- [x] CHK016 Does every success criterion carry a count? [Spec §SC-R03F07-001…008]
- [x] CHK017 Are the evidence types named? They are run-check exits, re-certification (an independent check of each
  witness), the pinned digest on three platforms (replay proof), and the source hashes of the levels. There are no
  frames, by assumption, and no device items. [Plan §Tests; Spec §Assumptions]

## Consistency
- [x] CHK018 Do the spec, contract and data model agree on names, limits and reason codes? [Contract; data-model]
- [x] CHK019 Is the new package edge justified and free of cycles? [Plan §Complexity Tracking; research D1]
- [x] CHK020 Are the existing R02-F23/F24 types required to keep their behaviour? [Spec §FR-R03F07-010]

## Notes
- `/speckit-implement` reads these markers and does not change them.
