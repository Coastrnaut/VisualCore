# Requirements Quality Checklist: R02-G24-01 playable rule kernel

**Purpose**: Unit tests for the requirements of feature 531 (lattice, chunks, planes, splits and their cost, gems and
seams, exposure and support, commit order, actions, stored form, words, simulator proof, future D1/D2/D3 evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 521's checklist; every item
but CHK013 and CHK016 passed at first reading; those two were fixed in the spec the same day.

## Player impact

- [x] CHK001 Are the player's goal (every target gem node open to the air with the rock still standing) and the four
  failure reasons (energy, gem, collapse, buried) stated in words a player understands? [Clarity, Spec §User Stories
  1–2]
- [x] CHK002 Is it stated that a failed commit can be undone and the plan changed? [Completeness, Spec §US2/AC2]

## Lattice and chunks

- [x] CHK003 Are the lattice size, cell naming, neighbour numbering, open face and bed defined exactly? [Clarity, Spec
  §Clarifications Q1]
- [x] CHK004 Is the chunk rule (least squared distance, ties to the lower seed index, connected chunks) defined, and a
  disconnected chunk refused? [Clarity, Spec §Clarifications Q1; FR-R02G2401-001]
- [x] CHK005 Is the bedrock (quarry floor) rule defined, including that bedrock chunks touch the bottom row? [Consistency,
  Spec §Clarifications Q1; Research]
- [x] CHK006 Are pieces named canonically (first cell in (row, column) order) so no ids are stored? [Clarity, Spec
  §Clarifications Q1]

## Planes, splits and cost

- [x] CHK007 Are the four plane directions with their offset ranges and side rules given exactly, with no cell on a
  plane? [Clarity, Spec §Clarifications Q2]
- [x] CHK008 Is the split cost given as a whole-number count (edge-adjacent pairs separated) with its bound?
  [Measurability, Spec §FR-R02G2401-003; Plan §Numbers]
- [x] CHK009 Is it stated that splits apply in plan order to the pieces left by earlier splits? [Clarity, Spec
  §Clarifications Q2]

## Gems, exposure and support

- [x] CHK010 Are gem nodes, targets, critical nodes and seams (with their distance rule) defined with ranges? [Clarity,
  Spec §Clarifications Q3]
- [x] CHK011 Are exposure (north of row 0 or beside a lifted cell; walls never open) and support (bottom row or a
  supported neighbour) defined exactly? [Clarity, Spec §Clarifications Q3; FR-R02G2401-004]
- [x] CHK012 Is "a split crosses a seam" defined unambiguously? [Clarity, Spec §Clarifications Q3]

## Commit order and boundaries

- [x] CHK013 Is the order energy → gem (seam) → gem (lift) → collapse → buried unambiguous, including the order in which
  lifts are judged? [Consistency, Spec §Clarifications Q5] (fixed 2026-11-29: lifts in ascending piece-name order)
- [x] CHK014 Are the boundaries (a cost exactly at the energy left allowed, one beyond fails; a cut either side of a
  critical seam; a lift either side of collapse) specified? [Edge Case, Spec §Edge Cases; SC-R02G2401-004]

## Actions and play

- [x] CHK015 Are the seven actions, their spending, limits and refusal codes defined? [Completeness, Spec
  §Clarifications Q4]
- [x] CHK016 Is it defined what happens when a split or an unsplit would shift a piece a lift already names?
  [Edge Case, Spec §Edge Cases] (fixed 2026-11-29)
- [x] CHK017 Is the validation order (.stage, .stale, .action, .budget) stated? [Clarity, Data model]
- [x] CHK018 Are the stages, undo from failed and the finality of a won level specified? [Coverage, Data model §State
  transitions]

## Stored form and words

- [x] CHK019 Are the schema-1 fields, their order, the fingerprint and the decode refusal order defined? [Completeness,
  Data model §Stored form]
- [x] CHK020 Are the words for cells, planes, pieces, nodes, seams and energy given with examples? [Clarity, Spec
  §FR-R02G2401-013; Clarifications Q5]
- [x] CHK021 Is the truth metric (reachable exposed seam count, stable chunk adjacency) mapped to report fields?
  [Traceability, Spec §FR-R02G2401-014; Contract]

## Scope and provenance

- [x] CHK022 Are excluded items (rendering, gestures, generator, certification, adapter, catalog, persistence) listed?
  [Completeness, Spec §Excluded scope]
- [x] CHK023 Is the design's provenance (the project's own archived design, original code, no third-party data) and its
  difference from Faceted Forge and Erosion Painter stated? [Assumption, Spec §Assumptions]
- [x] CHK024 Is it stated that the judged rock is one lattice cross-section and the 3-D look is presentation only?
  [Clarity, Spec §Assumptions]

## Simulator proof

- [x] CHK025 Are host-test sizes, the independent recomputation and the boundary cases stated? [Measurability, Spec
  §SC-R02G2401-001 … 006; Plan]

## Future D1/D2/D3 evidence

- [x] CHK026 Is it stated that this feature has no device-only item? [Completeness, Spec §Canonical overrides]

## Notes

- `/speckit-implement` reads these markers and does not change them.
