# Requirements Quality Checklist: R02-G23-01 playable rule kernel

**Purpose**: Unit tests for the requirements of feature 521 (grid, routing, tie-breaks, pits, erosion and deposition,
the ledger, judge order, actions, stored form, words, simulator proof, future D1/D2/D3 evidence)
**Created**: 2026-11-28
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-28, following feature 511's checklist; every item
but CHK006, CHK011 and CHK016 passed at first reading; those three were fixed in the spec the same day.

## Player impact

- [x] CHK001 Are the player's goal (the canyon's drainage and depths on target within tolerances) and the four failure
  reasons stated in words a player understands? [Clarity, Spec §User Stories 1–2]
- [x] CHK002 Is it stated that a failed run can be undone and the land reshaped? [Completeness, Spec §US2/AC2]

## Grid and routing

- [x] CHK003 Are the grid size, cell naming, neighbour numbering and height range defined exactly? [Clarity, Spec
  §Clarifications Q1]
- [x] CHK004 Is the drain rule (greatest strict drop, ties to the lower direction, outlets, pits) defined? [Clarity,
  Spec §Clarifications Q2; FR-R02G2301-003]
- [x] CHK005 Is the processing order defined so every donor precedes its receiver? [Consistency, Spec §Clarifications
  Q2; Research R3–R4]
- [x] CHK006 Do the edge cases agree with the clarification that flat ground is a pit, not a tie-break? [Consistency,
  Spec §Edge Cases] (fixed 2026-11-28)

## Erosion, deposition and the ledger

- [x] CHK007 Are capacity, rate, cut limit, deposition and the pit rule given as whole-number formulas with ranges?
  [Clarity, Spec §Clarifications Q3]
- [x] CHK008 Is it stated that the epoch's changes apply together at its end? [Clarity, Spec §FR-R02G2301-004]
- [x] CHK009 Is the material ledger defined term by term and required to be exact after every edit and epoch?
  [Measurability, Spec §FR-R02G2301-005; SC-R02G2301-003]
- [x] CHK010 Are the numeric bounds (flow, erosion, ledger total) derived and stated? [Measurability, Plan §Numbers]
- [x] CHK011 Is it defined what happens to deposits above the ceiling and to cuts below the receiver? [Edge Case, Spec
  §Edge Cases] (fixed 2026-11-28)

## Judge order and tolerances

- [x] CHK012 Is the order flood (after routing) → ridge (after the epoch) → drainage → depth unambiguous, with the
  first-cell rule for each? [Clarity, Spec §Clarifications Q5]
- [x] CHK013 Are the tolerances' ranges and the boundaries (exactly at, one beyond) specified? [Edge Case, Spec §Edge
  Cases; SC-R02G2301-004]
- [x] CHK014 Is it stated on which heights the drainage is judged (the final heights)? [Clarity, Research R10]

## Actions and play

- [x] CHK015 Are the five arrangement actions, their cells, limits and refusal codes defined? [Completeness, Spec
  §Clarifications Q4]
- [x] CHK016 Does the assumptions' description of the spillway match the action (a two-unit cut on any editable cell)?
  [Consistency, Spec §Assumptions] (fixed 2026-11-28)
- [x] CHK017 Is the validation order (.stage, .stale, .action, .budget) stated? [Clarity, Data model §Validation]
- [x] CHK018 Are the stages, undo from failed and the finality of a won level specified? [Coverage, Data model §State
  transitions]

## Stored form and words

- [x] CHK019 Are the schema-1 fields, their order, the fingerprint and the decode refusal order defined? [Completeness,
  Data model §Stored form]
- [x] CHK020 Are the words for cells, drains, ridges, canyon cells and the ledger given with examples? [Clarity, Spec
  §FR-R02G2301-014; Clarifications Q5]
- [x] CHK021 Is the truth metric (mass ledger and outlet graph) mapped to report fields? [Traceability, Spec
  §FR-R02G2301-015; Contract]

## Scope and provenance

- [x] CHK022 Are excluded items (rendering, gestures, generator, certification, adapter, catalog, persistence) listed?
  [Completeness, Spec §Excluded scope]
- [x] CHK023 Is the design's provenance (the project's own archived design, original code, no third-party data)
  stated? [Assumption, Spec §Assumptions]

## Simulator proof

- [x] CHK024 Are host-test sizes, the independent recomputation and the boundary cases stated? [Measurability, Spec
  §SC-R02G2301-001 … 006; Plan]

## Future D1/D2/D3 evidence

- [x] CHK025 Is it stated that this feature has no device-only item? [Completeness, Spec §Canonical overrides]

## Notes

- `/speckit-implement` reads these markers and does not change them.
