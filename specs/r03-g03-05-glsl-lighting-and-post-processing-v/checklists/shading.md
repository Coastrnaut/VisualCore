# Requirements Quality Checklist: R03-G03-05 — Prism Symphony lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G03-05, modelled on R03-G02-05's shading.md. It covers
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

- [x] CHK001 Is the lighting model of every part class stated (key light, ambient, specular, and the emission of
  voice, prism rim, sounded and unsounded ring, link)? [Spec §FR-001, FR-002, FR-004; data-model.md §PrismShading]
- [x] CHK002 Is the look of each tier 0 … 3 given as numbers, including wave, rhythm and glow? [Spec §Input schema,
  tier table; data-model.md §PrismLook]
- [x] CHK003 Is the hue colouring fully defined: wheel (L, C, start), section rule, cross-over width, short-way rule
  and the tie at 6? [Spec §Hue wheel, US2 AC2, Edge Cases; research D6]
- [x] CHK004 Are ring state and chord colour defined from the judgement only? [Spec §FR-004, US3; research D7]
- [x] CHK005 Is the post-processing chain fixed and closed (the shared emissive pass, plus the flash limit under
  Reduce Flashing, nothing else)? [Spec §FR-007]
- [x] CHK006 Is each failure path stated: program build failure, context loss, resize, memory warning, glow over
  quota and a voice that cannot be coloured? [Spec §FR-011, Edge Cases; plan §Boundary APIs fail-closed paths]
- [x] CHK007 Is every invalid look setting named with its reason code `r3-g03.look`? [Spec §FR-012, SC-007]

## UX clarity

- [x] CHK008 Is the visual hierarchy measurable (mean luminance voice, sounded ring, prism, link, background in
  decreasing order)? [Spec §US1 AC1, SC-002]
- [x] CHK009 Is "section hue within 15°" defined with a colour space and a pixel set? [Spec §SC-002; corrected
  2026-12-04: the HSV hue of the mean sRGB colour of the voice's masked pixels inside the section, at least one
  cross-over length from its ends, sections under 20 pixels skipped and counted]
- [x] CHK010 Is "the glow brightens the band" quantified? [Spec §SC-005: at least +0.02 mean linear luminance in the
  4-px band outside the tube silhouettes]
- [x] CHK011 Does tier 3 keep the identity (same hues and ring states; only glow, iridescence and wave removed)?
  [Spec §FR-008, US5 AC1]
- [x] CHK012 Is the sounded/unsounded difference stated with numbers? [Spec §US3 AC2: unsounded ≤ 0.25 luminance,
  no emission; research D5: sounded ≥ 0.6 sRGB luminance]

## Accessibility

- [x] CHK013 Is the photosensitivity rule a standard threshold (WCAG 2.x general flash, at most 3 flashes per 8 × 8
  region over one 120-frame beat period)? [Spec §US4 AC2, SC-006]
- [x] CHK014 Is Reduce Flashing specified (half glow intensity, shared flash limit)? [Spec §FR-007, US4 AC3]
- [x] CHK015 Is Reduce Motion specified (beat held at 0, frames byte-equal)? [Spec §FR-005, US4 AC3, SC-006]
- [x] CHK016 Is ring state readable without colour (brightness), and are shapes distinct (tube, extruded polygon,
  torus, thin link)? [Spec §Accessibility]

## Portability

- [x] CHK017 Is the shader language level stated (GLSL ES 3.00 through the shared expansion, no extension beyond
  those R03-F02 proved)? [Spec §Portability; plan §Technical Context]
- [x] CHK018 Is GPU-to-CPU parity required on both runtimes with a tolerance, for the game classes and for the shared
  hue wheel? [Spec §FR-006, SC-001; contracts/look.md §vc/hue.glsl]
- [x] CHK019 Is the cross-runtime tolerance of the stills stated? [Spec §SC-008; clarification 4]

## Determinism

- [x] CHK020 Are time, randomness and noise excluded from the look, shading, colouring, ring states and governor?
  [Spec §Determinism, counterexample 3]
- [x] CHK021 Is the beat's source stated (frame index modulo the period, never wall-clock)? [Spec §FR-005; research
  D8]
- [x] CHK022 Is the look digest pinned and required equal on 3 platforms? [Spec §FR-009, SC-007]
- [x] CHK023 Is the separation of truth and picture testable (fingerprint unchanged; no hue the field does not give)?
  [Spec §FR-010, Impossible states, clarification 2]

## Memory and performance

- [x] CHK024 Is a memory bound stated per tier, including the coloured voice meshes? [Spec §Memory; plan §Memory
  budget]
- [x] CHK025 Is the per-frame luminance change of the wave and rhythm bounded by arithmetic? [Spec §Wave and rhythm;
  research D8]
- [x] CHK026 Is GPU cost explicitly deferred to devices, with no simulator claim? [Spec §SC-008; canonical overrides]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK027 Is originality stated (shaders and look written in code, no textures, assets or third-party shaders)?
  [Spec §Originality and licensing]
- [x] CHK028 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Shared-code reuse (owner ruling 2026-12-03)

- [x] CHK029 Are the pieces that move into VisualCore named with their modules (`GlowSetting` in
  VisualCoreEffectsGraph, `HueWheel` in VisualCoreParameters, `vc/hue.glsl` and `LitPartDrawing` in
  VisualCoreRendering)? [Spec clarification 5; plan §Summary]
- [x] CHK030 Is copying Ripple's glow settings or lit part machinery a rejection condition? [Spec §Rejection as a
  duplicate]
- [x] CHK031 Are the obligations of a VisualCore change stated (docs, API baseline, documented-API check, reference
  regression in two chunks)? [Spec §Exit gates; quickstart steps 2, 3, 7]

## Testing and evidence

- [x] CHK032 Is each success criterion tied to a run command? [quickstart.md steps 1 … 8]
- [x] CHK033 Are all the evidence types named: command exit (run-check); independent proof (CPU twin parity, hue
  colouring and ring states over 200 curriculum scenes on the host); final render screenshots (lit PNGs with
  SHA-256); source hash (the commit); the simulator result (run log); later, signed device samples (device
  campaign)? [Spec §SC-001, SC-003, SC-004, SC-008; quickstart]
- [x] CHK034 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks are ticked
  only after a reproduced run-check]
