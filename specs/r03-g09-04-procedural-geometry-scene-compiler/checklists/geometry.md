# Requirements Quality Checklist: R03-G09-04 — Polar Waveglass scene compiler

**Purpose**: Unit tests for the requirements of R03-G09-04. Areas: completeness, UX clarity, accessibility, GLSL ES
3.00 portability, determinism, memory, performance, licensing, originality, paid content, privacy, no-ads, and testing
and evidence.
**Created**: 2026-12-11
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-11
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are all part kinds, their order and their counts per level stated (frame, disk, rim, lenses in index
  order, gates, shards when present)? [Spec §US1 AC1; FR-R03G0904-001; Edge Cases]
- [x] CHK002 Is every record named with its source in the rim (radii, crests, dials and flags, gate radius, crest and
  holding, shard sweep and crossing, judgement text)? [Spec §US4 AC3; Clarifications Q4]
- [x] CHK003 Is the world layout given in numbers (scale 1/64, spoke angles, hub row, depths)? [Spec §FR-002;
  Clarifications Q1; plan research D2]
- [x] CHK004 Is every mesh of every part given with its sizes and the shared builder it comes from? [Spec
  §Clarifications Q2; plan research D3]
- [x] CHK005 Are the detail rows of all four tiers stated with every count? [Spec §Clarifications Q3]
- [x] CHK006 Are the refused inputs, their order and their reason code listed? [Spec §FR-R03G0904-012; Edge Cases;
  plan research D6]
- [x] CHK007 Is every new and edited file listed, and the decision on lifted helpers recorded? [Spec §Proposed files —
  fixed: the list said "only if the copy check finds"; it now names `MeshOutline+Polar.swift`, its tests, the crown
  adoption, the API baseline and the Harmonic Archipelago manifest]

## Clarity
- [x] CHK008 Is the rim between spokes defined exactly (radius linear in angle, spoke points exact)? [Spec §FR-004;
  Clarifications Q2; plan research D1]
- [x] CHK009 Are "crest", "holds" and "crossed" defined exactly (strictly above both neighbours; crest with radius in
  lo … hi; sweep meets lo … hi)? [Spec §US4 AC3; data-model.md]
- [x] CHK010 Is the twist pointer's direction defined for every twist (15° · twist)? [Spec §FR-006; Clarifications Q2]
- [x] CHK011 Is what may change after one dial step stated part by part? [Spec §US1 AC3; FR-R03G0904-010]
- [x] CHK012 Is the digest defined byte for byte (header, part lines, record format, judgement line)? [Spec
  §FR-R03G0904-011; Clarifications Q4; plan research D4]

## Consistency
- [x] CHK013 Do the part counts of the edge cases match the part rule (pw-001: 5 parts; rules maximum and pw-090: 9)?
  [Spec §Edge Cases; §Limits]
- [x] CHK014 Do the scale, depths, minimum post length and band width agree between spec, research and contract after
  the plan amendment (shard depth 0.09 + 0.0005 · shard)? [Spec §Clarifications Q1, Q2; plan research D2, D3;
  contracts/scene.md]
- [x] CHK015 Do the reason code and error cases agree between FR-012, the contract and the data model? [Spec
  §FR-R03G0904-012; contracts/scene.md; data-model.md]
- [x] CHK016 Is the reuse list of the spec the same as the plan's dependencies? [Spec §Rejection — fixed: it now
  records the lift and the shared `annularSector`; plan §Technical Context]

## Scenario and edge-case coverage
- [x] CHK017 Are a rim with no crest, a plateau and the smoothing counterexample covered? [Spec §Edge Cases;
  §Counterexamples 1, 3]
- [x] CHK018 Are a one-radius gate window, narrow and touching shard bands, and windows beyond the rim covered? [Spec
  §Edge Cases; §US3 AC2; Counterexample 2; plan research D3]
- [x] CHK019 Is a `certifiedImpossible` level covered (records still physical, judgement "impossible")? [Spec §Edge
  Cases]
- [x] CHK020 Is the over-budget path (step down, record, refuse past the last row) covered? [Spec §US2 AC3;
  FR-R03G0904-008]
- [x] CHK021 Are context loss and memory warning covered with the CPU scene kept? [Spec §Edge Cases; FR-R03G0904-011]

## Accessibility and UX clarity
- [x] CHK022 Are petals, amplitude, twist and their fixed or adjustable state distinguishable without colour? [Spec
  §Accessibility; FR-006; Clarifications Q2]
- [x] CHK023 Is it stated which later features own controls, cues, Reduce Motion, glass and emissive light? [Spec
  §UI; §Accessibility; Canonical overrides]

## Determinism, portability, memory and performance
- [x] CHK024 Is the scene a pure function with no time, randomness, GPU or UIKit input? [Spec §FR-R03G0904-001]
- [x] CHK025 Is platform equality of digests measurable (5 named levels, 3 platforms), and the trigonometry's
  platform equality addressed? [Spec §SC-R03G0904-005; plan research D9]
- [x] CHK026 Is GLSL ES 3.00 portability addressed (no new GLSL; the shared program)? [Spec §Portability]
- [x] CHK027 Is memory bounded by a number per tier and for the cache? [Spec §Memory — fixed: the lens cache is now
  capped at 256 parts per row; plan §Memory budget]
- [x] CHK028 Is the host timing target measurable and kept off CI assertions, with device timing deferred? [Spec
  §SC-R03G0904-008]

## Testing and evidence
- [x] CHK029 Does every success criterion name its population (800 scenes, 5 stills per runtime, ≥ 5 refusals)?
  [Spec §SC-R03G0904-001 … 008]
- [x] CHK030 Are the evidence types named: command exits by run-check, replay digests, GL stills with SHA-256, the
  simulator runs, the unchanged Harmonic Archipelago digests, and device samples only after the lock? [Spec §SC-005,
  SC-006; Exit gates — fixed: the adoption's proof added; plan §Test plan]

## Reuse, licensing, originality, paid content, privacy, no-ads
- [x] CHK031 Is the duplicate rejection rule stated and the lift decision recorded with its copy check? [Spec
  §Rejection; plan research D0]
- [x] CHK032 Is every mesh code-generated with no asset, font, model or third-party code? [Spec §Originality]
- [x] CHK033 Is entitlement left to the shared purchase controller and the feature free of network, tracking and ads?
  [Spec §Paid content; Canonical overrides]

## Notes
- `/speckit-implement` reads these markers and does not change them.
- Gaps fixed while evaluating (2026-12-11): the proposed-files list, the rejection rule and clarification 5 now
  record the plan's lift decision (CHK007, CHK016); the exit gates name the adoption's proof (CHK030); the memory
  limit caps the lens cache (CHK027).
