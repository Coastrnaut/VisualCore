# Requirements Quality Checklist: R03-G08-05 — Phase Prism lighting and post-processing

**Purpose**: unit tests for the requirements of R03-G08-05, modelled on R03-G07-05's look.md. It covers
completeness, UX clarity, accessibility, GLSL 3 portability, determinism, memory, performance, licensing and
originality, paid content, privacy and no-ads, shared-code reuse, and testing and evidence.
**Created**: 2026-12-10
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on
2026-12-10 under the owner's standing delegation. Where an item failed, the specification or plan was corrected
first, and the item names the correction.

A checked box is never evidence of a property. Each property is proven by the command in quickstart.md and its
run-check record (evidence types: exact command exit, replay or recompile proof, GL still with SHA-256, source hash,
simulator result bundle, and later signed device samples).

## Completeness

- [x] CHK001 Is the lighting model of every part class stated (frame, chamber body, arm marks, hub, lock, pointer,
  source emitter, marks and collar, light beads unsolved and solved, full and dim ring, lit and dark cage, backdrop)?
  [Spec §FR-001, FR-002, FR-005, FR-006, FR-007; clarification 3; research D3]
- [x] CHK002 Is every part kind of R03-G08-04 assigned a program class, including the lock of a fixed chamber and a
  source without a collar? [Spec clarification 1; contracts/look.md; research D1]
- [x] CHK003 Is every look field named with type and range, and are the tier values given? [Spec §Input schema;
  data-model.md §PrismLook]
- [x] CHK004 Is the canonical encoding of the look table defined (header, constants line, one line per tier, shared
  `LookEncoding`) so its digest can be pinned? Fixed: research D9 added during this review. [Spec §FR-010; research
  D9]
- [x] CHK005 Are all refusals named with validation order and reason code `r3-g08.look`? Fixed: the order was
  missing; research D9 added. [Spec §FR-012; research D9]
- [x] CHK006 Is every new file named with its owner, and is the absence of a VisualCore change stated with its reason?
  [Spec §Proposed files; plan §Project Structure; research D0]

## Clarity

- [x] CHK007 Is the facet intensity defined exactly (t = n ÷ 4^k from the snapshot's light record) and is the glow a
  stated monotone function of it (beadBase + beadSpan · √t)? [Spec §FR-002, §Input schema; contract `beadGain`]
- [x] CHK008 Are "full ring", "lit cage" and "solved" defined by record fields, not by appearance? [Spec US3 AC1,
  §FR-004]
- [x] CHK009 Is "full bead" in SC-005 defined? Fixed: "(intensity 1)" added to SC-005 during this review. [Spec
  §SC-005]
- [x] CHK010 Is the shimmer's position and direction defined (k ÷ L, from the source row down)? [Spec §FR-003;
  research D4]
- [x] CHK011 Is the dial's film rule stated with four values and a distinctness bound (≥ 0.05 pairwise)? [Spec
  §FR-006, §SC-007; research D5]
- [x] CHK012 Is the luminance order of SC-002 measurable (mean over masked pixels before the glow pass, tier 0)?
  [Spec §SC-002, US1 AC1]

## Consistency

- [x] CHK013 Do FR-002 (unsolved beads below the threshold), FR-005 (full rings above it) and FR-006 (pointer and
  sources below the soft start) agree with clarification 3 and the D3 constants (unsolved peak ≈ 0.49 < 0.55, solved
  ≈ 1.10, ring ≈ 1.13)? [Spec §FR-002, FR-005, FR-006; research D3]
- [x] CHK014 Are the tier rules (tier 3 without glow, shimmer and film) consistent between US5 AC1, FR-010 and the
  tier table? [Spec]
- [x] CHK015 Are the part-code scales consistent with the limits (48 facets < 64, 24 rings < 32, 12 cages < 16, 4
  chamber pieces < 8; fixed by analysis A1)? [Spec §Part codes, §Limits]
- [x] CHK016 Do the stills' paths agree across spec, plan and quickstart (`docs/apps/phase-prism/stills-lit/`)?
  [Spec US5 AC3; plan; quickstart]

## Acceptance criteria quality

- [x] CHK017 Does every success criterion carry a number and a population (5 of 5 stills, 200 scenes, 64 × 64 grid,
  3 of 3 platforms)? [Spec §SC-001 … SC-008]
- [x] CHK018 Is the parity bound (2/255 per 8-bit channel) stated for every part class and the backdrop on both
  runtimes? [Spec §FR-008, §SC-001]
- [x] CHK019 Is the cross-runtime still bound stated (2/255, not byte equality) with its reason? [Spec clarification
  4, §SC-008]

## Scenario and edge-case coverage

- [x] CHK020 Are the no-trap level, the dark facet, the 1/64 facet and the last-layer denominator covered? [Spec
  §Edge Cases]
- [x] CHK021 Are the fixed chamber, two packets at one facet and a dim ring beside another packet's full bead
  covered? [Spec §Edge Cases]
- [x] CHK022 Are the failure paths covered (shader build failure → flat fallback, codes not buildable → untinted
  part, glow over quota → pass-through, context loss)? [Spec §Edge Cases, §FR-011; plan §Fail-closed paths]
- [x] CHK023 Is the case "no curriculum start lights a trap" given a defined fallback? [Spec clarification 4, §Edge
  Cases]

## Non-functional

- [x] CHK024 Accessibility: are Reduce Flashing, Reduce Motion and non-colour cues (depth, brightness, pointer
  direction) stated? [Spec §Accessibility, US4 AC3]
- [x] CHK025 Photosensitivity: is the flash rule quantified (3 per 60 frames per 8 × 8 region, 0.1 change, darker
  state < 0.8) with the shared counter? [Spec US4 AC2, §SC-006]
- [x] CHK026 GLSL 3 portability: are the language level, the extension limit and the uniform budget stated? Fixed:
  the uniform line now counts 73 vectors at worst packing against the minimum of 224. [Spec §Portability]
- [x] CHK027 Determinism: is wall-clock time excluded and the beat the only animation input? [Spec §Determinism,
  counterexample 3]
- [x] CHK028 Memory: is every frame-time allocation listed with a bound (targets, coded copies < 2 MB at 60,318
  vertices)? [Spec §Memory; plan §Memory budget]
- [x] CHK029 Performance: is GPU cost reserved to devices and host test time bounded? [Spec §SC-008; plan §Technical
  Context]
- [x] CHK030 Licensing, originality, paid content, privacy, no-ads: are all stated? [Spec §Originality, §Paid
  content]

## Dependencies and assumptions

- [x] CHK031 Are the reused shared pieces named with the feature that built them, and is duplication a rejection
  condition? [Spec §Canonical overrides, §Rejection as a duplicate]
- [x] CHK032 Are the beat's source (presenter, later features) and the palette's source (curriculum entry, quartz
  outside it) stated as assumptions? [Spec §Assumptions]
- [x] CHK033 Are device-only items tagged for after ImplementationLock-100? [Spec §Canonical overrides, §SC-008]

## Notes

- Three gaps were fixed during this review: research D9 (encoding and refusal order), SC-005 "full bead" defined,
  and the portability line's uniform count.
- `/speckit-implement` reads these markers; it does not change them.
