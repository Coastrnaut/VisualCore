# Requirements Quality Checklist: R03-G05-05 — Color Alchemy Spires lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G05-05, modelled on R03-G04-05's look.md. It covers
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
  sheen or emission of stone, glass, tip, rock, beam, emitter, receiver and the backdrop)? [Spec §FR-001, FR-002,
  FR-005, FR-006; research D3; data-model.md §SpireShading]
- [x] CHK002 Is every part kind of R03-G05-04 assigned a class, including the tray's pads and discs? [Spec §FR-002 —
  corrected 2026-12-05: "the tray" lit as stone conflicted with its glass discs; now "the tray's pads", discs glass;
  research D4]
- [x] CHK003 Is every look field named with type and range, and are the tier values given? [Spec §Input schema;
  data-model.md §SpireLook]
- [x] CHK004 Is the canonical encoding of the look table defined (header, constants line, one line per tier, number
  format) so its digest can be pinned? [Spec §FR-009; research D10; data-model.md §SpireLookTable]
- [x] CHK005 Are all refusals named with validation order and reason code (tier, non-finite, ranges, amplitude sum,
  beat period, backdrop, glow; codes)? [Spec §FR-012; research D7; data-model.md §SpireLookError]
- [x] CHK006 Are the failure paths of the drawing stated (shader build or draw failure, codes that cannot be built,
  glow over quota, context loss)? [Spec §Edge Cases, FR-011; plan §Boundary APIs]
- [x] CHK007 Are the entities' names consistent between spec and data model? [Spec §Key Entities — corrected
  2026-12-05: the per-beam uniforms are `SpireBeamUniforms`; `SpireBeamShading` keeps the segment rule and copies]

## UX clarity

- [x] CHK008 Is the meaning of each visual element for the player stated (glass lenses tinted by their turn, beam
  segments in their hue, receivers in the target hue, solved beams glowing, unsolved dim)? [Spec §Product meaning]
- [x] CHK009 Is the position of a hue turn defined exactly (at the cell centre, from the arc-length span)? [Spec
  §FR-003, §Segments; clarification 2; research D5]
- [x] CHK010 Is the visual difference between held and unheld beams quantified (emissive core above the threshold
  versus whole colour ≤ 0.25 without emission)? [Spec §FR-005; clarification 3; SC-004]
- [x] CHK011 Is the luminance hierarchy measurable (held beam > glass > plinth > rock > backdrop, skipped classes
  counted)? [Spec §SC-002; US1 AC1]
- [x] CHK012 Is the backdrop bounded so it cannot lift the black (below 5 % luminance, channels ≤ 0.05)? [Spec
  §FR-006, SC-005; data-model.md]
- [x] CHK013 Is the pre-mortem for chromatic visual complexity given mitigations and an early warning? [plan
  §Pre-mortem]

## Accessibility and safety

- [x] CHK014 Is the photosensitive limit defined as a measurable rule (8 × 8 regions, 60-frame windows, at most 3
  flashes, swing 0.1, darker 0.8)? [Spec §US4 AC2, SC-006; research D9]
- [x] CHK015 Are Reduce Motion (beat held, byte-equal frames) and Reduce Flashing (glow halved, flash limit pass)
  stated with measurable outcomes? [Spec §US4 AC3, SC-006]
- [x] CHK016 Do kind and state stay readable without colour (side count k + 3; brightness for state)? [Spec
  §Accessibility]
- [x] CHK017 Is the per-frame change of the pulse bounded by arithmetic? [Spec §Pulse and rhythm; research D8]

## Determinism and truth

- [x] CHK018 Are hues and states required to read the field only (`trace`, `beamHolds`) with drawing never changing
  the play fingerprint? [Spec §FR-004, FR-010; SC-003, SC-004]
- [x] CHK019 Is the beat defined from the frame index, never wall-clock time, with replay consistency stated? [Spec
  §FR-005; §Replay; counterexample 3]
- [x] CHK020 Is the look digest required equal on host and both simulators? [Spec §FR-009, SC-007]
- [x] CHK021 Are the codes' exactness and the segment guard stated (multiples of 1/8; 1e-4 at a centre ring)? [plan
  §Numeric stability; research D5]

## Glow, tiers and governor

- [x] CHK022 Is the glow configured only through the shared setting with a soft start above every non-emissive cap
  (0.275 > 0.25)? [Spec §FR-008; clarification 3; research D3]
- [x] CHK023 Is each tier's content stated (tier 3 without glow, pulse and sheen; hues, tints, backdrop and states on
  every tier)? [Spec §FR-009, US5 AC1]
- [x] CHK024 Is the tier source the shared governor, unchanged? [Spec §FR-009, US5 AC2]
- [x] CHK025 Is glow memory bounded at the largest view against the shared quota? [Spec §Edge Cases, §Memory]

## Memory and performance

- [x] CHK026 Is the frame's memory budgeted per object and released on a memory warning? [Spec §Memory; plan
  §Technical Context]
- [x] CHK027 Is the host test time bounded (twin grids and the 200-scene sweep under 5 s)? [plan §Technical Context]
- [x] CHK028 Are frame time and GPU cost deferred to the device campaign and never claimed from the simulator?
  [Spec §SC-008; §Assumptions]

## Context ownership

- [x] CHK029 Are GPU programs, coded copies, backdrop and glow targets required to belong to their context and be
  rebuilt or released on loss, resize and memory warning, with no leaks? [Spec §FR-011; plan §Context lifecycle]
- [x] CHK030 Is the fallback to the Lambert drawing required with a recorded reason? [Spec §FR-011; Edge Cases]

## Portability, licensing, paid content, privacy

- [x] CHK031 Is GLSL portability limited to ES 3.0 through the shared expansion without new extensions? [Spec
  §Portability]
- [x] CHK032 Are originality and licensing stated (code only, no assets or third-party shaders)? [Spec §Originality]
- [x] CHK033 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Shared reuse

- [x] CHK034 Are the reused shared pieces listed so none is forked (lighting, surface, hue, wave, encoding, governor,
  glow, lit drawing, emissive pass, flash limit)? [Spec §Canonical overrides; §Rejection as a duplicate]
- [x] CHK035 Are the two lifts named with package, signature and semantics (`RadialGradient` with `vc/radial.glsl`;
  `FlashCounter` in VisualCoreTestSupport)? [Spec clarification 5; research D1, D2; contracts/look.md]
- [x] CHK036 Is the adoption by the four earlier lit still tests required and provable (same counts on iOS 27.2)?
  [Spec §FR-012, SC-007; research D2]

## Stills, parity and evidence

- [x] CHK037 Are the parity grid, tolerance and runtimes stated for every class and the backdrop? [Spec §FR-007,
  SC-001]
- [x] CHK038 Are the stills named (levels, stacks, beat, tier, size, path) with the runtime tolerance? [Spec §US5 AC3,
  SC-008; clarification 4; research D9]
- [x] CHK039 Are the evidence types named: command exit (run-check), independent replay proof (recompile per replay
  step, hues against the field's trace), final render screenshots (PNG with SHA-256), source hash (commit),
  simulator result (the xcodebuild run log), and later signed device samples? [Spec §Exit gates; SC-003, SC-008;
  quickstart.md]
- [x] CHK040 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks tick only
  after a reproduced run-check]
