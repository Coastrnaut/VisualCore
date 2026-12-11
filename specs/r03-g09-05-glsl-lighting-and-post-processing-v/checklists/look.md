# Requirements Quality Checklist: R03-G09-05 — Polar Waveglass lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G09-05, modelled on R03-G08-05's look.md. It covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared-code reuse, and testing and evidence.
**Created**: 2026-12-11
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-11 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (evidence types: exact command exit, replay or recompile proof, GL still with SHA-256, source hash,
simulator result bundle, and later signed device samples).

## Completeness

- [x] CHK001 Is the lighting model of every part class stated (frame, disk, rim unsolved and solved, held, misplaced
  and stray bead, holding and idle gate, crossed and uncrossed shard, lens centre, lock, pointer, adjustable and fixed
  marks, backdrop)? [Spec §FR-001, FR-002, FR-005, FR-006, FR-007; clarification 3; research D3]
- [x] CHK002 Is every part kind of R03-G09-04 assigned a program class and a coding rule, including a lens with a lock
  and fixed cube marks and a level without shards? [Spec clarification 1; contracts/look.md; research D1]
- [x] CHK003 Is every look field named with type and range, and are the tier values given? [Spec §Input schema;
  data-model.md §WaveglassLook]
- [x] CHK004 Is the canonical encoding of the look table defined (header, constants line, one line per tier, shared
  `LookEncoding`) so its digest can be pinned, and is it stated that the variety values (drawing inputs) are not part
  of it? [Spec §FR-010, §Input schema "Drawing inputs"; research D9]
- [x] CHK005 Are all refusals named with validation order and reason code `r3-g09.look`, including a variety value
  outside its curriculum range? [Spec §FR-012; research D9]
- [x] CHK006 Is every new file named with its owner, and is the absence of a VisualCore change stated with its reason?
  [Spec §Proposed files; plan §Project Structure; research D0]

## Clarity

- [x] CHK007 Is the rim radius used by the glow defined exactly (the 24 record radii, linear in angle between spokes,
  divided by the reach, clamped) and is the glow a stated monotone function of it (rimBase + rimSpan · ρ)? [Spec
  §FR-002, clarification 2, §Input schema; research D4]
- [x] CHK008 Are "held", "misplaced", "stray", "holds", "crossed" and "solved" defined by record fields, not by
  appearance? [Spec US3 AC1, §FR-004]
- [x] CHK009 Is the shimmer's position and direction defined (θ ÷ 2π, counter-clockwise from spoke 0)? [Spec
  §FR-003; research D5]
- [x] CHK010 Is the disk's film rule stated (thickness linear in ρ between two look values) with a distinctness bound
  (≥ 0.05 pairwise at ρ = 0, 0.5, 1)? [Spec §FR-006, §SC-007; research D5]
- [x] CHK011 Is the luminance order of SC-002 measurable (mean over masked pixels before the glow pass, tier 0), and
  is it tied to constants that make it achievable? Fixed: research D3 now states that the probe fixes rimSpan,
  solvedGain, beadCore and gateCore together for this order (a solved rim near ρ = 1 at 2.5 × could outshine a gold
  bead). [Spec §SC-002, US1 AC1; research D3]
- [x] CHK012 Is the reach defined in radius units with a lower bound, so ρ never divides by zero? [Spec §Edge Cases;
  plan §Numeric stability; research §0]

## Consistency

- [x] CHK013 Do FR-002 (unsolved rim below the threshold), FR-005 (held beads and holding gates above it, warnings
  below the soft start) and FR-006 (pointer below the soft start) agree with clarification 3 and research D3? [Spec]
- [x] CHK014 Are the tier rules (tier 3 without glow, shimmer and film) consistent between US5 AC1, FR-010 and the
  tier table? [Spec]
- [x] CHK015 Are the part-code scales consistent with the rules maxima (12 beads < 16, 12 gates < 16, 24 shards < 32,
  4 lens pieces < 8) and the uniform arrays (24 radii, 12, 12, 24 flags)? [Spec §Part codes, §Limits, §Portability]
- [x] CHK016 Do the stills' paths agree across spec, plan, research and quickstart
  (`docs/apps/polar-waveglass/stills-lit/`)? [Spec US5 AC3; plan; research D8; quickstart]
- [x] CHK017 Do the palette names agree with the curriculum (moonglass, tidepool, nacre, aurora, ember) everywhere?
  [Spec §FR-007; research D6; data model]

## Acceptance criteria quality

- [x] CHK018 Does every success criterion carry a number and a population (5 of 5 stills, 200 scenes, 64 × 64 grid,
  3 of 3 platforms)? [Spec §SC-001 … SC-008]
- [x] CHK019 Is the parity bound (2/255 per 8-bit channel) stated for every part class and the backdrop on both
  runtimes? [Spec §FR-008, §SC-001]
- [x] CHK020 Is the cross-runtime still bound stated (2/255, not byte equality) with its reason? [Spec clarification
  4, §SC-008]

## Scenario and edge-case coverage

- [x] CHK021 Are the no-shard level, a plateau (no crest), a crest outside its window and a fixed lens covered? [Spec
  §Edge Cases]
- [x] CHK022 Is the impossibility of two gates on one spoke stated from the level rules, so a bead's state is
  unambiguous? [Spec §Edge Cases; research §0]
- [x] CHK023 Are the failure paths covered (shader build failure → flat fallback, codes not buildable → untinted
  part, glow over quota → pass-through, context loss)? [Spec §Edge Cases, §FR-011; plan §Boundary APIs]
- [x] CHK024 Is the case "no curriculum start crosses a shard or leaves a stray crest" given a defined fallback? [Spec
  clarification 4, §Edge Cases]

## Non-functional

- [x] CHK025 Accessibility: are Reduce Flashing, Reduce Motion and non-colour cues (brightness, emission, shape,
  position) stated? [Spec §Accessibility, US4 AC3]
- [x] CHK026 Photosensitivity: is the flash rule quantified (3 per 60 frames per 8 × 8 region, 0.1 change, darker
  state < 0.8) with the shared counter? [Spec US4 AC2, §SC-006]
- [x] CHK027 GLSL 3 portability: are the language level, the extension limit and the uniform budget (72 vectors at
  worst against the minimum of 224) stated? [Spec §Portability]
- [x] CHK028 Determinism: is wall-clock time excluded and the beat the only animation input? [Spec §Determinism,
  counterexample 3]
- [x] CHK029 Memory: is every frame-time allocation listed with a bound (targets, coded copies < 1 MB at 17,333
  vertices)? [Spec §Memory; plan §Memory budget]
- [x] CHK030 Performance: is GPU cost reserved to devices and host test time bounded? [Spec §SC-008; plan §Technical
  Context]
- [x] CHK031 Licensing, originality, paid content, privacy, no-ads: are all stated? [Spec §Originality, §Paid
  content]

## Dependencies and assumptions

- [x] CHK032 Are the reused shared pieces named with the feature that built them, and is duplication a rejection
  condition? [Spec §Canonical overrides, §Rejection as a duplicate]
- [x] CHK033 Are the beat's source (presenter, later features) and the palette's and variety's source (curriculum
  entry; moonglass and 1, 1, 1 outside it) stated as assumptions? [Spec §Assumptions]
- [x] CHK034 Are device-only items tagged for after ImplementationLock-100? [Spec §Canonical overrides, §SC-008]

## Notes

- One gap was fixed during this review: research D3 now binds the constants the probe fixes to the SC-002 order.
- `/speckit-implement` reads these markers; it does not change them.
