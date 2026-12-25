# Requirements Quality Checklist: R03-G10-05 — Standing Wave Garden lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G10-05, modelled on R03-G09-05's look.md. It covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared-code reuse, and testing and evidence.
**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-25 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (evidence types: exact command exit, replay or recompile proof, GL still with SHA-256, source hash,
simulator result bundle, and later signed device samples).

## Completeness

- [x] CHK001 Is the lighting model of every part class stated (frame metal and wall marks, membranes unsolved and
  solved, adjustable walls and locks, mode marks adjustable and fixed, placed and unplaced seed, lit and dark socket,
  swept and snagged thorn, backdrop)? [Spec §FR-002 … FR-007; clarification 3; research D3]
- [x] CHK002 Is every part kind of R03-G10-04 assigned a program class and a coding rule, including a frame with wall
  marks, a seed at height 0 without a rise and a level without thorns? Fixed: clarification 1 and the part-code
  proposal now code the frame (0 posts and ground line, 1 wall marks), since `frameMesh` merges the adjustable walls'
  position marks. [Spec clarification 1, §Part codes, §Edge Cases; research D1]
- [x] CHK003 Is every look field named with type and range, and are the tier values given? [Spec §Input schema;
  data-model.md §GardenLook]
- [x] CHK004 Is the canonical encoding of the look table defined (header, constants line, one line per tier, shared
  `LookEncoding`) so its digest can be pinned, and are the variety values (drawing inputs) kept out of it? [Spec
  §FR-010, §Input schema; research D9]
- [x] CHK005 Are all refusals named with validation order and reason code `r3-g10.look`, including a variety value
  outside its curriculum range? [Spec §FR-012; research D9]
- [x] CHK006 Is every new file named with its owner, including the two shared lifts and their tests? Fixed: §Proposed
  files and §Canonical overrides now name `GlowSetting.scaled` and `UniformArrayPadding.padded` (moved from
  `ShaderProgram` at analyze A1) with their files, and §Exit gates makes their tests, API baseline and reference
  regression unconditional. [Spec §Proposed files, §Exit gates; plan §Project Structure; research D0]

## Clarity

- [x] CHK007 Is the height used by the crest glow defined exactly (the bed record's profile as a uniform array, the
  cell coordinate 8 · x, linear between cells, ÷ 64, clamped) and is the glow a stated monotone function of it
  (crestBase + crestSpan · η · p)? [Spec §FR-002, clarification 2, §Crest glow; research D4]
- [x] CHK008 Are "placed", "lit socket", "snagged" and "solved" defined by record fields (`inSocket`, `snagged`,
  judgement), not by appearance? [Spec US3, §FR-004, clarification 2]
- [x] CHK009 Is the pulse defined as a single factor per frame for every bed (the shared travelling gain at wave 0),
  so it cannot travel along a bed? [Spec §FR-003, clarification 5, counterexample 3; research D5]
- [x] CHK010 Is the film rule stated (thickness linear in η between two look values) with a distinctness bound
  (≥ 0.05 pairwise at η = 0, 0.5, 1)? [Spec §FR-006, §SC-007; research D5]
- [x] CHK011 Is the luminance order of SC-002 measurable (mean over masked pixels before the glow pass, tier 0) and
  tied to constants the probe fixes for it? [Spec §SC-002; research D3]
- [x] CHK012 Is an off-cell membrane vertex's η defined independently of the tube ring's offset, and is the index
  clamped so a cap vertex beyond a wall reads the end value? [Spec §Edge Cases; plan §Numeric stability]

## Consistency

- [x] CHK013 Do FR-002 (unsolved membrane below the threshold), FR-005 (placed seeds and lit sockets above it,
  warnings below the soft start) and the wall-mark rule agree with clarification 3 and research D3? [Spec]
- [x] CHK014 Are the tier rules (tier 3 without glow, pulse and film) consistent between US5, FR-010 and the tier
  table? [Spec]
- [x] CHK015 Are the part-code scales consistent with the rules maxima (12 seeds < 16, 12 thorns < 16, 2 frame and
  2 membrane pieces < 4) and the uniform arrays (97 heights, 12 and 12 flags)? [Spec §Part codes, §Limits,
  §Portability]
- [x] CHK016 Is the pulse limit consistent between the input schema, the limits and the data model? Fixed: the data
  model now refuses pulseAmplitude · 1.15 > 0.5, matching §Limits "pulse amplitude ≤ 0.5 after the ripple variety".
  [Spec §Input schema, §Limits; data-model.md]
- [x] CHK017 Do the stills' paths agree across spec, plan, research and quickstart
  (`docs/apps/standing-wave-garden/stills-lit/`)? [Spec clarification 4; plan; research D8; quickstart]
- [x] CHK018 Do the palette names agree with the curriculum (meadow, tidewater, dusk, coral, frost) everywhere? [Spec
  §Shared features; research D6; data model]
- [x] CHK019 Do the memory statement and SC-003 include the frame's coded copy after the frame-coding amendment?
  Fixed: both now name the frame. [Spec §Memory, §SC-003]

## Acceptance criteria quality

- [x] CHK020 Does every success criterion carry a number and a population (5 of 5 stills, 200 scenes, 64 × 64 grid,
  3 of 3 platforms, 480 frames)? [Spec §SC-001 … SC-008]
- [x] CHK021 Is the parity bound (2/255 per 8-bit channel) stated for every part class and the backdrop on both
  runtimes? [Spec §FR-008, §SC-001]
- [x] CHK022 Is the cross-runtime still bound stated (2/255, not byte equality) with its reason? [Spec clarification
  4, §SC-008]

## Scenario and edge-case coverage

- [x] CHK023 Are the thornless level, a seed on a wall, nodes of a mode, fixed walls and modes, and a start with
  nothing placed covered? [Spec §Edge Cases]
- [x] CHK024 Is the height range bounded from the rules (|h| ≤ 64) and still clamped? [Spec §Edge Cases]
- [x] CHK025 Are the failure paths covered (shader build failure → flat fallback, codes not buildable → untinted
  part, glow over quota → pass-through, context loss)? [Spec §Edge Cases, §FR-011; plan §Boundary APIs]
- [x] CHK026 Is the case "no curriculum start snags a thorn" given a defined fallback? [Spec clarification 4, §Edge
  Cases]

## Non-functional

- [x] CHK027 Accessibility: are Reduce Flashing, Reduce Motion and non-colour cues (brightness, emission, shape,
  position) stated? [Spec §Accessibility, US4]
- [x] CHK028 Photosensitivity: is the flash rule quantified (3 per 60 frames per 8 × 8 region) with the shared
  counter? [Spec §SC-006]
- [x] CHK029 GLSL 3 portability: are the language level, the extension limit and the uniform budget (121 vectors at
  worst against the minimum of 224) stated? [Spec §Portability]
- [x] CHK030 Determinism: is wall-clock time excluded and the beat the only animation input? [Spec §Determinism,
  counterexample 3]
- [x] CHK031 Memory: is every frame-time allocation listed with a bound (targets, coded copies < 1 MB at 22,459
  vertices)? [Spec §Memory; plan §Memory budget]
- [x] CHK032 Performance: is GPU cost reserved to devices and host test time bounded? [Spec §SC-008; plan §Technical
  Context]
- [x] CHK033 Licensing, originality, paid content, privacy, no-ads: are all stated? [Spec §Originality, §Paid
  content]

## Dependencies and assumptions

- [x] CHK034 Are the reused shared pieces named with the feature that built them, and is duplication a rejection
  condition? [Spec §Canonical overrides, §Rejection as a duplicate]
- [x] CHK035 Are the beat's source and the palette's and variety's source (curriculum entry; meadow and 1, 1, 1
  outside it) stated as assumptions? [Spec §Assumptions]
- [x] CHK036 Are device-only items tagged for after ImplementationLock-100? [Spec §Canonical overrides, §SC-008]

## Notes

- Gaps fixed during this review: the frame's coding (CHK002), the named lifts and unconditional shared exit gates
  (CHK006), the pulse limit in the data model (CHK016), the frame in memory and SC-003 (CHK019).
- `/speckit-implement` reads these markers; it does not change them.
