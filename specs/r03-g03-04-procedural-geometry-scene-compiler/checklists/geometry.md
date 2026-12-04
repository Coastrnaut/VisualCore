# Requirements Quality Checklist: R03-G03-04 — Prism Symphony geometry scene compiler

**Purpose**: Unit tests for the requirements of R03-G03-04, modelled on R03-G02-04's geometry.md. Areas:
completeness, UX clarity, accessibility, GLSL portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared reuse, and testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-03
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness

- [x] CHK001 Is every part kind a level can produce (voice, prism, ring, links) required with its count, including
  the absent link part? [Spec §FR-001, FR-006, US1 AC1]
- [x] CHK002 Are the dimensions of every part given in world units (lanes, pitch, radii, depth, wave height)?
  [Clarifications 1, 2; Assumptions]
- [x] CHK003 Is the layout defined for every valid level, with a reason why it always exists? [Spec §FR-002;
  clarification 1; research D1]
- [x] CHK004 Is the detail of each tier given as numbers, and is what never shrinks stated (prism outlines)?
  [Clarification 3; Spec §FR-007]
- [x] CHK005 Is the behaviour of an over-budget scene stated, including the final refusal? [Spec §FR-007]
- [x] CHK006 Are the failure paths of the GL drawing stated (build or draw failure, memory warning, context loss)?
  [Spec §FR-011, US5 AC2, Edge Cases]
- [x] CHK007 Is every invalid input named with its reason code? [Spec §FR-012; contract validation order]
- [x] CHK008 Is how a setting changes the picture defined exactly (turn 2π · i ÷ n of the outline)? [Spec §FR-004;
  second pass Q1; counterexample 3]
- [x] CHK009 Does the snapshot name every field later features need (bounds for framing)? [Spec §Key Entities —
  corrected 2026-12-03: the bounding sphere was added to the snapshot entity]

## UX clarity

- [x] CHK010 Is the meaning of each visual element for the player stated (lanes, facets, bridges, rings, links)?
  [Spec §Product meaning]
- [x] CHK011 Are the colour roles given as numbers? [Clarification 4]
- [x] CHK012 Is the pre-mortem's tangle risk given mitigations and an early warning? [plan §Pre-mortem]

## Clarity

- [x] CHK013 Is "closed" defined by the shared validation with closure required, including merged parts?
  [Spec §FR-008; clarification facts on `Mesh.merged`]
- [x] CHK014 Is the digest's input order defined? [Spec §FR-010; research D4]
- [x] CHK015 Is the spline sampling fixed so that point counts and exact prism centres are defined? [Spec §FR-003;
  second pass Q2]

## Determinism

- [x] CHK016 Is the compiler required to be pure (no time, randomness, GPU or UIKit)? [Spec §FR-001]
- [x] CHK017 Are the pinned digest fixtures named (levels, setting, tier)? [Spec §SC-005]
- [x] CHK018 Is replay consistency (one scene digest per replay step) measurable? [Spec §SC-005]
- [x] CHK019 Is the separation of truth and picture testable (fingerprint unchanged)? [Spec §FR-011, SC-007]
- [x] CHK020 Is a pseudorandom source excluded (layout and wave signs are functions of the level only)? [Spec
  §FR-001, FR-002; clarification 2]

## Memory and performance

- [x] CHK021 Is a memory bound stated for a scene? [Spec §Memory: tier-0 budget at most 12.6 MB of CPU vertices]
- [x] CHK022 Is the compile time bounded with a number and marked as measured, not asserted? [Spec §SC-008]
- [x] CHK023 Is the draw-call bound derived (34 ≤ 64)? [Clarification 2]
- [x] CHK024 Are device frame time and memory deferred to the device campaign? [Spec §canonical overrides]

## Portability, accessibility, licensing, paid content, privacy

- [x] CHK025 Is GLSL portability addressed (no new GLSL; shared program)? [Spec §Portability]
- [x] CHK026 Is accessibility scoped (no controls or text; motion handled by later features)? [Spec §Accessibility]
- [x] CHK027 Is originality and licensing stated (no assets, no third-party code)? [Spec §Originality]
- [x] CHK028 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content]

## Shared reuse

- [x] CHK029 Are both lifted helpers named with their package, shape and adopters? [Spec §canonical overrides,
  FR-011, FR-012; second pass Q4]
- [x] CHK030 Is "behaviour unchanged" for the adopters measurable (their still tests and pinned digests)? [Spec §US5
  AC3, SC-006]
- [x] CHK031 Is the duplicate-rejection rule extended to a third private copy? [Spec §Rejection as a duplicate]

## Testing and evidence

- [x] CHK032 Is each success criterion tied to a run command? [quickstart.md steps 1 … 7]
- [x] CHK033 Are the evidence types named: command exit (run-check), independent proof (CPU coverage reference,
  layout side checks, centre-line checks), final render screenshots (PNG with SHA-256), source hash (commit),
  simulator result (the xcodebuild run log), and later device samples? [Spec §SC-004 … 006; clarification 4]
- [x] CHK034 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks tick only
  after a reproduced run-check]
