# Requirements Quality Checklist: R03-G07-05 — Bessel Fountain lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G07-05, modelled on R03-G06-05's look.md. It covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared-code reuse, and testing and evidence.
**Created**: 2026-12-06
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-06 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the lighting model of every twin class stated (water, rising water, metal, passed and dim crown,
  clear and touched lid, mode bead, positive and negative level bead, used and unused tile, and the backdrop)? [Spec
  §FR-001, FR-002, FR-005, FR-006, FR-007; research D2]
- [x] CHK002 Is every part of R03-G07-04 assigned a program class (rim, emitter, pump, crowns, lids, sheet,
  backdrop), including the emitter stand, the ring-0 crown column and the unused tiles? [Spec clarification 3;
  research D2, D3]
- [x] CHK003 Is every look field named with type and range, and are the tier values given? [Spec §Input schema;
  data-model.md §FountainLook]
- [x] CHK004 Is the canonical encoding of the look table defined (header "bf-look 1", constants line, one line per
  tier, shared `LookEncoding`) so its digest can be pinned? [Spec §FR-010; research D8]
- [x] CHK005 Are all refusals named with validation order and reason code (tier, fields in order, shared light,
  glow and backdrop refusals, amplitude sum, beat period, backdrop channels; `r3-g07.look`)? [Spec §FR-012; research
  D5]
- [x] CHK006 Are the failure paths of the drawing stated (shader build failure to the flat drawing, codes that cannot
  be built, glow over quota, context loss)? [Spec §Edge Cases, FR-011; plan §Context lifecycle]
- [x] CHK007 Are the limits consistent with the part codes? [Spec §Limits — corrected 2026-12-06: "5 mode beads and
  L level beads each" left the level-bead count open, while clarification 1 fixes at most 1 + 5 + 3 codes; now "at
  most 5 mode beads and 3 level beads each"]

## UX clarity

- [x] CHK008 Is the meaning of each visual element for the player stated (height glow as terraces, outward ripple,
  gold passed crowns, amber touched lids, bead signs by shape and colour, used pump tiles, rising blaze)? [Spec
  §Product meaning]
- [x] CHK009 Is the height glow defined exactly (t from the world height over the level's reach, gain glowBase +
  glowSpan · t, rising gain, ripple gain)? [Spec clarification 2, §Height glow; research D10]
- [x] CHK010 Is the visual difference between passed and unpassed crowns quantified (emission above the threshold
  versus whole colour ≤ 0.25 without emission)? [Spec §FR-005; US3 AC2; SC-004]
- [x] CHK011 Is the luminance hierarchy measurable and consistent across spec and research? [Spec §US1 AC1, SC-002;
  research D2 — corrected 2026-12-06: the order said sheet > passed crown, which contradicts the not-rising sheet
  being held below the glow threshold while passed crowns exceed it; now passed crown > sheet > beads > metal >
  backdrop in US1, SC-002 and D2; US1 AC3 also fixes the ripple gain, since a ripple crest could otherwise make a
  lower place brighter]
- [x] CHK012 Is the backdrop bounded so it cannot lift the black (below 5 % luminance, channels ≤ 0.05)? [Spec
  §FR-007, SC-005; Input schema]
- [x] CHK013 Is the pre-mortem for wave-mathematics visual complexity given mitigations and an early warning? [plan
  §Pre-mortem]

## Accessibility and safety

- [x] CHK014 Is the photosensitive limit defined as a measurable rule (8 × 8 regions, 60-frame windows, at most 3
  flashes, swing 0.1, darker 0.8, one 480-frame period)? [Spec §US4 AC2, SC-006; research D7]
- [x] CHK015 Are Reduce Motion (beat held, byte-equal frames) and Reduce Flashing (glow halved, flash limit pass)
  stated with measurable outcomes? [Spec §US4 AC3, SC-006]
- [x] CHK016 Do emitter kinds, bead signs and crown states stay readable without colour (stands, spheres, discs;
  brightness)? [Spec §Accessibility]
- [x] CHK017 Is the per-frame change of the ripple bounded by arithmetic? [research D6]

## Determinism and truth

- [x] CHK018 Are heights and states required to read the core only (`heights`, `judge`, `rises`) with drawing never
  changing the play fingerprint? [Spec §FR-004, FR-011; US2 AC1, US3 AC1; SC-003, SC-004]
- [x] CHK019 Is the beat defined from the frame index, never wall-clock time, with replay consistency stated? [Spec
  §FR-003; §Replay; counterexample 3]
- [x] CHK020 Is the look digest required equal on host and both simulators? [Spec §FR-010, SC-007]
- [x] CHK021 Are the codes' exactness and ranges stated for every coded part (crowns ≤ 17 at scale 32, slabs ≤ 8,
  emitter ≤ 9 codes, tiles ≤ 12 at scale 16) with a mismatch as a named edge case? [Spec clarification 1, §Part
  codes, §Edge Cases; research D3]
- [x] CHK022 Are the edge cases consistent with the level format (no lids, all heights 0, troughs, ring-0 column,
  merged slabs, fixed slots, full and empty pump)? [Spec §Edge Cases]

## Glow, tiers and governor

- [x] CHK023 Is the glow configured only through the shared setting with a soft start above every non-emissive cap
  (0.275 > 0.25), and does the rising threshold sit between the not-rising and rising sheet peaks? [Spec §FR-009,
  FR-005; research D2, D10]
- [x] CHK024 Is each tier's content stated (tier 3 without glow, ripple and sheen; height glow, states, rising blaze
  and backdrop on every tier)? [Spec §FR-010, US5 AC1]
- [x] CHK025 Is the tier source the shared governor, unchanged? [Spec §FR-010, US5 AC2]
- [x] CHK026 Is glow memory bounded at the largest view against the shared quota? [Spec §Edge Cases, §Memory]

## Memory and performance

- [x] CHK027 Is the frame's memory budgeted per object and released on a memory warning, consistently between spec
  and plan? [Spec §Memory; plan §Technical Context — corrected 2026-12-06: the spec counted only the coded copies
  (under 1 MB) and left out the sheet's ramped copy, which the plan budgets (under 1.5 MB); the spec now names the
  ramped copy with the plan's bound]
- [x] CHK028 Is the host test time bounded and consistent with the twin's classes? [plan §Technical Context —
  corrected 2026-12-06: "7 classes × 4,096 cells" named the program classes; the twin has 12 classes and the
  backdrop (research D2); now "12 twin classes and the backdrop × 4,096 cells" under 10 s]
- [x] CHK029 Are frame time and GPU cost deferred to the device campaign and never claimed from the simulator?
  [Spec §SC-008; §Assumptions]
- [x] CHK030 Is the uniform load bounded within GLSL ES 3.0 limits (17 crown and 8 lid floats beside the light, look,
  glow, pump, emitter and beat)? [research D4; plan §Technical Context]

## Context ownership

- [x] CHK031 Are GPU programs, coded and ramped copies' buffers, backdrop and glow targets required to belong to their
  context and be rebuilt or released on loss, resize and memory warning, with no leaks? [Spec §FR-011; plan §Context
  lifecycle]
- [x] CHK032 Is the fallback to the flat R03-G07-04 drawing required with a recorded reason? [Spec §FR-011; Edge
  Cases]

## Portability, licensing, paid content, privacy

- [x] CHK033 Is GLSL portability limited to ES 3.0 through the shared expansion without new extensions? [Spec
  §Portability]
- [x] CHK034 Are originality and licensing stated (code only, no assets or third-party shaders)? [Spec §Originality]
- [x] CHK035 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Shared reuse

- [x] CHK036 Are the reused shared pieces listed so none is forked (lighting, glass, rim emission, part code, wave,
  radial, encoding, governor, glow, lit drawing and lifecycle, emissive pass, flash limit, flash counter, still
  probes)? [Spec §Canonical overrides; §Rejection as a duplicate]
- [x] CHK037 Is the lift named with package, signature and semantics (`MeshHeightRamp` in VisualCoreScenes,
  `ramped(_:axis:plane:scale:)`, 0.5 for a scale ≤ 0, uv.y kept, no GLSL twin needed)? [Spec clarification 5;
  research D1; contracts/look.md]
- [x] CHK038 Is the adoption by Ripple Clockwork required and provable (its scene digests and lit stills' SHA-256
  unchanged; else the inline loop stays with a recorded reason)? [Spec §FR-012, SC-007; research D1]

## Stills, parity and evidence

- [x] CHK039 Are the parity grid, tolerance and runtimes stated for every twin class and the backdrop? [Spec §FR-008,
  SC-001; contracts/look.md]
- [x] CHK040 Are the stills named (levels, settings, beat, tier, size, path) with the runtime tolerance, and are the
  dim-crown and touched-lid checks' cases and fallback fixed? [Spec §US5 AC3, SC-008; clarification 4; research D7]
- [x] CHK041 Are the evidence types named: command exit (run-check), independent replay proof (recompile per replay
  step, heights and states against the core), final render screenshots (PNG with SHA-256), source hash (commit),
  simulator result (the xcodebuild run log), and later signed device samples? [Spec §Exit gates; SC-003, SC-008;
  quickstart.md]
- [x] CHK042 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks tick only
  after a reproduced run-check]
