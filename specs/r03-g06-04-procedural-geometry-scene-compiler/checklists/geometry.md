# Requirements Quality Checklist: R03-G06-04 — Gradient Locksmith geometry scene compiler

**Purpose**: Unit tests for the requirements of R03-G06-04, modelled on R03-G05-04's geometry.md. Areas:
completeness, UX clarity, accessibility, GLSL portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared reuse, and testing and evidence.
**Created**: 2026-12-05
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-05
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness

- [x] CHK001 Is every part kind a level can produce (wheel, belt, pins, hub) required with its count and order
  (wheels core outward, belts for geared wheels in wheel order, then pins, then hub)? [Spec §FR-R03G0604-001;
  Edge Cases; contracts/scene.md]
- [x] CHK002 Are the dimensions of every shape given in world units (ring radii, block span, kind heights, handle,
  tooth, belt bars and heights, peg profile, hub)? [Clarifications 1 … 3; research D1 … D5]
- [x] CHK003 Is the world mapping defined exactly for every valid lock (2 … 6 wheels, 3 … 12 sectors, y up, spoke
  angle clockwise from north)? [Spec §FR-R03G0604-002; clarification 1; research D1]
- [x] CHK004 Are shapes placed so that no two shapes of one merged part share a position (block gap 0.10 of the
  sector, tooth corners inside the top face, handle pole at the mid radius, crossed bars at two heights)?
  [Research D2 … D4; plan §Parallel work (weld rule)]
- [x] CHK005 Is the detail of each tier given as numbers, and is what never shrinks stated (blocks, teeth, handles,
  belts, pegs; tooth outlines)? [Clarification 4; Spec §FR-R03G0604-007]
- [x] CHK006 Is the vertex estimate stated and is a probe required before the detail rows are fixed? [Research D6;
  plan §Scale, T-002]
- [x] CHK007 Is the behaviour of an over-budget scene stated, including the final `.budget` refusal? [Spec
  §FR-R03G0604-007]
- [x] CHK008 Are the failure paths of the GL drawing stated (build or draw failure, memory warning, context loss)?
  [Spec §FR-R03G0604-011; Edge Cases; plan §Fail-closed paths]
- [x] CHK009 Is every invalid input named with its validation order and reason code (tier; offsets count, range,
  fixed, unreachable)? [Spec §FR-R03G0604-012; research D8; contracts/scene.md]
- [x] CHK010 Is the bound on geared wheels (at most 4, since the core is fixed and one wheel is free) consistent with
  the four belt angles? [Spec §Limits; research D4; Core: core fixed, at least one free wheel]
- [x] CHK011 Does the snapshot name every field later features need (parts with roles and spoke hues, pin records,
  tier, detail row, bounding sphere, digest)? [Spec §Key Entities; data-model.md]

## UX clarity

- [x] CHK012 Is the meaning of each visual element for the player stated (rings of blocks, kinds by shape, belts by
  sign, pegs in seams)? [Spec §Product meaning]
- [x] CHK013 Are the colour roles given as numbers, one per part kind? [Clarification 5; research D11]
- [x] CHK014 Is the pre-mortem's visual-complexity risk given mitigations and an early warning? [plan §Pre-mortem]

## Clarity

- [x] CHK015 Is "closed" defined by the shared validation with closure required, including merged parts?
  [Spec §FR-R03G0604-008; SC-R03G0604-003]
- [x] CHK016 Is the digest's input defined byte for byte (header, then kind, index, mesh digest, spoke hues and pin
  records per part)? [Spec §FR-R03G0604-010; research D7]
- [x] CHK017 Is the belt's path fixed (straight, at a fixed angle per geared wheel, above every part) consistently in
  clarification, FR-005, Edge Cases and the counterexample? [Clarification 3; Spec §FR-R03G0604-005 — corrected
  2026-12-05: counterexample 3 said "arch", changed to "run straight above every part"]
- [x] CHK018 Is a block's spoke defined exactly as (j + r_w) mod S, so a turn moves blocks by whole spokes?
  [Spec §FR-R03G0604-003; counterexample 1]

## Accessibility

- [x] CHK019 Are wheel kinds and gear signs distinguishable without colour (heights, handle, teeth; parallel or
  crossed bars)? [Spec §FR-R03G0604-004, 005; counterexample 2; §Accessibility]
- [x] CHK020 Is accessibility scoped (no controls or text; hue glyphs and Reduce Motion handled by R03-G06-05 and
  -07)? [Spec §Accessibility]

## Determinism

- [x] CHK021 Is the compiler required to be pure (no time, randomness, GPU or UIKit)? [Spec §FR-R03G0604-001]
- [x] CHK022 Are the pinned digest fixtures named (levels, offsets, tier) and the platforms that must agree?
  [Spec §SC-R03G0604-005]
- [x] CHK023 Is replay consistency (one scene digest per replay step) measurable? [Spec §SC-R03G0604-005; §Replay]
- [x] CHK024 Is the separation of truth and picture testable (play fingerprint unchanged; hues equal to `shown`, pin
  states equal to `judge`)? [Spec §FR-R03G0604-011; SC-R03G0604-004, 007]
- [x] CHK025 Is cache reuse stated so that a cached and a fresh compile must agree, and is what an offsets change
  rebuilds named? [Spec §FR-R03G0604-009; research D9]

## Memory and performance

- [x] CHK026 Is a memory bound stated for a scene and for the cache? [Spec §Memory: 12.6 MB at most; plan: cache
  ≈ 6.5 MB at worst]
- [x] CHK027 Is the compile time bounded with a number and marked as measured, not asserted? [Spec §SC-R03G0604-008]
- [x] CHK028 Is the draw-call bound derived (12 ≤ 64)? [Spec §Limits; Edge Cases]
- [x] CHK029 Is tier scaling measurable (tier-3 strictly fewer vertices than tier 0)? [Spec §SC-R03G0604-002]
- [x] CHK030 Is test time bounded and is the sweep size consistent across spec, plan and research (800 scenes, each
  class under 30 s, split by band otherwise)? [SC-R03G0604-001; research D12 — corrected 2026-12-05: plan and
  research said 400 scenes at start offsets, changed to SC-001's 800 at start and target offsets]
- [x] CHK031 Are device frame time and memory deferred to the device campaign? [Spec §SC-R03G0604-008; Assumptions]

## Portability, licensing, paid content, privacy

- [x] CHK032 Is GLSL portability addressed (no new GLSL; shared program)? [Spec §Portability]
- [x] CHK033 Is originality and licensing stated (no assets, no third-party code)? [Spec §Originality and licensing]
- [x] CHK034 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Shared reuse

- [x] CHK035 Are the lifted helpers named with package, signature and semantics (`SceneMeshFailure`,
  `SceneMeshBuild.meshed`/`closed`, `Mesh.flatPrism`, `MeshOutline.annularSector`)? [Clarification 5; research
  D10; contracts/scene.md]
- [x] CHK036 Is byte-identical adoption by the five earlier compilers required and provable (their pinned scene
  digests and refusal texts unchanged)? [Research D10; plan §Test plan]
- [x] CHK037 Is the duplicate-rejection rule stated for private copies of shared code? [Spec §Rejection as a
  duplicate]

## Context ownership and stills

- [x] CHK038 Are GPU copies required to belong to their creating context and be released on teardown, memory
  warning and context loss? [Spec §FR-R03G0604-011; plan §Context lifecycle]
- [x] CHK039 Are the stills named (levels, offsets, tier, size, camera) with coverage bounds as numbers (≥ 95 %
  within 1 px, ≤ 2 % stray)? [Spec §SC-R03G0604-006; research D11]

## Testing and evidence

- [x] CHK040 Is each success criterion tied to a run command? [quickstart.md; plan §Test plan]
- [x] CHK041 Are the evidence types named: command exit (run-check), independent replay proof (recompile per replay
  step, records against `shown` and `judge`), final render screenshots (PNG with SHA-256), source hash (commit),
  simulator result (the xcodebuild run log), and later signed device samples? [Spec §SC-R03G0604-004 … 006;
  §Exit gates]
- [x] CHK042 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks tick only
  after a reproduced run-check]

## Notes

- `/speckit-implement` reads checklist state but does not modify markers.
