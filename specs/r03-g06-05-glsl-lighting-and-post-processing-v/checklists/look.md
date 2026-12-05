# Requirements Quality Checklist: R03-G06-05 — Gradient Locksmith lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G06-05, modelled on R03-G05-05's look.md. It covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared-code reuse, and testing and evidence.
**Created**: 2026-12-05
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-05 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the lighting model of every part class stated (key light, ambient, specular, and the tint, rim,
  sheen or emission of glass, silver, gold, stem, ring, dim, belt, open and closed hub, and the backdrop)? [Spec
  §FR-001, FR-002, FR-005, FR-006; research D2; data-model.md §LockShading]
- [x] CHK002 Is every part kind of R03-G06-04 assigned a class, including handles, teeth, peg stems and the hub in
  both states? [Spec §FR-002, clarification 2; research D2]
- [x] CHK003 Is every look field named with type and range, and are the tier values given? [Spec §Input schema;
  data-model.md §LockLook]
- [x] CHK004 Is the canonical encoding of the look table defined (header, constants line, one line per tier, number
  format) so its digest can be pinned? [Spec §FR-009; research D8; data-model.md §LockLookTable]
- [x] CHK005 Are all refusals named with validation order and reason code (tier, non-finite, ranges, amplitude sum,
  beat period, backdrop, glow; codes)? [Spec §FR-012; research D5; data-model.md §LockLookError]
- [x] CHK006 Are the failure paths of the drawing stated (shader build or draw failure, codes that cannot be built,
  glow over quota, context loss)? [Spec §Edge Cases, FR-011; plan §Boundary APIs]
- [x] CHK007 Are the entities' descriptions consistent between spec, clarifications and data model? [Spec §Key
  Entities — corrected 2026-12-05: `LockPartCodes` described codes "from angle and radius band", contradicting
  clarification 1; now runs by merge order and exact counts]

## UX clarity

- [x] CHK008 Is the meaning of each visual element for the player stated (blocks tinted by their spoke's hue, held
  pegs as light rings in the outer hue, dim pegs showing the asked-for hue, belt pulse direction, open hub)? [Spec
  §Product meaning]
- [x] CHK009 Is the head ring that glows defined exactly (y ≥ 0.27 between stem top 0.26 and head bottom 0.28)?
  [Spec clarification 2; plan §Numeric stability]
- [x] CHK010 Is the visual difference between held and unheld pins quantified (emissive ring above the threshold
  versus whole colour ≤ 0.25 without emission)? [Spec §FR-005; US3 AC2; SC-004]
- [x] CHK011 Is the luminance hierarchy measurable (open hub > held peg > glass > metal > backdrop)? [Spec §SC-002;
  US1 AC1]
- [x] CHK012 Is the backdrop bounded so it cannot lift the black (below 5 % luminance, channels ≤ 0.05)? [Spec
  §FR-006, SC-005; data-model.md]
- [x] CHK013 Is the pre-mortem for chromatic visual complexity given mitigations and an early warning? [plan
  §Pre-mortem]

## Accessibility and safety

- [x] CHK014 Is the photosensitive limit defined as a measurable rule (8 × 8 regions, 60-frame windows, at most 3
  flashes, swing 0.1, darker 0.8)? [Spec §US4 AC2, SC-006; research D7]
- [x] CHK015 Are Reduce Motion (beat held, byte-equal frames) and Reduce Flashing (glow halved, flash limit pass)
  stated with measurable outcomes? [Spec §US4 AC3, SC-006]
- [x] CHK016 Do wheel kind and pin state stay readable without colour (heights, handles, teeth; brightness)? [Spec
  §Accessibility]
- [x] CHK017 Is the per-frame change of the belt pulse bounded by arithmetic? [Spec §Pulse and rhythm; research D6]

## Determinism and truth

- [x] CHK018 Are hues and states required to read the core only (`shown`, `judge`, `isOpen`) with drawing never
  changing the play fingerprint? [Spec §FR-003, FR-004, FR-010; SC-003, SC-004]
- [x] CHK019 Is the beat defined from the frame index, never wall-clock time, with replay consistency stated? [Spec
  §FR-005; §Replay; counterexample 3]
- [x] CHK020 Is the look digest required equal on host and both simulators? [Spec §FR-009, SC-007]
- [x] CHK021 Are the codes' exactness and ranges stated consistently for the level format? [Spec §Part codes, §Limits,
  §Impossible states — corrected 2026-12-05: "at most 10 pins, codes 0 … 15" covered only the curriculum, while the
  level format allows 60 pins; pins now use code ÷ 64 (codes 0 … 60), wheels code ÷ 16 (0 … 12); research D3]
- [x] CHK022 Are the edge cases consistent with the level format? [Spec §Edge Cases — corrected 2026-12-05: "a pin
  whose δ is 0" cannot occur (δ 1 … 11), replaced by δ 11; the 3-sector case said codes follow from the angle,
  contradicting clarification 1, now merge order]

## Glow, tiers and governor

- [x] CHK023 Is the glow configured only through the shared setting with a soft start above every non-emissive cap
  (0.275 > 0.25)? [Spec §FR-008; research D2]
- [x] CHK024 Is each tier's content stated (tier 3 without glow, pulse and sheen; hues, pin states, open hub and
  backdrop on every tier)? [Spec §FR-009, US5 AC1]
- [x] CHK025 Is the tier source the shared governor, unchanged? [Spec §FR-009, US5 AC2]
- [x] CHK026 Is glow memory bounded at the largest view against the shared quota? [Spec §Edge Cases, §Memory]

## Memory and performance

- [x] CHK027 Is the frame's memory budgeted per object and released on a memory warning? [Spec §Memory; plan
  §Technical Context]
- [x] CHK028 Is the host test time bounded (twin grids and the 200-scene sweep under 5 s)? [plan §Technical Context]
- [x] CHK029 Are frame time and GPU cost deferred to the device campaign and never claimed from the simulator?
  [Spec §SC-008; §Assumptions]
- [x] CHK030 Is the uniform load bounded within GLSL ES 3.0 limits (60 + 12 floats beside the light and look)?
  [research D4]

## Context ownership

- [x] CHK031 Are GPU programs, coded copies, backdrop and glow targets required to belong to their context and be
  rebuilt or released on loss, resize and memory warning, with no leaks? [Spec §FR-011; plan §Context lifecycle]
- [x] CHK032 Is the fallback to the Lambert drawing required with a recorded reason? [Spec §FR-011; Edge Cases]

## Portability, licensing, paid content, privacy

- [x] CHK033 Is GLSL portability limited to ES 3.0 through the shared expansion without new extensions? [Spec
  §Portability]
- [x] CHK034 Are originality and licensing stated (code only, no assets or third-party shaders)? [Spec §Originality]
- [x] CHK035 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Shared reuse

- [x] CHK036 Are the reused shared pieces listed so none is forked (lighting, surface, hue, wave, radial, encoding,
  governor, glow, lit drawing, emissive pass, flash limit, flash counter)? [Spec §Canonical overrides; §Rejection as
  a duplicate]
- [x] CHK037 Is the lift named with package, signature and semantics (`VertexCode` in VisualCoreScenes with
  `vc_vertexCode` in `vc/code.glsl`)? [Spec clarification 5; research D1; contracts/look.md]
- [x] CHK038 Is the adoption by Color Alchemy Spires required and provable (host code tests and lit stills' SHA-256
  unchanged; the GLSL decode gated on that)? [Spec §FR-012, SC-007; research D1]

## Stills, parity and evidence

- [x] CHK039 Are the parity grid, tolerance and runtimes stated for every class, the backdrop and the shared decode?
  [Spec §FR-007, SC-001; contracts/look.md]
- [x] CHK040 Are the stills named (levels, offsets, beat, tier, size, path) with the runtime tolerance? [Spec §US5
  AC3, SC-008; clarification 4; research D7]
- [x] CHK041 Are the evidence types named: command exit (run-check), independent replay proof (recompile per replay
  step, hues and states against the core), final render screenshots (PNG with SHA-256), source hash (commit),
  simulator result (the xcodebuild run log), and later signed device samples? [Spec §Exit gates; SC-003, SC-008;
  quickstart.md]
- [x] CHK042 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks tick only
  after a reproduced run-check]
