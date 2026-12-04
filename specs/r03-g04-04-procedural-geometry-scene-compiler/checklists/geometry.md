# Requirements Quality Checklist: R03-G04-04 — Harmonic Archipelago geometry scene compiler

**Purpose**: Unit tests for the requirements of R03-G04-04, modelled on R03-G03-04's geometry.md. Areas:
completeness, UX clarity, accessibility, GLSL portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared reuse, and testing and evidence.
**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-04
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness

- [x] CHK001 Is every part kind a level can produce (island, membrane, stones, storm) required with its count,
  including the absent stone and storm parts? [Spec §FR-R03G0404-001, 005, 006; Edge Cases]
- [x] CHK002 Are the dimensions of every part given in world units (rock profile, crown radii and depth, strip width
  and thickness)? [Clarifications 2, 3; Spec §FR-R03G0404-002]
- [x] CHK003 Is the world mapping defined exactly for every valid level (u = 16,384, z as height)? [Spec
  §FR-R03G0404-002; clarification 1; research D1]
- [x] CHK004 Is the detail of each tier given as numbers, and is what never shrinks stated (walkway samples, crown
  outlines)? [Clarification 4; Spec §FR-R03G0404-007]
- [x] CHK005 Is the behaviour of an over-budget scene stated, including the final `.budget` refusal? [Spec
  §FR-R03G0404-007]
- [x] CHK006 Are the failure paths of the GL drawing stated (build or draw failure, memory warning, context loss)?
  [Spec §FR-R03G0404-011; Edge Cases]
- [x] CHK007 Is every invalid input named with its reason code (tier, tick, settings, budget, mesh)? [Spec
  §FR-R03G0404-012; contracts/scene.md validation order]
- [x] CHK008 Is how a setting changes the picture defined exactly (lobe count = mode + 2, key turned by
  2π · step ÷ steps)? [Spec §FR-R03G0404-003; clarification 2; counterexample 2]
- [x] CHK009 Does the snapshot name every field later features need (bounding sphere, tick, detail row)? [Spec §Key
  Entities]

## UX clarity

- [x] CHK010 Is the meaning of each visual element for the player stated (islands, crowns, membranes, stones,
  storms)? [Spec §Product meaning]
- [x] CHK011 Are the colour roles given as numbers, one per part kind? [Clarification 5; data-model.md]
- [x] CHK012 Is the pre-mortem's visual-complexity risk given mitigations and an early warning? [plan §Pre-mortem]

## Clarity

- [x] CHK013 Is "closed" defined by the shared validation with closure required, including merged parts?
  [Spec §FR-R03G0404-008; counterexample 3]
- [x] CHK014 Is the digest's input order defined (header, then kind, index, mesh digest per part)? [Spec
  §FR-R03G0404-010; research D4]
- [x] CHK015 Is the membrane centre line fixed as the judge's polyline of samples, not an interpolation? [Spec
  §FR-R03G0404-004; counterexample 1]
- [x] CHK016 Is the drawing's lighting stated consistently (shared Lambert `MeshRenderer`)? [Clarification 5;
  Assumptions — corrected 2026-12-04: "unlit" in the Assumptions was changed to "Lambert" to match clarification 5]

## Determinism

- [x] CHK017 Is the compiler required to be pure (no time, randomness, GPU or UIKit)? [Spec §FR-R03G0404-001]
- [x] CHK018 Are the pinned digest fixtures named (levels, setting, tick, tier)? [Spec §SC-R03G0404-005]
- [x] CHK019 Is replay consistency (one scene digest per replay step) measurable? [Spec §SC-R03G0404-005; §Replay]
- [x] CHK020 Is the separation of truth and picture testable (play fingerprint unchanged)? [Spec §FR-R03G0404-011,
  SC-R03G0404-007]
- [x] CHK021 Is a pseudorandom source excluded (every mesh is a function of level, setting, tick and tier)? [Spec
  §FR-R03G0404-001; §Originality]
- [x] CHK022 Is cache reuse stated so that a cached and a fresh compile must agree? [Spec §FR-R03G0404-009;
  research D5]

## Memory and performance

- [x] CHK023 Is a memory bound stated for a scene? [Spec §Memory: tier-0 budget at most 16.8 MB of CPU vertices]
- [x] CHK024 Is the compile time bounded with a number and marked as measured, not asserted? [Spec §SC-R03G0404-008]
- [x] CHK025 Is the draw-call bound derived (25 ≤ 48)? [Spec §Limits]
- [x] CHK026 Is tier scaling measurable (tier-3 vertices ≤ 60 % of tier 0)? [Spec §SC-R03G0404-002]
- [x] CHK027 Are device frame time and memory deferred to the device campaign? [Spec §SC-R03G0404-008; Assumptions]

## Portability, accessibility, licensing, paid content, privacy

- [x] CHK028 Is GLSL portability addressed (no new GLSL; shared program)? [Spec §Portability]
- [x] CHK029 Is accessibility scoped (no controls or text; Reduce Motion handled by R03-G04-05 and -07)? [Spec
  §Accessibility]
- [x] CHK030 Is originality and licensing stated (no assets, no third-party code)? [Spec §Originality and licensing]
- [x] CHK031 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Shared reuse

- [x] CHK032 Is the lifted helper (`MeshShapes.strip`) named with its package, shape and parameters? [Clarification
  3; Spec §Key Entities]
- [x] CHK033 Are the reused shared pieces named (`PartMeshDrawing`, `ProjectedCoverage`, the batch planner, the
  mesh validation)? [Spec §FR-R03G0404-007, 008, 011]
- [x] CHK034 Is the duplicate-rejection rule stated for private copies of shared code? [Spec §Rejection as a
  duplicate]

## Testing and evidence

- [x] CHK035 Is each success criterion tied to a run command? [quickstart.md; plan §Test plan]
- [x] CHK036 Are the evidence types named: command exit (run-check), independent replay proof (second compile per
  replay step, centre-line checks against the field), final render screenshots (PNG with SHA-256), source hash
  (commit), simulator result (the xcodebuild run log), and later signed device samples? [Spec §SC-R03G0404-004 …
  006; §Exit gates]
- [x] CHK037 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks tick only
  after a reproduced run-check]
