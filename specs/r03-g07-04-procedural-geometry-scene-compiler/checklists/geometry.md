# Requirements Quality Checklist: R03-G07-04 — Bessel Fountain scene compiler

**Purpose**: Unit tests for the requirements of R03-G07-04. Areas: completeness, UX clarity, accessibility, GLSL ES
3.00 portability, determinism, memory, performance, licensing, originality, paid content, privacy, no-ads, and testing
and evidence.
**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-06
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are all part kinds, their order and their counts per level stated (basin, fountain, crowns, lids when
  present, emitters in slot order, pump)? [Spec §US1 AC1; FR-R03G0704-001; Edge Cases]
- [x] CHK002 Is every part's shape given with numbers (radii, heights, thicknesses, places)? [Clarifications 2–4;
  research D3–D6]
- [x] CHK003 Is every record a snapshot carries named (ring heights, crown, lid, term, pump) with its source in the
  judge? [FR-R03G0704-001, 004, 005, 007; US4 AC3]
- [x] CHK004 Are the detail rows given per tier with the vertex estimate and a probe that confirms it before the rows
  are fixed? [Clarification 4; research D7; plan T-002]
- [x] CHK005 Are the refusals named with their check order and reason code? [FR-R03G0704-012; research D9]
- [x] CHK006 Is every new file named with its owner? [Spec §Proposed files; plan §Project Structure]

## Clarity
- [x] CHK007 Is "straight between rings" defined so no height between rings is invented? [FR-R03G0704-003;
  counterexample 1]
- [x] CHK008 Is the minimum visible height of an exact crown a number (0.02)? [Clarification 2; counterexample 3]
- [x] CHK009 Is "rebuild only" defined by named counters and the parts that may change after one step? [FR-R03G0704-010;
  US1 AC3, corrected 2026-12-06 at checklist: the pump changes only when Σ |level| changes, other emitters stay equal;
  research D10]
- [x] CHK010 Is the digest's line format defined exactly? [FR-R03G0704-011; research D8]

## Consistency
- [x] CHK011 Do the spec, plan and contract use one name per shared function (`Mesh.sphere`, `Mesh.bevelledBox`,
  `Mesh.band`, `SceneRowPlan`) and one detail-row triple (revolution, sphere, bevel)? [Corrected 2026-12-06 at plan:
  `MeshPlacement.sphere`/`flatPrism` and "tube sides" replaced in spec §Shared features, clarification facts, FR-008,
  Key Entities and §Rejection]
- [x] CHK012 Does the edge case on overlapping lids agree with the merge rule (no shared positions)? [Corrected
  2026-12-06 at checklist: "do not touch" replaced by "share no position", equal lids drawn once; research D4]
- [x] CHK013 Do the budget numbers agree between spec, plan and the shared table? [Clarification facts; US2 AC1;
  research D7]

## Acceptance criteria and evidence
- [x] CHK014 Does every success criterion carry a count, bound or pinned value? [SC-R03G0704-001 … 008]
- [x] CHK015 Is the 1e-9 sheet check tied to an exact scale (h · 2⁻¹²)? [SC-R03G0704-004; research D1]
- [x] CHK016 Are evidence types named: run-check exit codes, independent replay proof (witness digests per step,
  SC-005), final render screenshots (stills PNG with SHA-256, SC-006), source hashes (pinned scene digests), simulator
  xcresult bundles on iOS 27.2 and 26.5, and signed device samples deferred to the device campaign? [Spec §Exit gates;
  plan §Test plan]
- [x] CHK017 Is the still coverage bound numeric (≥ 95 % within 1 px, ≤ 2 % stray) with the shared mask named?
  [US5 AC1; SC-R03G0704-006]

## Edge cases
- [x] CHK018 Are the smallest and largest levels, an exact crown, ring-0 crowns and lids, a trough, equal and
  overlapping lids, level 0 and a non-board setting covered? [Spec §Edge Cases]
- [x] CHK019 Is the context-loss and memory-warning path stated with what is kept (the CPU scene)? [Edge Cases;
  FR-R03G0704-011; plan §Context lifecycle]

## Accessibility and UX
- [x] CHK020 Are slot kinds and level signs distinguishable by shape, never colour alone, with the shapes named?
  [FR-R03G0704-006; counterexample 2]
- [x] CHK021 Is it stated that this feature has no controls or text and which later features own focus, cues and
  Reduce Motion? [Spec §Accessibility]

## GLSL portability and renderer
- [x] CHK022 Is it stated that no GLSL is added and the shared GLSL ES 3.00 mesh program draws the parts?
  [Spec §Portability; plan §Swift boundary]
- [x] CHK023 Is GPU ownership by context and release on warning or loss required? [FR-R03G0704-011]

## Determinism
- [x] CHK024 Is the compiler forbidden time, randomness, GPU state and UIKit, and is the scene a pure function?
  [FR-R03G0704-001]
- [x] CHK025 Is platform equality of digests on 3 platforms a measurable requirement? [FR-R03G0704-011;
  SC-R03G0704-005]

## Memory and performance
- [x] CHK026 Is the scene's memory bounded with numbers and the cache's bound stated? [Spec §Memory; plan §Technical
  Context]
- [x] CHK027 Is the compile-time target a number, printed not asserted, with device timing deferred? [SC-R03G0704-008]

## Reuse, licensing, originality, paid content, privacy, no-ads
- [x] CHK028 Is the duplicate rejection rule stated and the lift decision recorded with its copy check?
  [Spec §Rejection; research D2]
- [x] CHK029 Is every mesh code-generated with no asset, font, model or third-party code? [Spec §Originality]
- [x] CHK030 Is entitlement left to the shared purchase controller and the feature free of network, tracking and ads?
  [Spec §Paid content; Canonical overrides]

## Notes
- `/speckit-implement` reads these markers and does not change them.
- Gaps fixed while evaluating (2026-12-06): US1 AC3 wording (CHK009), the lid edge case (CHK012).
