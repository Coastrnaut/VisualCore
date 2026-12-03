# Requirements Quality Checklist: R03-G01-04 — Harmonic Helix geometry scene compiler

**Purpose**: Unit tests for the requirements of R03-G01-04, modelled on feature 202's renderer.md. Areas:
completeness, clarity, determinism, memory, performance, portability, accessibility, licensing and originality, paid
content, privacy and no-ads, and testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness

- [x] CHK001 Is every part kind a level can produce (spiral, ring, volume, marker) required with its count?
  [Spec §FR-002 … 005, US1 AC1]
- [x] CHK002 Are the dimensions of every part given in world units? [Spec §FR-002 … 005; corrected 2026-12-03:
  spiral tube radius 0.12 and marker radius 0.3 moved from the plan into FR-002 and FR-005]
- [x] CHK003 Is the detail of each tier given as numbers? [Clarification 2; research D2]
- [x] CHK004 Is the behaviour of an over-budget scene stated, including the final refusal? [Spec §FR-006]
- [x] CHK005 Are the failure paths of the GL drawing stated (program or buffer failure, memory warning, context
  loss)? [Spec §FR-011, US5 AC2, Edge Cases]
- [x] CHK006 Is every invalid input named with its reason code? [Spec §FR-012]

## Clarity

- [x] CHK007 Is the unit conversion from grid to world exact and stated? [Spec §FR-002; Assumptions]
- [x] CHK008 Is "closed manifold" defined by the shared validation with closure required? [Spec §FR-007;
  clarification 1]
- [x] CHK009 Are the colour roles given as numbers? [Spec §Replay, invalid actions, UI and limits; corrected
  2026-12-03: linear RGBA values added]
- [x] CHK010 Is the digest's input order defined? [Spec §FR-009; research D3]

## Determinism

- [x] CHK011 Is the compiler required to be pure (no time, randomness, GPU or UIKit)? [Spec §FR-001]
- [x] CHK012 Are the pinned digest fixtures named (levels, setting, tick, tier)? [Spec §SC-005; corrected 2026-12-03:
  hh-001, hh-021, hh-041, hh-061, hh-081 at witness, tick 0, tier 0]
- [x] CHK013 Is replay consistency (one scene digest per replay step) measurable? [Spec §SC-005; corrected
  2026-12-03]
- [x] CHK014 Is the separation of truth and picture testable (fingerprint unchanged)? [Spec §FR-010, SC-007]

## Memory and performance

- [x] CHK015 Is a memory bound stated for a scene? [Spec §Memory; corrected 2026-12-03: at most 16 MB of CPU vertices
  at tier 0, estimate about 2 MB]
- [x] CHK016 Is the compile time bounded with a number and marked as measured, not asserted? [Spec §SC-008]
- [x] CHK017 Are device frame time and memory deferred to the device campaign? [Spec §canonical overrides]

## Portability, accessibility, licensing, paid content, privacy

- [x] CHK018 Is GLSL portability addressed (no new GLSL; shared program)? [Spec §Portability; corrected 2026-12-03]
- [x] CHK019 Is accessibility scoped (no controls; Reduce Motion held by the caller)? [Spec §Accessibility; corrected
  2026-12-03]
- [x] CHK020 Is originality and licensing stated (no assets, no third-party code)? [Spec §Originality; corrected
  2026-12-03]
- [x] CHK021 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content; corrected 2026-12-03]

## Testing and evidence

- [x] CHK022 Is each success criterion tied to a run command? [quickstart.md steps 1 … 5]
- [x] CHK023 Are the evidence types named: command exit (run-check), independent proof (CPU coverage reference and
  centre-line check), final render screenshots (PNG with SHA-256), source hash (commit), simulator result (the
  xcodebuild run log), and later device samples? [Spec §SC-004 … 006; clarification 4; plan §Technical Context]
- [x] CHK024 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks tick only
  after a reproduced run-check]
