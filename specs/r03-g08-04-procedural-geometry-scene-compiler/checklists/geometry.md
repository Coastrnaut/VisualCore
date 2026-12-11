# Requirements Quality Checklist: R03-G08-04 — Phase Prism scene compiler

**Purpose**: Unit tests for the requirements of R03-G08-04. Areas: completeness, UX clarity, accessibility, GLSL ES
3.00 portability, determinism, memory, performance, licensing, originality, paid content, privacy, no-ads, and testing
and evidence.
**Created**: 2026-12-10
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-10
under the owner's standing delegation. Where an item failed, the specification was corrected first, and the
correction is named. A checked box is never evidence of a property: each one is proven by the command in
quickstart.md and its run-check record.

## Completeness
- [x] CHK001 Are all part kinds, their order and their counts per level stated (frame, chambers in index order,
  sources and lights in packet order, rings, cages when present)? [Spec §US1 AC1; FR-R03G0804-001; Edge Cases]
- [x] CHK002 Is every record a part carries named with its source in the crystal (seen phases, readout numerators,
  ring fullness, cage lighting, judgement text)? [Spec §US4 AC3; Clarifications Q4]
- [x] CHK003 Is the world layout given in numbers for lanes, rows, packet depths and the back plane? [Spec §FR-002;
  Clarifications Q1; plan research D1]
- [x] CHK004 Is every mesh of every part given with its sizes and the shared builder it comes from? [Spec
  §Clarifications Q2; plan research D2]
- [x] CHK005 Are the detail rows of all four tiers stated with every segment count? [Spec §Clarifications Q3]
- [x] CHK006 Are the refused inputs and their reason code listed? [Spec §FR-R03G0804-012; Edge Cases]
- [x] CHK007 Is every new file listed, and the decision on lifted helpers recorded? [Spec §Proposed files — fixed:
  the list named an undecided VisualCore helper and a CI edit the existing filter makes unnecessary]

## Clarity
- [x] CHK008 Is the light size a stated function of the exact numerator with a stated minimum? [Spec §FR-006;
  Clarifications Q2; plan research D3]
- [x] CHK009 Is "full" for a ring defined exactly (numerator equal to 4^layer)? [Spec §US4 AC3; Clarifications Q4]
- [x] CHK010 Is the pointer direction defined for each of the four dials? [Spec §Clarifications Q2]
- [x] CHK011 Is what may change after one dial step stated part by part? [Spec §US1 AC3; FR-R03G0804-010]
- [x] CHK012 Is the digest defined byte for byte (header, part lines, record format)? [Spec §FR-R03G0804-011;
  Clarifications Q4; plan research D4]

## Consistency
- [x] CHK013 Do the part counts of the edge cases match the part rule (pp-001: 5 parts; rules maximum: 33)?
  [Spec §Edge Cases; §Limits]
- [x] CHK014 Do the packet spacing, ring sizes and hub position agree between spec, research and contract after the
  plan amendment? [Spec §Clarifications Q1, Q2; plan research D1; contracts/scene.md]
- [x] CHK015 Do the reason code and error cases agree between FR-012, the contract and the data model? [Spec
  §FR-R03G0804-012; contracts/scene.md; data-model.md]
- [x] CHK016 Is the reuse list of the spec the same as the plan's dependencies? [Spec §Canonical overrides; plan
  §Technical Context]

## Scenario and edge-case coverage
- [x] CHK017 Are a dark facet, the dimmest lit facet and a facet lit by several packets covered? [Spec §Edge Cases;
  §Counterexamples 1, 3]
- [x] CHK018 Are a chamber of arm 0, a fixed chamber and a one-harmonic packet covered? [Spec §Edge Cases; §US3 AC2]
- [x] CHK019 Is a `certifiedImpossible` level covered (records still physical, judgement "impossible")? [Spec §Edge
  Cases]
- [x] CHK020 Is the over-budget path (step down, record, refuse past the last row) covered? [Spec §US2 AC3;
  FR-R03G0804-008]
- [x] CHK021 Are context loss and memory warning covered with the CPU scene kept? [Spec §Edge Cases; FR-R03G0804-011]

## Accessibility and UX clarity
- [x] CHK022 Are chamber kind, arm length, dial, harmonic and packet distinguishable without colour? [Spec
  §Accessibility; §Counterexample 2; FR-004, FR-005]
- [x] CHK023 Is it stated which later features own controls, cues, Reduce Motion and emissive light? [Spec §UI;
  §Accessibility; Canonical overrides]

## Determinism, portability, memory and performance
- [x] CHK024 Is the scene a pure function with no time, randomness, GPU or UIKit input? [Spec §FR-R03G0804-001]
- [x] CHK025 Is platform equality of digests measurable (5 named levels, 3 platforms)? [Spec §SC-R03G0804-005]
- [x] CHK026 Is GLSL ES 3.00 portability addressed (no new GLSL; the shared program)? [Spec §Portability]
- [x] CHK027 Is memory bounded by a number per tier and for the cache? [Spec §Memory; plan §Memory budget]
- [x] CHK028 Is the host timing target measurable and kept off CI assertions, with device timing deferred? [Spec
  §SC-R03G0804-008]

## Testing and evidence
- [x] CHK029 Does every success criterion name its population (800 scenes, 5 stills per runtime, ≥ 5 refusals)?
  [Spec §SC-R03G0804-001 … 008]
- [x] CHK030 Are the evidence types named: command exits by run-check, replay digests, GL stills with SHA-256, the
  simulator runs, and device samples only after the lock? [Spec §SC-005, SC-006; Exit gates; plan §Test plan]

## Reuse, licensing, originality, paid content, privacy, no-ads
- [x] CHK031 Is the duplicate rejection rule stated and the lift decision recorded with its copy check? [Spec
  §Rejection; plan research D0]
- [x] CHK032 Is every mesh code-generated with no asset, font, model or third-party code? [Spec §Originality]
- [x] CHK033 Is entitlement left to the shared purchase controller and the feature free of network, tracking and ads?
  [Spec §Paid content; Canonical overrides]

## Notes
- `/speckit-implement` reads these markers and does not change them.
- Gaps fixed while evaluating (2026-12-10): the proposed-files list and the clarification on the cage and marks now
  record the plan's copy-check decision (CHK007, CHK031).
