# Requirements Quality Checklist: R03-G02-04 — Ripple Clockwork geometry scene compiler

**Purpose**: Unit tests for the requirements of R03-G02-04, modelled on R03-G01-04's geometry.md. Areas:
completeness, clarity, determinism, memory, performance, portability, accessibility, licensing and originality, paid
content, privacy and no-ads, and testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness

- [x] CHK001 Is every part kind a level can produce (path, gear, node, volume, particle) required with its count?
  [Spec §FR-002 … 006, US1 AC1]
- [x] CHK002 Are the dimensions of every part given in world units or as a stated fraction of a defined quantity?
  [Spec §FR-002 … 006; clarification 2: reach R defined from the level only]
- [x] CHK003 Is the detail of each tier given as numbers? [Clarification 3; research D2]
- [x] CHK004 Is the behaviour of an over-budget scene stated, including the final refusal? [Spec §FR-007]
- [x] CHK005 Are the failure paths of the GL drawing stated (program or buffer failure, memory warning, context
  loss)? [Spec §FR-011, US5 AC2, Edge Cases]
- [x] CHK006 Is every invalid input named with its reason code? [Spec §FR-012; contract validation order]
- [x] CHK007 Is the placement of each gear ring defined exactly (which position, which gears)? [Spec §FR-003;
  clarification 1; counterexample 2]

## Clarity

- [x] CHK008 Is the unit conversion from grid to world exact and stated? [Spec §FR-002; Assumptions]
- [x] CHK009 Is "closed manifold" defined by the shared validation with closure required? [Spec §FR-008]
- [x] CHK010 Are the colour roles given as numbers? [Spec §Replay, invalid actions, UI and limits; clarification 4]
- [x] CHK011 Is the digest's input order defined? [Spec §FR-010; research D3]
- [x] CHK012 Is the degenerate path case defined with its replacement mesh and flag? [Spec §FR-002, US3 AC2;
  clarification 2]

## Determinism

- [x] CHK013 Is the compiler required to be pure (no time, randomness, GPU or UIKit)? [Spec §FR-001]
- [x] CHK014 Are the pinned digest fixtures named (levels, setting, tick, tier)? [Spec §SC-005]
- [x] CHK015 Is replay consistency (one scene digest per replay step) measurable? [Spec §SC-005]
- [x] CHK016 Is the separation of truth and picture testable (fingerprint unchanged)? [Spec §FR-011, SC-007]
- [x] CHK017 Is the meaning of a tick beyond the cycle defined (t equals t mod 512)? [Spec §Edge Cases, input schema;
  research D5]

## Memory and performance

- [x] CHK018 Is a memory bound stated for a scene? [Spec §Memory; tier-0 budget at most 16 MB of CPU vertices]
- [x] CHK019 Is the compile time bounded with a number and marked as measured, not asserted? [Spec §SC-008]
- [x] CHK020 Are device frame time and memory deferred to the device campaign? [Spec §canonical overrides]

## Portability, accessibility, licensing, paid content, privacy

- [x] CHK021 Is GLSL portability addressed (no new GLSL; shared program)? [Spec §Portability]
- [x] CHK022 Is accessibility scoped (no controls; Reduce Motion held by the caller)? [Spec §Accessibility]
- [x] CHK023 Is originality and licensing stated (no assets, no third-party code)? [Spec §Originality]
- [x] CHK024 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content]

## Testing and evidence

- [x] CHK025 Is each success criterion tied to a run command? [quickstart.md steps 1 … 5]
- [x] CHK026 Are the evidence types named: command exit (run-check), independent proof (CPU coverage reference,
  centre-line and ring-through-particle checks), final render screenshots (PNG with SHA-256), source hash (commit),
  simulator result (the xcodebuild run log), and later device samples? [Spec §SC-004 … 006; clarification 4]
- [x] CHK027 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks tick only
  after a reproduced run-check]
