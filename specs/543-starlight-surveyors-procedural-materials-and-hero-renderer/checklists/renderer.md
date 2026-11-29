# Requirements Quality Checklist: R02-G25-03 procedural materials and hero renderer

**Purpose**: Unit tests for the requirements of feature 543 (frame adapter, plate and lens rules, painter's order,
tiers, purity, frame checks, palette, fallback, accessibility, layout, registration, adapter, evidence)
**Created**: 2026-11-29
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-29, following feature 533's checklist; CHK003 and
CHK005 failed at first reading and pass after the failures were corrected in the artifacts (see Notes).

## Scene and mapping

- [x] CHK001 Is the transform adapter (kernel (x, y, z), right, up, forward, to scene (x, z, y)) stated exactly and
  restricted to the sky anchors and ring orientations, never used to place a star? [Clarity, Spec §Clarifications Q1;
  research R1]
- [x] CHK002 Are the plate rule and the lens rule stated so that a star centre lies within a ring's centre line exactly
  when the kernel's verdict holds, with the ring's solid or dashed state taken from the kernel? [Consistency, Spec
  §Clarifications Q1; research R1]
- [x] CHK003 Is the painter's order stated with every drawn element assigned to one of the three draw calls, the same
  in the spec, the plan, research and the data model? [Consistency, Spec §Clarifications Q1, Q3; research R4;
  data-model]
- [x] CHK004 Are every drawn element (rings, teeth, ticks, pivots, bezel, plate, lens rings, star sprites, anchors,
  ghosts, tubes, lines, markers, gauge plate, zoom dial, pips, bars), its size and its colour listed? [Completeness,
  Spec §Clarifications Q1, Q2]
- [x] CHK005 Is the geometry defined for every pair state (inside the viewport, outside it, not beyond the near depth),
  so that no tube, ghost or marker is placed where the kernel reported no position? [Edge Case, Spec §Edge Cases;
  Clarifications Q1]
- [x] CHK006 Is the camera with its eye, target, fitted box, 5 % margin and aspect range 0.4 … 2.5 defined, covering
  iPhone and iPad in either orientation? [Measurability, Spec §Clarifications Q1; Edge Cases; research R10]
- [x] CHK007 Is the crystal fraction's range, timing, Reduce Motion value and restore behaviour defined, and kept out of
  the digest? [Clarity, Spec §Clarifications Q3; research R11]

## Player impact

- [x] CHK008 Is what a player reads at a glance stated (the pose by ring ticks, zoom dial, held lenses, preview tubes,
  constellation lines, pips, actions bars, the crystallized win)? [Clarity, Spec §User Story 1; Clarifications Q1, Q2]
- [x] CHK009 Is each failure kind's mark defined (depth, edge, aperture, glare, unfinished), drawn only in stage
  `failed` and named in words as the kernel names it? [Completeness, Spec §Edge Cases; Clarifications Q3; research R15]
- [x] CHK010 Is every element's non-colour twin stated, with the kernel's words for every star, lens, pair, failure and
  progress? [Coverage, Spec §Edge Cases; Clarifications Q2; research R9]
- [x] CHK011 Is the minimal control panel defined (labelled buttons, only turnable gimbals enabled, no segmented picker,
  a text line of the kernel's words) beside a scene fitted for every aspect it leaves? [Clarity, Spec §Assumptions;
  Edge Cases]

## Purity and determinism

- [x] CHK012 Is it stated that drawn poses, camera coordinates, u, v, verdicts and failures are the kernel's values,
  with the sky helper pinned equal to the kernel's pair reports so no second projection exists? [Consistency, Spec
  §FR-R02G2503-003, 006; research R3]
- [x] CHK013 Are the digest's domain and contents (level number and fingerprint; never records, crystal fraction, tier
  or time) and snapshot schema 1 restored by replay with its refusals defined? [Clarity, Spec §Clarifications Q4;
  Assumptions; data-model]
- [x] CHK014 Is the purity criterion measurable (200 seeded snapshots, tier changes, time steps, forced shader
  failures)? [Measurability, Spec §SC-R02G2503-002; quickstart]

## Tiers and feasibility

- [x] CHK015 Are the tiers' differences enumerated (tessellation, star detail, sparkle, dust, glow) and the invariant
  elements listed? [Completeness, Spec §Clarifications Q3]
- [x] CHK016 Is the equality of the Core's tier names and the presenter's levels required, with the quality profile's
  values? [Consistency, Spec §Clarifications Q3; research R13]
- [x] CHK017 Are the vertex and draw-call limits stated per tier on a defined extreme level, with estimates below them?
  [Clarity, Spec §Clarifications Q3; plan §Technical Context; research R14]
- [x] CHK018 Are the shader limits stated (GLSL ES 3.00, at most 16 vec4 uniforms with slot counts, no samplers,
  bounded loops, fixed hash)? [Clarity, Spec §Clarifications Q4; plan §Technical Context]

## Frame checks and palette

- [x] CHK019 Are the checked points, thresholds, render size, levels, tiers and states stated? [Measurability, Spec
  §Clarifications Q5; SC-R02G2503-001]
- [x] CHK020 Is the palette complete (26 colours), with a broken colour distinct from gold, pearl and the lens blue, and
  required to match between CPU and shader, with the material table pinned equal twice? [Consistency, Spec
  §Clarifications Q2; data-model; research R15]
- [x] CHK021 Are the sampling rule (first qualifying candidate, 6 pixels), the elements that must qualify, the
  fallback's check rule and the handling of a level without a candidate stated? [Edge Case, Spec §Clarifications Q5;
  research R18]
- [x] CHK022 Are the frame probes (two upper backdrop corners, class `dark`) defined with their luma reason? [Clarity,
  Spec §Clarifications Q5]

## Empty and error states

- [x] CHK023 Is the shader-failure fallback (minimal tier unlit, reason kept, logical state unchanged) defined?
  [Edge Case, Spec §Edge Cases; Clarifications Q3]
- [x] CHK024 Are zero-size views, resize and memory warnings defined? [Edge Case, Spec §Edge Cases; Clarifications Q3]
- [x] CHK025 Are Reduce Motion and Reduce Flashing behaviours defined, with no flash at any tier? [Coverage, Spec
  §Clarifications Q3; research R8]

## Registration and adapter

- [x] CHK026 Are the registration fields (tier, capabilities, tiers, palette, manifest, summary, content facts) and the
  candidate state (outside `all`, `available: false` until X-R02-G25) defined? [Completeness, Spec §Clarifications Q5;
  research R17]
- [x] CHK027 Does FR-R02G2503-009 describe how the kernel's and generator's source scans stay unchanged in terms that
  match the scans' actual reach? [Consistency, Spec §FR-R02G2503-009; plan §Technical Context; research R2]
- [x] CHK028 Are the adapter's controls, declared ranges and its own refusals (not-whole, step 0) defined, with the
  kernel's and the engine's refusals mapped? [Clarity, Spec §Clarifications Q4]
- [x] CHK029 Are the scenario manifest and the 80 acceptance rows defined so every illegal condition is reachable on
  every catalog level? [Measurability, Spec §Clarifications Q4; SC-R02G2503-006; research R16]
- [x] CHK030 Are the new targets' dependencies (Crystal Quarry's at R02-G24-03, without audio products) and the host
  build of the Cores stated? [Consistency, Spec §Clarifications Q5; plan §Technical Context]

## Scope and evidence

- [x] CHK031 Are code-only visuals and originality required (generated geometry and shader code, no image assets or
  samplers, original code, denylisted names avoided)? [Completeness, Spec §FR-R02G2503-001; Assumptions; Excluded
  scope]
- [x] CHK032 Is the simulator proof named (render, fallback and tier tests on `sim-27.2`, the app unit tests) and kept
  apart from device evidence? [Measurability, Spec §SC-R02G2503-001, 004; quickstart]
- [x] CHK033 Are device-only items recorded as `{device}` for after ImplementationLock-100 and excluded items listed?
  [Completeness, Spec §Canonical overrides; SC-R02G2503-007; Excluded scope]

## Notes

- CHK003 failed at first reading: clarification Q1 put the edge markers in the instrument mesh, left the tray markers,
  glare cross and sparkle out of both meshes and the backdrop outside the three draw calls, against research R4 and
  the data model; the plan and research R4 still reported a discrepancy the spec no longer had. Corrected in spec.md,
  plan.md and research.md.
- CHK005 failed at first reading: ray tubes and ghost markers were defined for every drawn pair, so a pair outside the
  viewport (unbounded u, v) or not beyond the near depth had no defined geometry and could leave the fitted box.
  Corrected in spec.md (tubes only inside the viewport, to the rim point outside it, none behind; ghosts only inside).
- `/speckit-implement` reads these markers and does not change them.
