# Requirements Quality Checklist: R03-G01-05 — Harmonic Helix lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G01-05, modelled on R03-G01-04's geometry.md. It covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, and testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-03 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the lighting model of every part class stated (key light, ambient, specular, and the emission of each
  class)? [Spec §FR-001, FR-002; data-model.md §HelixShading]
- [x] CHK002 Is the look of each tier 0 … 3 given as numbers? [Spec §Input schema, tier table; clarifications 1–2]
- [x] CHK003 Is the post-processing chain fixed and closed? It is the shared emissive pass, plus the flash limit
  under Reduce Flashing, and no other pass. [Spec §FR-004, FR-005]
- [x] CHK004 Is each failure path stated: program build failure, context loss, resize, memory warning, and a glow
  that is over quota? [Spec §FR-010, FR-011, Edge Cases]
- [x] CHK005 Is every invalid look setting named with its reason code `r3-g01.look`? [Spec §FR-011, SC-007]

## UX clarity

- [x] CHK006 Is the visual hierarchy measurable (the luminance order spiral > ring > volume > background)?
  [Spec §US1 AC1, SC-002]
- [x] CHK007 Is "hue within 15°" defined with a colour space and a sample set? [Spec §SC-002; corrected 2026-12-03:
  the HSV hue of the mean sRGB-encoded colour of the masked pixels]
- [x] CHK008 Is "the glow brightens the band" quantified? [Spec §SC-003; corrected 2026-12-03: at least +0.02 mean
  linear luminance in the 4-px band]
- [x] CHK009 Does tier 3 keep the game's identity, with the same colour roles and only the glow and iridescence
  removed? [Spec §FR-006, US3 AC1]

## Accessibility

- [x] CHK010 Is the photosensitivity rule a measurable, standard threshold? [Spec §SC-004; corrected 2026-12-03: the
  WCAG 2.x general flash threshold, at most 3 flashes per second per 8 × 8 region]
- [x] CHK011 Is Reduce Flashing specified? It halves the glow intensity and adds the shared flash limit.
  [Spec §FR-005, US2 AC3]
- [x] CHK012 Can parts be told apart without colour (by shape)? [Spec §Accessibility]

## Portability

- [x] CHK013 Is the shader language level stated (GLSL ES 3.00 through the shared expansion, with no extension beyond
  those R03-F02 proved)? [Spec §Portability; plan §Technical Context]
- [x] CHK014 Is GPU-to-CPU parity required on both simulator runtimes with a tolerance? [Spec §FR-003, SC-001]
- [x] CHK015 Is the cross-runtime tolerance of the stills stated? [Spec §SC-008; clarification 5]

## Determinism

- [x] CHK016 Is the use of time, randomness and noise excluded from the look, the shading and the governor?
  [Spec §Determinism; corrected 2026-12-03]
- [x] CHK017 Is the governor's stepping rule given with exact counts and hysteresis? [Spec §FR-007; research D5]
- [x] CHK018 Is the look digest pinned and required equal on 3 platforms? [Spec §FR-008, SC-006]
- [x] CHK019 Is the separation of truth and picture testable, with the fingerprint unchanged? [Spec §FR-009, SC-007]

## Memory and performance

- [x] CHK020 Is a memory bound stated for the frame's targets per tier? [Spec §Memory; corrected 2026-12-03: about
  14 + 29 MB, plus 14 MB at tier 0, 3.6 MB at tier 2 and 0 at tier 3]
- [x] CHK021 Is GPU cost explicitly deferred to devices, with no simulator claim? [Spec §SC-008; canonical overrides]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK022 Is originality stated, with shaders written for the game and no textures, assets or third-party shaders?
  [Spec §Originality and licensing]
- [x] CHK023 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Testing and evidence

- [x] CHK024 Is each success criterion tied to a run command? [quickstart.md steps 1 … 5]
- [x] CHK025 Are all the evidence types named?
  - command exit (run-check);
  - independent proof (the CPU twin parity and the governor traces);
  - final render screenshots (lit PNGs with SHA-256);
  - source hash (the commit);
  - the simulator result (the xcodebuild run log, our xcresult equivalent);
  - later, signed device samples (device campaign).

  [Spec §SC-001, SC-005, SC-008; quickstart]
- [x] CHK026 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks are ticked
  only after a reproduced run-check]
