# Requirements Quality Checklist: R03-G05-04 — Color Alchemy Spires geometry scene compiler

**Purpose**: Unit tests for the requirements of R03-G05-04, modelled on R03-G04-04's geometry.md. Areas:
completeness, UX clarity, accessibility, GLSL portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared reuse, and testing and evidence.
**Created**: 2026-12-05
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-05
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness

- [x] CHK001 Is every part kind a level can produce (plinth, rock, fixed, beam, tray) required with its count and
  order (cells row-major, beams in level order, then the tray)? [Spec §FR-R03G0504-001, 004 … 006; Edge Cases]
- [x] CHK002 Are the dimensions of every part given in world units (disc radii and depth, base outline and depth,
  rock and tip profiles, tube and sphere radii, tray pad and disc sizes)? [Clarifications 2 … 4; research D2 … D4]
- [x] CHK003 Is the world mapping defined exactly for every valid board (2 … 6 rows and columns, y up, slot spans,
  beam heights)? [Spec §FR-R03G0504-002; clarification 1; research D1]
- [x] CHK004 Are the slots separated so that no two shapes of one merged part share a position (0.04 between disc
  slots, 0.02 above the top disc for the tip, 0.02 between tray discs)? [Research D1, D2, D4;
  plan §Parallel work (weld rule)]
- [x] CHK005 Is the detail of each tier given as numbers, and is what never shrinks stated (disc side counts, discs,
  beam segments)? [Clarification 4; Spec §FR-R03G0504-003, 007]
- [x] CHK006 Is the vertex estimate stated and is a probe required before the detail rows are fixed, with the rule
  for changing them (only tube and sphere columns)? [Research D5; plan T-002]
- [x] CHK007 Is the behaviour of an over-budget scene stated, including the final `.budget` refusal? [Spec
  §FR-R03G0504-007]
- [x] CHK008 Are the failure paths of the GL drawing stated (build or draw failure, memory warning, context loss)?
  [Spec §FR-R03G0504-011; Edge Cases]
- [x] CHK009 Is every invalid input named with its validation order and reason code (tier; stacks count, rock,
  fixed, height, kind)? [Spec §FR-R03G0504-012; research D7; contracts/scene.md]
- [x] CHK010 Is the tray defined for an exhausted kind (empty pad kept) and bounded (1 … 6 kinds, 0 … 9 discs)?
  [Spec §FR-R03G0504-006; Edge Cases]
- [x] CHK011 Does the snapshot name every field later features need (parts with roles and hues, tier, detail row,
  bounding sphere, digest)? [Spec §Key Entities; data-model.md]

## UX clarity

- [x] CHK012 Is the meaning of each visual element for the player stated (plinths, discs as glyphs, rocks, fixed
  spires, beams with their hues, the tray)? [Spec §Product meaning]
- [x] CHK013 Are the colour roles given as numbers, one per part kind? [Clarification 5; data-model.md]
- [x] CHK014 Is the pre-mortem's visual-complexity risk given mitigations and an early warning? [plan §Pre-mortem]

## Clarity

- [x] CHK015 Is "closed" defined by the shared validation with closure required, including merged parts?
  [Spec §FR-R03G0504-008; SC-R03G0504-003]
- [x] CHK016 Is the digest's input defined byte for byte (header, then kind, index, mesh digest and beam hues per
  part)? [Spec §FR-R03G0504-010; research D6]
- [x] CHK017 Is the beam path fixed as straight segments through the cell centres, with which hue each segment
  carries? [Spec §FR-R03G0504-005; research D3; counterexample 1]
- [x] CHK018 Is the drawing's lighting stated consistently (shared Lambert `MeshRenderer`)? [Clarification 5;
  Assumptions — corrected 2026-12-05: "unlit" in the Context and in counterexample 2 was changed to match]

## Accessibility

- [x] CHK019 Are disc kinds distinguishable without colour (side count k + 3, never reduced)? [Spec
  §FR-R03G0504-003; counterexample 2; §Accessibility]
- [x] CHK020 Is accessibility scoped (no controls or text; Reduce Motion handled by R03-G05-05 and -07)? [Spec
  §Accessibility]

## Determinism

- [x] CHK021 Is the compiler required to be pure (no time, randomness, GPU or UIKit)? [Spec §FR-R03G0504-001]
- [x] CHK022 Are the pinned digest fixtures named (levels, stacks, tier) and the platforms that must agree?
  [Spec §SC-R03G0504-005]
- [x] CHK023 Is replay consistency (one scene digest per replay step) measurable? [Spec §SC-R03G0504-005; §Replay]
- [x] CHK024 Is the separation of truth and picture testable (play fingerprint unchanged; hues equal to the judge's
  trace)? [Spec §FR-R03G0504-011; SC-R03G0504-004, 007]
- [x] CHK025 Is cache reuse stated so that a cached and a fresh compile must agree, and is what a stacks change
  rebuilds named? [Spec §FR-R03G0504-009; research D9]

## Memory and performance

- [x] CHK026 Is a memory bound stated for a scene and for the cache? [Spec §Memory: 12.6 MB at most; plan: cache
  ≈ 3.1 MB]
- [x] CHK027 Is the compile time bounded with a number and marked as measured, not asserted? [Spec §SC-R03G0504-008]
- [x] CHK028 Is the draw-call bound derived (49 ≤ 64)? [Spec §Limits; Edge Cases]
- [x] CHK029 Is tier scaling measurable (tier-3 strictly fewer vertices than tier 0)? [Spec §SC-R03G0504-002]
- [x] CHK030 Is test time bounded (each class under 30 s, split by band otherwise)? [Research D9]
- [x] CHK031 Are device frame time and memory deferred to the device campaign? [Spec §Context; SC-R03G0504-008]

## Portability, licensing, paid content, privacy

- [x] CHK032 Is GLSL portability addressed (no new GLSL; shared program)? [Spec §Portability]
- [x] CHK033 Is originality and licensing stated (no assets, no third-party code)? [Spec §Originality and licensing]
- [x] CHK034 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Shared reuse

- [x] CHK035 Are the lifted helpers named with package, signature and semantics (`MeshError.summary`,
  `BatchPlanError.summary`, `MeshReport.firstLine`, `MeshBounds.sphere(enclosing:)`, `Mesh.laidFlat()`)?
  [Clarification 5; research D8; contracts/scene.md]
- [x] CHK036 Is byte-identical adoption by the four earlier compilers required and provable (their pinned scene
  digests and refusal texts unchanged)? [Research D8; plan §Test plan]
- [x] CHK037 Is the duplicate-rejection rule stated for private copies of shared code? [Spec §Rejection as a
  duplicate]

## Context ownership and stills

- [x] CHK038 Are GPU copies required to belong to their creating context and be released on teardown, memory
  warning and context loss? [Spec §FR-R03G0504-011; plan §Context lifecycle]
- [x] CHK039 Are the stills named (levels, stacks, tier, size, camera) with coverage bounds as numbers (≥ 95 %
  within 1 px, ≤ 2 % stray)? [Spec §SC-R03G0504-006; research D10]

## Testing and evidence

- [x] CHK040 Is each success criterion tied to a run command? [quickstart.md; plan §Test plan]
- [x] CHK041 Are the evidence types named: command exit (run-check), independent replay proof (recompile per replay
  step, hues against the judge's trace), final render screenshots (PNG with SHA-256), source hash (commit),
  simulator result (the xcodebuild run log), and later signed device samples? [Spec §SC-R03G0504-004 … 006;
  §Exit gates]
- [x] CHK042 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks tick only
  after a reproduced run-check]
