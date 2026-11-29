# Requirements Quality Checklist: R02-G24-02 level generator and solver witness

**Purpose**: Unit tests for the requirements of feature 532 (generator, band profiles, solver, minimality proof,
difficulty, witness, digest, progression, test split)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 522's checklist; every item
but CHK006 passed at first reading; it was fixed in the spec the same day.

## Kernel use

- [x] CHK001 Is it stated that no kernel extension is needed and why the move space is bounded (pieces and planes of
  the cleavage set)? [Completeness, Spec §Canonical overrides]
- [x] CHK002 Is it stated that split orders are distinct plans and lifts a set? [Consistency, Spec §Edge Cases;
  Clarifications Q3]

## Generator

- [x] CHK003 Is the candidate draw order fixed and every drawn value's range given by band? [Clarity, Spec
  §Clarifications Q1–Q2]
- [x] CHK004 Are the skip reasons and the candidate bound with its refusal defined? [Completeness, Spec §Clarifications
  Q2; Edge Cases]
- [x] CHK005 Are the targets, other nodes, seams and critical parts defined from the winning plan, so the plan wins?
  [Clarity, Spec §Clarifications Q1]
- [x] CHK006 Is it defined what happens when fewer cells qualify as targets or other nodes than the band's count, or no
  seam pair exists? [Edge Case, Spec §Clarifications Q1] (fixed 2026-11-29)
- [x] CHK007 Is "genuinely different from adjacent seeds" made measurable (fingerprint and rock)? [Measurability, Spec
  §FR-R02G2402-007]

## Solver and proof

- [x] CHK008 Are the search order, loss, reachability rule, depth bound and work bound defined? [Clarity, Spec
  §Clarifications Q3]
- [x] CHK009 Is the minimality proof defined as the per-depth counts with none winning, and its independent check
  described? [Measurability, Spec §SC-R02G2402-002; Clarifications Q5]
- [x] CHK010 Is it stated that every plan is replayed through the play? [Completeness, Spec §FR-R02G2402-002]

## Difficulty, witness and catalog

- [x] CHK011 Are the difficulty fields and the progression rule stated? [Completeness, Spec §Clarifications Q4]
- [x] CHK012 Is the witness layout (fields, digests, commit report, counterexample) and its refusals defined, including
  chunks that no longer match their seeds? [Completeness, Spec §Clarifications Q5]
- [x] CHK013 Is the truth metric (reachable exposed seam count and stable chunk adjacency) mapped to witness fields?
  [Traceability, Spec §FR-R02G2402-004]
- [x] CHK014 Is the catalog digest's input and pinning stated? [Clarity, Spec §Clarifications Q5]

## Tests and scope

- [x] CHK015 Is the certification split and its time budget stated without a CI wall-clock assertion? [Measurability,
  Spec §Clarifications Q5]
- [x] CHK016 Are INV-06 and INV-12 given named tests? [Traceability, Spec §FR-R02G2402-008]
- [x] CHK017 Are the manifest's required concepts and excluded phrases mapped to rules? [Coverage, Spec §Assumptions]
- [x] CHK018 Are excluded items listed and is the absence of device items stated? [Completeness, Spec §Excluded scope]

## Notes

- `/speckit-implement` reads these markers and does not change them.
