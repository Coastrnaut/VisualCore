# Requirements Quality Checklist: R03-G02-05 — Ripple Clockwork lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G02-05, modelled on R03-G01-05's shading.md. It covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared-code reuse, and testing and evidence.
**Created**: 2026-12-03
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-03 under the owner's standing delegation. Where an item failed, the specification was corrected first, and
the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record.

## Completeness

- [x] CHK001 Is the lighting model of every part class stated (key light, ambient, specular, and the emission of path,
  particle, node, ring, volume and sheet)? [Spec §FR-001, FR-002, FR-003; data-model.md §ClockShading]
- [x] CHK002 Is the look of each tier 0 … 3 given as numbers, including the ripple grid? [Spec §Input schema, tier
  table; data-model.md §ClockLook]
- [x] CHK003 Is the ripple sheet fully defined: formula, wavelengths, phase unit, extent, height plane and colour?
  [Spec §Ripple formula; clarifications 1–2]
- [x] CHK004 Is the post-processing chain fixed and closed (the shared emissive pass, plus the flash limit under Reduce
  Flashing, nothing else)? [Spec §FR-005, FR-006]
- [x] CHK005 Is each failure path stated: program build failure, context loss, resize, memory warning, glow over
  quota and a sheet that cannot be built? [Spec §FR-011, Edge Cases; plan §Boundary APIs fail-closed paths]
- [x] CHK006 Is every invalid look setting named with its reason code `r3-g02.look`? [Spec §FR-012, SC-007]

## UX clarity

- [x] CHK007 Is the visual hierarchy measurable (mean luminance particle, path, node, gear ring, volume, background in
  decreasing order)? [Spec §US1 AC1, SC-002]
- [x] CHK008 Is "hue within 15°" defined with a colour space and a sample set? [Spec §SC-002; corrected 2026-12-03:
  the HSV hue of the mean sRGB-encoded colour of the path's masked pixels]
- [x] CHK009 Is "the glow brightens the band" quantified? [Spec §SC-004: at least +0.02 mean linear luminance in the
  4-px band outside the path silhouette]
- [x] CHK010 Does tier 3 keep the identity, with the same colour roles and only the glow, the iridescence and grid
  detail reduced? [Spec §FR-007, US4 AC1]
- [x] CHK011 Is the relative brightness of the emitters stated with numbers? [Spec clarification 4: particle ≥ 0.9,
  path ≥ 0.7, node 0.6 … 0.7, capped classes 0.25]

## Accessibility

- [x] CHK012 Is the photosensitivity rule a standard threshold (WCAG 2.x general flash, at most 3 flashes per second
  per 8 × 8 region)? [Spec §US3 AC2, SC-005]
- [x] CHK013 Is Reduce Flashing specified (half glow intensity, shared flash limit)? [Spec §FR-006, US3 AC3]
- [x] CHK014 Can parts be told apart without colour (tube, torus, sphere, capsule, sheet)? [Spec §Accessibility]
- [x] CHK015 Is Reduce Motion's effect on the ripple stated (a held tick draws a still sheet)? [Spec §Edge Cases]

## Portability

- [x] CHK016 Is the shader language level stated (GLSL ES 3.00 through the shared expansion, no extension beyond
  those R03-F02 proved)? [Spec §Portability; plan §Technical Context]
- [x] CHK017 Is GPU-to-CPU parity required on both runtimes with a tolerance, for the game classes and for the shared
  lighting file? [Spec §FR-004, SC-001; research D6]
- [x] CHK018 Is the cross-runtime tolerance of the stills stated? [Spec §SC-008; clarification 5]

## Determinism

- [x] CHK019 Is the use of time, randomness and noise excluded from the look, shading, ripple and governor?
  [Spec §Determinism]
- [x] CHK020 Is the governor's stepping rule given with exact counts and hysteresis? [Spec §FR-008; data-model.md
  §FrameTimeGovernor]
- [x] CHK021 Is the ripple's periodicity stated and testable (sheets at t and t + 512 equal)? [Spec §US2 AC2, SC-003]
- [x] CHK022 Is the look digest pinned and required equal on 3 platforms? [Spec §FR-009, SC-007]
- [x] CHK023 Is the separation of truth and picture testable (fingerprint unchanged; the sheet reads only level,
  setting and tick)? [Spec §FR-010, SC-007]

## Memory and performance

- [x] CHK024 Is a memory bound stated per tier, including the ripple sheet? [Spec §Memory; plan §Memory budget]
- [x] CHK025 Is the ripple grid bounded and alias-free by rule (32 … 96 cells, ≥ 3.5 cells per shortest wavelength)?
  [Spec §Limits; clarification 2]
- [x] CHK026 Is GPU cost explicitly deferred to devices, with no simulator claim? [Spec §SC-008; canonical overrides]

## Licensing, originality, paid content, privacy, no ads

- [x] CHK027 Is originality stated (shaders and look written in code, no textures, assets or third-party shaders)?
  [Spec §Originality and licensing]
- [x] CHK028 Are paid content, privacy and no-ads stated as untouched? [Spec §Paid content, privacy, no ads]

## Shared-code reuse (owner ruling 2026-12-03)

- [x] CHK029 Are the pieces that move into VisualCore named with their modules (governor in VisualCoreDiagnostics,
  lighting twin in VisualCoreShaderSource, `vc/lighting.glsl` in VisualCoreRendering)? [Spec clarification 3; plan
  §Summary]
- [x] CHK030 Is duplication of Harmonic Helix's private governor or lighting a rejection condition? [Spec §Rejection as
  a duplicate]
- [x] CHK031 Are the obligations of a VisualCore change stated (docs, API baseline, documented-API check, reference
  regression in two chunks)? [Spec §Exit gates; quickstart steps 2, 3, 7]

## Testing and evidence

- [x] CHK032 Is each success criterion tied to a run command? [quickstart.md steps 1 … 8]
- [x] CHK033 Are all the evidence types named: command exit (run-check); independent proof (CPU twin parity, governor
  traces, ripple formula on the host); final render screenshots (lit PNGs with SHA-256); source hash (the commit);
  the simulator result (run log); later, signed device samples (device campaign)? [Spec §SC-001, SC-003, SC-006,
  SC-008; quickstart]
- [x] CHK034 Is a false green from a Markdown checkbox ruled out? [This checklist's ownership note; tasks are ticked
  only after a reproduced run-check]
