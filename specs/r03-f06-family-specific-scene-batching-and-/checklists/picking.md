# Requirements Quality Checklist: R03-F06 — Round 3 batching and picking

**Purpose**: Unit tests for the requirements of R03-F06. Areas: completeness, clarity, accessibility, portability,
determinism, memory, performance, licensing, originality, paid content, privacy, no-ads, testing and evidence.
**Created**: 2026-12-01
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-01
under the owner's standing delegation. A failed item was corrected in the specification or plan first, and the
correction is named. A checked box is never evidence of a property: each property is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Is each of the 8 pickable kinds named with its geometric definition (union of capsules, ribbon triangles,
  slab clipping)? [Spec §FR-R03F06-002, Clarifications Q2; contract]
- [x] CHK002 Are budgets stated for all 4 families × 4 tiers, with the scaling rule? [Clarifications Q1; data-model]
- [x] CHK003 Is the result of a pick fully defined (id, instance, distance, point, normal, kind) including the
  inside-start case? [Spec §Input schema, Edge Cases; contract]
- [x] CHK004 Is the MRT decision carried over from R03-F05 stated with its reason? [Spec §Overrides]

## Clarity
- [x] CHK005 Is the tie rule numeric (1e-9 relative equality, then lower id, then lower instance)? [Contract; research
  D3]
- [x] CHK006 Is the screen fallback condition unambiguous (only when nothing is hit geometrically)? [Clarifications Q3;
  FR-R03F06-003]
- [x] CHK007 Is the translucent sort key defined (view-space z of the bounds centre, ties by item then instance)?
  [Contract; research D6]
- [x] CHK008 Is "vertices per frame" defined (mesh vertices × instances per draw)? [data-model]

## Accessibility and UX
- [x] CHK009 Is the 22-point minimum touch target required, and equal to the existing handle picker's? [Spec
  §FR-R03F06-003; contract]
- [x] CHK010 Is it stated that picking never replaces the accessible alternatives? [Spec §Edge Cases]

## Portability
- [x] CHK011 Is GPU independence required (no read-back for picking; frames only through the existing renderer, GLSL
  ES 3.00 unchanged)? [Spec §FR-R03F06-008, FR-R03F06-011]

## Determinism
- [x] CHK012 Are picking and planning required to be pure functions with fixed fixtures and no random generation?
  [Spec §Replay; plan §Tests]
- [x] CHK013 Is the frame hash recorded per runtime rather than compared across runtimes? [Spec §FR-R03F06-009;
  research D7]

## Edge cases
- [x] CHK014 Are degenerate rays, inside starts, grazing hits, non-finite input, too many pickables and empty inputs
  addressed? [Spec §Edge Cases; contract errors]

## Memory and performance
- [x] CHK015 Are the query limits (4,096 pickables, 16,384 instances, 65,536 triangles) and the memory bound stated?
  [Clarifications Q4; plan §Memory budget]
- [x] CHK016 Is the host timing a measurement, not a CI assertion, with device frame time left to the campaign?
  [Spec §Limits; plan]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK017 Is it stated that scenes are procedural (no assets) and that nothing touches purchase, ads, data or
  network? [Plan Constitution VIII, XII, XIII]

## Testing and evidence
- [x] CHK018 Does each success criterion carry a count (64 points per family, 8 kinds, 8 ties, 3 draws, 4 × 4 tiers,
  ≥ 8 refusals, 8 frames)? [Spec §SC-R03F06-001…008]
- [x] CHK019 Are the evidence types named? They are run-check exits, brute-force references (independent replay),
  final render frames with SHA-256 hashes, simulator result bundles, and device samples after ImplementationLock-100.
  [Plan §Tests; spec §FR-R03F06-009]

## Consistency
- [x] CHK020 Do the spec, contract and data model agree on names, limits and budgets? [Contract; data-model;
  Clarifications]

## Notes
- `/speckit-implement` reads these markers and does not change them.
