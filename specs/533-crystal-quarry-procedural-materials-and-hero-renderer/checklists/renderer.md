# Requirements Quality Checklist: R02-G24-03 procedural materials and hero renderer

**Purpose**: Unit tests for the requirements of feature 533 (slab mapping, painter's order, tiers, purity, frame
checks, palette, fallback, accessibility, registration, adapter)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 523's checklist; every item
passed at first reading.

## Scene and mapping

- [x] CHK001 Is the lattice-to-space fit rule (scale, extrusion depth, cell centres) stated exactly and independent of
  player actions? [Clarity, Spec §Clarifications Q1]
- [x] CHK002 Are every drawn element (chunks, floor, planes, fractures, lifted pieces, gems, seams, gauges, bars), its
  size and its colour listed? [Completeness, Spec §Clarifications Q1, Q2]
- [x] CHK003 Is the painter's order stated? [Clarity, Spec §Clarifications Q1; research]
- [x] CHK004 Is the lift fraction's range, timing, Reduce Motion value and restore behaviour defined, and kept out of the
  digest? [Clarity, Spec §Clarifications Q1, Q3]
- [x] CHK005 Is the camera with its fitted box and aspect range defined? [Measurability, Spec §Clarifications Q1]

## Purity and tiers

- [x] CHK006 Is it stated that drawn pieces, exposure, support and energy are the kernel's values? [Consistency, Spec
  §FR-R02G2403-003]
- [x] CHK007 Are the tiers' differences enumerated (bevels, sparkle, dust, glow) and the invariant elements listed?
  [Completeness, Spec §Clarifications Q3]
- [x] CHK008 Is the equality of the Core's tier names and the presenter's levels required? [Consistency, Spec
  §Clarifications Q3]

## Frame checks and palette

- [x] CHK009 Are the checked points, thresholds and render size stated? [Measurability, Spec §Clarifications Q5]
- [x] CHK010 Is the palette complete, with a broken colour distinct from molten rose, and required to match between CPU
  and shader? [Consistency, Spec §Clarifications Q2]
- [x] CHK011 Are the fallback's check rules stated? [Edge Case, Spec §Clarifications Q3, Q5]

## Failure, fallback and accessibility

- [x] CHK012 Is each failure kind's mark defined (energy, gem cleaved or carried, collapse, buried)? [Completeness, Spec
  §Edge Cases; Clarifications Q3]
- [x] CHK013 Is the shader-failure fallback (minimal tier unlit, reason kept) defined? [Edge Case, Spec §Edge Cases]
- [x] CHK014 Is every element's non-colour twin stated? [Coverage, Spec §Edge Cases; Clarifications Q2]
- [x] CHK015 Are Reduce Motion and Reduce Flashing behaviours defined? [Coverage, Spec §Clarifications Q3]

## Registration and adapter

- [x] CHK016 Are the registration fields (tiers, palette, manifest, content facts) and the candidate state defined?
  [Completeness, Spec §Clarifications Q5]
- [x] CHK017 Does FR-R02G2403-009 describe how the kernel's and pipeline's source scans stay unchanged in terms that
  match the scans' actual reach? [Consistency, Spec §FR-R02G2403-009]
- [x] CHK018 Are the adapter's controls, declared ranges and its own refusals (not-whole, plane index) defined?
  [Clarity, Spec §Clarifications Q4]
- [x] CHK019 Are the vertex and draw-call limits stated per tier? [Clarity, Spec §Clarifications Q3]

## Scope

- [x] CHK020 Are device-only items recorded as `{device}` and excluded items listed? [Completeness, Spec §Canonical
  overrides; Excluded scope]

## Notes

- `/speckit-implement` reads these markers and does not change them.
