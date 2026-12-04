# Requirements Quality Checklist: R03-G04-05 — Harmonic Archipelago lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G04-05, modelled on R03-G03-05's shading.md. It covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared-code reuse, and testing and evidence.
**Created**: 2026-12-04
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-04 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the lighting model of every part class stated (key light, ambient, specular, and the emission or
  rim of held membrane, ghost membrane, island rock and crown, stone, storm)? [Spec §FR-001, FR-002; research D4;
  data-model.md §ArchipelagoShading]
- [x] CHK002 Is the look of each tier 0 … 3 given as numbers, including shimmer, rhythm and glow? [Spec §Input
  schema, tier table; data-model.md §ArchipelagoLook]
- [x] CHK003 Is the interference value fully defined: lift from the anchors' chord with the field's rounding, lift
  scale over bridges and seven ticks with its floor, clamp and uv encoding, cap vertices? [Spec §Interference,
  clarifications 1, 2; research D5]
- [x] CHK004 Is the held-or-ghost state defined from the field's verdicts only, including clearance pairs?
  [Spec §FR-004, US3 AC1; research D7]
- [x] CHK005 Is the post-processing chain fixed and closed (the shared emissive pass, plus the flash limit under
  Reduce Flashing, nothing else)? [Spec §FR-007]
- [x] CHK006 Is each failure path stated: program build failure, context loss, resize, memory warning, glow over
  quota and a membrane whose interference cannot be built? [Spec §FR-011, Edge Cases; plan §Boundary APIs]
- [x] CHK007 Is every invalid look setting named with its reason code `r3-g04.look`? [Spec §FR-012, SC-007;
  data-model.md §ArchipelagoLookError]
- [x] CHK008 Is the drift animation's tick derived from the beat with an exact rule? [Spec §FR-005: tick ⌊7b ÷ P⌋,
  P a multiple of 7; research D8]

## UX clarity

- [x] CHK009 Is the visual hierarchy measurable (mean luminance held membrane, island, stone, storm, background in
  decreasing order)? [Spec §US1 AC1, SC-002]
- [x] CHK010 Is "crests brighter than troughs" defined with a pixel set? [Spec §US2 AC3, SC-002; corrected
  2026-12-04: each masked pixel takes the lift of the ring whose projected centre is nearest, split into thirds;
  membranes under 60 pixels skipped and counted]
- [x] CHK011 Is "the glow brightens the band" quantified? [Spec §SC-005: at least +0.02 mean linear luminance in the
  4-px band outside the held membranes' silhouettes]
- [x] CHK012 Does tier 3 keep the identity (same colour roles, interference shading, sway and states; only glow and
  shimmer removed)? [Spec §FR-008, US5 AC1]
- [x] CHK013 Is the held/ghost difference stated with numbers? [Spec §US3 AC2: ghost ≤ 0.25 luminance with the
  specular included (clarification 3), no emission; held core reaches the glow]

## Accessibility

- [x] CHK014 Is the photosensitivity rule a standard threshold with a window? [Spec §US4 AC2, SC-006; corrected
  2026-12-04: at most 3 flashes per 8 × 8 region in any 60-frame window over one 420-frame beat period]
- [x] CHK015 Is Reduce Flashing specified (half glow intensity, shared flash limit)? [Spec §FR-007, US4 AC3]
- [x] CHK016 Is Reduce Motion specified (beat held at 0, tick 0, frames byte-equal)? [Spec §FR-005, US4 AC3, SC-006]
- [x] CHK017 Is membrane state readable without colour (brightness and saturation), and are shapes distinct (rock,
  crown, strip, sphere, capsule)? [Spec §Accessibility]

## Portability

- [x] CHK018 Is the shader language level stated (GLSL ES 3.00 through the shared expansion, no extension beyond
  those R03-F02 proved)? [Spec §Portability; plan §Technical Context]
- [x] CHK019 Is GPU-to-CPU parity required on both runtimes with a tolerance, for the game classes and for the shared
  travelling wave? [Spec §FR-006, SC-001; contracts/look.md §vc/wave.glsl]
- [x] CHK020 Is the cross-runtime tolerance of the stills stated? [Spec §SC-008; clarification 4]

## Determinism

- [x] CHK021 Are time, randomness and noise excluded from look, shading, interference, states and governor?
  [Spec §Determinism, counterexample 3]
- [x] CHK022 Is the beat's source stated (frame index modulo the period, never wall-clock)? [Spec §FR-005; research
  D8]
- [x] CHK023 Is the look digest pinned and required equal on 3 platforms? [Spec §FR-009, SC-007]
- [x] CHK024 Is the separation of truth and picture testable (fingerprint unchanged; no held membrane the field
  rejects)? [Spec §FR-010, Impossible states]

## Memory and performance

- [x] CHK025 Is a memory bound stated per tier, including the coloured membrane copies of seven ticks? [Spec §Memory;
  plan §Memory budget; data-model.md §HarmonicArchipelagoLitDrawing state]
- [x] CHK026 Is the per-frame luminance change of the shimmer and rhythm bounded by arithmetic? [Spec §Shimmer and
  rhythm; research D2 `maxStep`]
- [x] CHK027 Is GPU cost explicitly deferred to devices, with no simulator claim? [Spec §SC-008; canonical overrides]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK028 Is originality stated (shaders and look written in code, no textures, assets or third-party shaders)?
  [Spec §Originality and licensing]
- [x] CHK029 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Shared-code reuse (owner ruling 2026-12-03)

- [x] CHK030 Are the pieces that move into VisualCore named with their modules (`LookEncoding` in VisualCoreMath,
  `TravellingWave` in VisualCoreParameters, `vc/wave.glsl` in VisualCoreRendering)? [Spec clarification 5; plan
  §Summary]
- [x] CHK031 Is copying Prism's or Ripple's look encoding or wave gain a rejection condition, and must their pinned
  digests stay unchanged? [Spec §Rejection as a duplicate, SC-007]
- [x] CHK032 Are the obligations of a VisualCore change stated (docs, API baseline, documented-API check, reference
  regression in two chunks)? [Spec §Exit gates; quickstart steps 2, 3, 7]

## Testing and evidence

- [x] CHK033 Is each success criterion tied to a run command? [quickstart.md steps 1 … 8]
- [x] CHK034 Are all the evidence types named: command exit (run-check); independent proof (CPU twin parity,
  interference values and membrane states over 200 curriculum scenes on the host); final render screenshots (lit
  PNGs with SHA-256); source hash (the commit); the simulator result (run log); later, signed device samples (device
  campaign)? [Spec §SC-001, SC-003, SC-004, SC-008; quickstart]
- [x] CHK035 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks are ticked
  only after a reproduced run-check]
