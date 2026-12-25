# Requirements Quality Checklist: R03-G10-04 — Standing Wave Garden scene compiler

**Purpose**: Unit tests for the requirements of R03-G10-04. Areas: completeness, UX clarity, accessibility, GLSL ES
3.00 portability, determinism, memory, performance, licensing, originality, paid content, privacy, no-ads, and testing
and evidence.
**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are all part kinds, their order and their counts per level stated (frame, membranes in bed order, walls
  in wall order, seeds, sockets, thorns when present)? [Spec §US1 AC1; FR-R03G1004-001; Edge Cases]
- [x] CHK002 Is every record named with its source in the field (bed bounds, mode and flag, wall position and flag,
  seed place, height and socket state, thorn sweep and snag, judgement text)? [Spec §US4 AC3; Clarifications Q4]
- [x] CHK003 Is the world layout given in numbers (1/8 per cell, 1/32 per height unit, depths of every part)? [Spec
  §FR-002; Clarifications Q1; plan research D2]
- [x] CHK004 Is every mesh of every part given with its sizes and the shared builder it comes from? [Spec
  §Clarifications Q2; plan research D3]
- [x] CHK005 Are the detail rows of all four tiers stated with every count? [Spec §Clarifications Q3]
- [x] CHK006 Are the refused inputs, their order and their reason code listed? [Spec §FR-R03G1004-012; Edge Cases;
  plan research D6]
- [x] CHK007 Is every new and edited file listed, and the decision on lifted helpers recorded? [Spec §Proposed files —
  fixed: the list named only the garden's files; it now names `MinimumSpan.swift`, `MeshPlacement+DialMark.swift`,
  their tests, the Core's `profile` and its test, the Polar Waveglass adoption, the API baseline and the Polar
  Waveglass manifest]
- [x] CHK008 Is the source of every membrane cell height named, without a second copy of the height rule? [Spec
  §FR-004; Rejection — fixed: it now names the Core's `StandingWaveGardenField.profile`; plan research D1]

## Clarity
- [x] CHK009 Is the membrane between cells defined exactly (every integer position at its rule height, 0 at both
  bounds, straight between neighbours)? [Spec §FR-004; Clarifications Q2]
- [x] CHK010 Are "inSocket" and "snagged" defined exactly (lo ≤ height ≤ hi; the rise min(0, h) … max(0, h) meets
  lo … hi)? [Spec §US4 AC3; data-model.md]
- [x] CHK011 Is the seed's rise defined for every height, including 0 (bead only) and negative heights (downward)?
  [Spec §FR-006; Edge Cases; Clarifications Q2]
- [x] CHK012 Is what may change after one dial step stated part by part? [Spec §US1 AC3; FR-R03G1004-010]
- [x] CHK013 Is the digest defined byte for byte (header, part lines, record format, judgement line)? [Spec
  §FR-R03G1004-011; Clarifications Q4; plan research D4]

## Consistency
- [x] CHK014 Do the part counts of the edge cases match the part rule (swg-001: 6 parts; swg-100: 12; rules maximum:
  13)? [Spec §Edge Cases; §Limits]
- [x] CHK015 Do the scale, depths, minimum lengths (sockets 0.08, thorns 0.06) and the thorn depth step
  (0.001 · thorn) agree between spec, research and contract? [Spec §Clarifications Q1, Q2; plan research D2, D3;
  contracts/scene.md]
- [x] CHK016 Do the reason code and error cases agree between FR-012, the contract and the data model? [Spec
  §FR-R03G1004-012; contracts/scene.md; data-model.md]
- [x] CHK017 Is the reuse list of the spec the same as the plan's dependencies? [Spec §Rejection — fixed with CHK008;
  plan §Technical Context]
- [x] CHK018 Is the rules-maximum fixture possible under the Core's 1,000,000-setting cap? [Spec §Clarifications Q3 —
  fixed: "5 beds of mode 6 adjustable" with 4 walls of 8 positions exceeds the cap; it now reads three adjustable
  beds (8⁴ · 6³ = 884,736); plan §Fixtures]

## Scenario and edge-case coverage
- [x] CHK019 Are the smooth-sine counterexample, the one-height socket and thorn, and the rise through a thorn covered
  with real curriculum cases (swg-002, swg-015, swg-062, swg-098)? [Spec §Counterexamples 1 … 3]
- [x] CHK020 Are a seed on a wall, a seed at a node and a seed below the ground line covered? [Spec §Edge Cases]
- [x] CHK021 Is a `certifiedImpossible` level covered (records still physical, judgement "impossible")? [Spec §Edge
  Cases]
- [x] CHK022 Is the over-budget path (step down, record, refuse past the last row) covered? [Spec §US2 AC3;
  FR-R03G1004-008]
- [x] CHK023 Are context loss and memory warning covered with the CPU scene kept? [Spec §Edge Cases; FR-R03G1004-011]

## Accessibility and UX clarity
- [x] CHK024 Are fixed and adjustable walls and modes, seeds, sockets and thorns distinguishable without colour?
  [Spec §Accessibility; FR-004, FR-005; Clarifications Q2]
- [x] CHK025 Is it stated which later features own controls, cues, Reduce Motion, emissive crest lines and the
  interference heightfield? [Spec §UI; §Accessibility; Canonical overrides]

## Determinism, portability, memory and performance
- [x] CHK026 Is the scene a pure function with no time, randomness, GPU or UIKit input? [Spec §FR-R03G1004-001]
- [x] CHK027 Is platform equality of digests measurable (5 named levels, 3 platforms), and numeric exactness of
  positions addressed? [Spec §SC-R03G1004-005; plan research D9]
- [x] CHK028 Is GLSL ES 3.00 portability addressed (no new GLSL; the shared program)? [Spec §Portability]
- [x] CHK029 Is memory bounded by a number per tier and for the cache (256 membrane and wall parts per row)? [Spec
  §Memory; plan §Memory budget]
- [x] CHK030 Is the host timing target measurable and kept off CI assertions, with device timing deferred? [Spec
  §SC-R03G1004-008]

## Testing and evidence
- [x] CHK031 Does every success criterion name its population (800 scenes, 5 stills per runtime, ≥ 5 refusals)?
  [Spec §SC-R03G1004-001 … 008]
- [x] CHK032 Are the evidence types named: command exits by run-check, replay digests, GL stills with SHA-256, the
  simulator runs, the unchanged Polar Waveglass digests, and device samples only after the lock? [Spec §SC-005,
  SC-006; Exit gates — fixed: the adoption's proof and the Core profile's test added; plan §Test plan]
- [x] CHK033 Is the bit-identity of the Polar Waveglass adoption argued from exact arithmetic, not assumed? [plan
  research D0]

## Reuse, licensing, originality, paid content, privacy, no-ads
- [x] CHK034 Is the duplicate rejection rule stated and each lift decision recorded with its copy check? [Spec
  §Rejection; plan research D0]
- [x] CHK035 Is every mesh code-generated with no asset, font, model or third-party code? [Spec §Originality]
- [x] CHK036 Is entitlement left to the shared purchase controller and the feature free of network, tracking and ads?
  [Spec §Paid content; Canonical overrides]

## Notes
- `/speckit-implement` reads these markers and does not change them.
- Gaps fixed while evaluating (2026-12-25): the proposed-files list and the rejection rule now record the plan's two
  lifts, the Polar Waveglass adoption and the Core's `profile` (CHK007, CHK008, CHK017); the exit gates name the
  adoption's proof (CHK032); the rules-maximum estimate keeps under the setting cap (CHK018).
