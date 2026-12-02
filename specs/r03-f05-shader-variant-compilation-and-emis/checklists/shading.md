# Requirements Quality Checklist: R03-F05 — Round 3 surface shading

**Purpose**: Unit tests for the requirements of R03-F05 (completeness, clarity, GLSL ES 3.00 portability, determinism,
memory, performance, licensing, originality, paid content, privacy, no-ads, testing and evidence)
**Created**: 2026-12-01
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. Evaluated 2026-12-01 by the lead under the
owner's standing delegation; a failed item was corrected in the specification or plan first and the correction is
named. A checked box is never evidence of a property: each one is proven by the command in quickstart.md and its
run-check record.

## Completeness
- [x] CHK001 Is each Round 3 family's look mapped to a reused effect or a new function? [Spec §Overrides, FR-R03F05-010]
- [x] CHK002 Is the MRT deferral stated with its reason and its owner? [Spec §Overrides]
- [x] CHK003 Does every new function have a formula, an input range and an output range? [Clarifications Q1–Q2;
  contracts/shading-api.md]

## Clarity
- [x] CHK004 Is the thin-film model defined exactly (wavelengths, refraction, phase, reflectance)? [Clarifications Q1]
- [x] CHK005 Is the parity tolerance defined with its justification? [Clarifications Q3; corrected 2026-12-01 from a
  half-float target to the proven 8-bit pattern]
- [x] CHK006 Is the GLSL-clamps versus twin-throws behaviour stated? [Spec §Edge Cases, Input schema]

## GLSL ES 3.00 portability
- [x] CHK007 Are compute shaders, extensions and a second renderer excluded? [Spec §FR-R03F05-011]
- [x] CHK008 Is `highp` required and justified by R03-F02's precision evidence? [Spec §Edge Cases, Assumptions]
- [x] CHK009 Are the library limits (no own `#version`, size) stated? [Spec §FR-R03F05-008, Limits]

## Determinism
- [x] CHK010 Are inputs derived by a shared formula with no randomness? [Clarifications Q4; Spec §Replay]
- [x] CHK011 Is it stated that GPU parity is per runtime with a tolerance (not bit identity)? [Spec §Replay]

## Edge cases
- [x] CHK012 Are zero vectors, out-of-range thickness, age beyond life and invalid variant values addressed? [Spec
  §Edge Cases, FR-R03F05-007]

## Memory and performance
- [x] CHK013 Are test sizes and run times bounded (64 × 64 frames, < 30 s per class, file < 8 KiB)? [Spec §Limits]
- [x] CHK014 Is GPU cost on devices assigned to the device campaign rather than claimed from simulators? [Spec
  §Overrides]

## Licensing, originality, paid content, privacy, no-ads
- [x] CHK015 Are lookup textures and assets excluded (code-only shading)? [Clarifications Q1; Plan Constitution XIII]
- [x] CHK016 Is it stated that nothing touches purchase, advertising, data or network? [Plan Constitution VIII, XII]

## Testing and evidence
- [x] CHK017 Does each success criterion carry a count? [Spec §SC-R03F05-001…008]
- [x] CHK018 Are the evidence types named: run-check exits, GPU read-backs compared with the CPU twin (independent
  reference), compile logs of all 8 combinations, simulator result bundles; device samples later? [Plan §Tests]

## Consistency
- [x] CHK019 Do the spec, plan, contract and data model agree on names, switches and ranges? [contracts/shading-api.md,
  data-model.md]
- [x] CHK020 Is the accessibility relation stated (colour looks over R03-F08's colour-independent clues)? [Spec §Edge
  Cases]

## Notes
- `/speckit-implement` reads these markers and does not change them.
