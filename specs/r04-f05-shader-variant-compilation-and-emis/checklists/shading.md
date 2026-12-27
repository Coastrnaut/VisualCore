# Requirements Quality Checklist: Shader variant compilation and emissive pass (R04-F05)

**Purpose**: Test the written requirements of the stage table (P1), dispersion (P2), contour (P3), vertex motion (P4),
peak glow and peak cap (P5) and breath (P6) for completeness, clarity, consistency, measurability and edge cases before
tasks are generated.
**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md) · [plan.md](../plan.md) · [contract](../contracts/shaders.md) ·
[data model](../data-model.md)

Drafted by a reader who did not write the documents. The lead accepted the findings (F1 … F23), the documents
were corrected, and on 2026-12-27 the lead evaluated every item against the corrected text: CHK001 … CHK040 hold.
CHK041 … CHK048 were added at analyze for ruling R-reuse; the lead evaluated them on
2026-12-27 against the corrected text: all eight hold. A tick means
that the requirement is written well enough, never that something is implemented. Where an item failed, the document was
corrected first and the item names the finding (F1 … F23, below).

## Scope, audit and callers

- [x] CHK001 Are the number and scope of the needs fixed (37 needs, 25 games, 8 families, 9 portrayal needs), with one
  verdict class for each (11 covered, 9 composition, 13 gap, 3 lift, 1 for R04-F06)? The requirement left out "lift".
  See F19. [Completeness, Spec §FR-R04F05-001, §SC-R04F05-007; Plan §Audit]
- [x] CHK002 Does each piece name two or more Round 4 callers, and do the numbers agree between spec and audit script
  (P1 25, P2 10, P3 5, P4 5, P5 7, P6 7)? [Consistency, Spec §Round 4 games per gap; Plan §Audit]
- [x] CHK003 Is the condition that rejects each piece as a duplicate stated, with the search result for all six?
  [Completeness, Spec §Conditions for rejection as a duplicate; Plan §Copy check]
- [x] CHK004 Can the audit check fail, and is it stated when it exits 1 by design and which row may hide a missing
  piece? See F17. [Measurability, Spec §FR-R04F05-001, §Exit gates; Plan §Audit, §Checks 3, 25]

## P1: stage table

- [x] CHK005 Are count, duplicate and expansion refusals listed with their order, the backdrop included, and is a
  partial table excluded? [Completeness, Spec §FR-R04F05-002, §Edge Cases P1; contracts/shaders.md §P1]
- [x] CHK006 Is "equal to today's loop" defined so that a test can assert it, for moving stages by bytes and for still
  stages by one compile and one cache hit? [Clarity, Spec §SC-R04F05-001, A2; research D2]
- [x] CHK007 Is it stated that the defines reach both stages, and that no second variant type, cache or warm-up is
  added? [Clarity, Spec §FR-R04F05-003; contracts/shaders.md §P1]

## P2: dispersion

- [x] CHK008 Are the three figures at 60°, the critical angles and the 41° case given with a tolerance?
  [Measurability, Spec §SC-R04F05-002]
- [x] CHK009 Is the accepted length of ray and normal stated for both sides? "Any finite vector" was wrong for the twin,
  and on the GPU a very long ray became zero. See F7. [Clarity, Spec §FR-R04F05-004, §Input schema;
  contracts/shaders.md §P2]
- [x] CHK010 Is the result for a zero ray, a zero normal and both defined in the shader, and refused by the twin?
  [Coverage, Spec §Edge Cases P2, A5]
- [x] CHK011 Is the direction of the incident ray and of the ratio defined, so that a caller with `v_toViewer` knows the
  sign? [Clarity, contracts/shaders.md §P2; Plan §Handed to later gates]
- [x] CHK012 Is it excluded that a rule of play reads the dispersed rays? [Consistency, Spec §User Story 3 scenario 3,
  §FR-R04F05-004]

## P3: contour

- [x] CHK013 Is the far tone one number for every footprint from half a spacing on, in formula, scenario and criterion
  alike? [Consistency, Spec §Formulas P3, §User Story 4, §SC-R04F05-003, A1]
- [x] CHK014 Is the mean of scenario 1 true over its whole stated range? It failed below 10⁻⁴ of a spacing. See F14.
  [Consistency, Spec §User Story 4 scenario 1]
- [x] CHK015 Is the GPU range stated in which 2/255 can hold, apart from the wider range the twin accepts? See F13.
  [Clarity, Spec §Input schema, §FR-R04F05-010; contracts/shaders.md §P3]
- [x] CHK016 Are the ways a caller gets the footprint defined by a formula in value units, without screen derivatives?
  See F12. [Clarity, Spec §FR-R04F05-005; data-model.md §Stills]

## P4: vertex motion

- [x] CHK017 Is every input bounded so that no accepted motion gives a value that is not finite? See F2. [Coverage, Spec
  §FR-R04F05-006, §Input schema; contracts/shaders.md §P4]
- [x] CHK018 Is the return error of 1e-12 tied to named motions rather than to every accepted one? See F15.
  [Measurability, Spec §SC-R04F05-004; data-model.md §Twin digest layout]
- [x] CHK019 Is rest defined by the same condition in twin and shader, for position and for normal? See F18.
  [Consistency, Spec §FR-R04F05-006; contracts/shaders.md §P4]
- [x] CHK020 Is it stated that the inverse is for positions only, that input normals are unit vectors, and that a
  straight touch ray does not stay straight under a twist? See F18. [Clarity, Spec §Edge Cases P4, A4; research D8]
- [x] CHK021 Is the order of twist and move defined for a game that uses both, for the inverse too? [Clarity,
  contracts/shaders.md §P4]

## P5 and P6: peak glow, peak cap, breath

- [x] CHK022 Is it stated what an old stored glow setting and an old stored graph give after the schema gains `key`? The
  graph that already holds a `key` was not covered. See F5. [Coverage, Spec §FR-R04F05-007, §Edge Cases P5;
  data-model.md §Values that change shape]
- [x] CHK023 Is it stated which cap a setting must have been checked against before it may be used with the peak key?
  See F3. [Completeness, Spec §FR-R04F05-008, §User Story 5 scenario 2; contracts/shaders.md §P5]
- [x] CHK024 Is it stated how a look digest shows that a game uses the peak key? See F4. [Completeness, Spec
  §FR-R04F05-008; Plan §Handed to later gates]
- [x] CHK025 Are the values of `key` between 0 and 1 and outside it defined on the schema side and the pass side alike?
  [Consistency, contracts/shaders.md §P5; Spec §Input schema]
- [x] CHK026 Is the behaviour of a peak program that does not build defined, retry included, and can a test bring it
  about? See F6. [Measurability, Spec §FR-R04F05-007; Plan §Tests]
- [x] CHK027 Does the cap have the same range on CPU and GPU, with the result of a bad cap stated? See F21.
  [Consistency, Spec §Input schema; contracts/shaders.md §P5]
- [x] CHK028 Is the limit of the flash limiter for saturated light stated, and does each game keep its own flash count?
  [Accessibility, Spec §Edge Cases P5; Plan §Pre-mortem 4]
- [x] CHK029 Is `breath` defined as bit-equal to one call of `gain`, with the case in which the piece is dropped?
  [Clarity, Spec §FR-R04F05-009, O3; Plan §Two writers 5]

## Portability, determinism and compatibility

- [x] CHK030 Are the GLSL rules complete (ES 3.00, guard, `highp`, no uniform, texture, loop, include or `pow`, each
  file alone and all together, both stages)? [GLSL portability, Spec §FR-R04F05-010; contracts/shaders.md §Common rules]
- [x] CHK031 Are byte layout, rounding and fixtures of the twin digest exact, and is the distance to a rounding edge
  given? [Determinism, data-model.md §Twin digest layout]
- [x] CHK032 Are all eight parity grids defined for each of the 64 × 64 cells, no index outside its table, with the
  distance to jumps checked by a test? See F8. [Completeness, data-model.md §Parity grids; Spec §SC-R04F05-006]
- [x] CHK033 Is "no recorded game changes" measurable (texts, encoding, games, look digests by number, API lines)? See
  F20. [Measurability, Spec §FR-R04F05-011, §SC-R04F05-007; Plan §Checks 8, 17 … 19, 27]

## Stills

- [x] CHK034 Does each check of stills 1 and 4 fail for a shader that does nothing or turns the wrong way? See F1, F11.
  [Measurability, Spec §SC-R04F05-008; data-model.md §Stills]
- [x] CHK035 Are solid, sky, colours, camera and the measured region of stills 2, 3, 5 and 6 fixed, so that two writers
  would build the same picture and the same check? See F9, F10, F12. [Clarity, data-model.md §Stills]

## Order, evidence and guardrails

- [x] CHK036 Is the state between the two commits defined, with what may not be used yet, which rows wait, and what is
  run again when a GLSL fix changes a twin? See F16. [Coverage, Plan §Order of work, "Why two commits"]
- [x] CHK037 Is each success criterion tied to a named check with an argv that a shell runs as written, and is a run of
  0 tests no pass? See F22. [Evidence, Spec §Exit gates; Plan §Checks]
- [x] CHK038 Are memory and cost bounded (64 programs, 64 KiB, one more program, no new target), are times never
  asserted, and is frame cost left to the device campaign? [Performance, Spec §Nonfunctional guardrails; Plan
  §Technical context]
- [x] CHK039 Are the evidence types named (command exit, independent model, PNG with SHA-256, result bundle, source
  comparison), device samples deferred, and a ticked box ruled out as evidence? [Evidence, Spec §Exit gates; Plan
  §Checks]
- [x] CHK040 Are originality, licensing, privacy, no advertising, paid content and colour as never the only cue covered,
  and do research and plan quote the specification as it now stands? See F23. [Coverage, Spec §Nonfunctional guardrails,
  §Replay; research D4, D8, D10]

## Renderer reuse (added at analyze, 2026-12-27)

- [x] CHK041 Is the bound of kept renderers stated for every source of a class change, the highlight and the marks, with
  the largest number per key and the effect of one switch of the marks? [Completeness, Spec §FR-R04F05-013; Plan
  §Rulings 6; contracts/shaders.md §Renderer reuse]
- [x] CHK042 Is each event that ends a spare named (changed mesh, vanished key, `release()`, lost context), with the one
  that must make no GL call? [Completeness, Spec §FR-R04F05-013; contracts/shaders.md §Renderer reuse]
- [x] CHK043 Is the meaning of `partBuilds`, `programBuilds`, `gpuParts` and `retiredCount` fixed for a swap and for a
  retired spare, with the new upper bound of `retiredCount`? [Clarity, contracts/shaders.md §Renderer reuse]
- [x] CHK044 Is it stated what holds after a refused or failed build, for the drawn renderer and for its spares, and
  that the failure seams do not refuse a swap? [Coverage, Spec §Edge Cases; Plan §Fail-closed paths]
- [x] CHK045 Are both ends of a shared program covered: eviction from the cache, and release by another holder, with the
  order in which holders are released? [Edge case, contracts/shaders.md §Renderer reuse; Plan §Pre-mortem 9]
- [x] CHK046 Is a key that is listed twice with one mesh and two classes described? [Edge case, Spec §Edge Cases;
  contracts/shaders.md §Renderer reuse]
- [x] CHK047 Is "the same frame" measurable, with the counts, the comparison and the limit written down?
  [Measurability, Spec §SC-R04F05-009; Plan §Checks 42, 46]
- [x] CHK048 Does a check row cover each affected game for its highlight, its marks and its forced fallback, or is the
  gap named (Color Vaults has no presenter suite, Wavefront Weaver no marks variant)? [Coverage, Plan §Checks 44, 45,
  47, 48]

## Findings

Ranked. Lines are those of the documents before this correction. "Resolved" names where the corrected text stands.

- **F1. Still 4 cannot see the twist.** data-model.md:106, spec.md:382. A six-sided prism looks the same twisted or not:
  a shader that does nothing, or turns the wrong way, scores drawn 1.00 and stray 0.00 (computed). The stray measure of
  `ProjectedCoverage.ratios` also divides by the empty cells, so even a flat shape in the wrong pose stays under 0.02.
  Correction: three flat slabs, stray divided by the lit pixels, controls that must fail (computed stray 0.08 and 0.16).
  Resolved: data-model.md §Stills; spec.md stills table.
- **F2. An accepted twist gives NaN.** contracts/shaders.md:328 and the guards of `Move` and `Twist`; spec.md:309. The
  rate was only "finite"; rate 1e308 was accepted and the point came back as NaN (compiled and run). Correction: centre
  and shift within ±1e6, angle ±1e6, rate ±1e3, refused with the existing cases. Resolved: contract §P4; spec.md
  FR-006, Input schema, SC-004; data-model.md; plan.md §Tests, §Fail-closed paths.
- **F3. A stored setting checked for luminance is unsafe with the peak key.** contracts/shaders.md:510–512, spec.md:271.
  `GlowSetting` proves its soft start above a luminance cap and does not keep which cap that was. A blue part at
  luminance 0.07 has peak 1 and would glow. Correction: with the peak key `softStartAbove` must be the `capPeak` cap;
  the text says so. Resolved: contract §P5; spec.md FR-008, User Story 5; plan.md §Handed to later gates.
- **F4. A look digest cannot show the key.** data-model.md:20, spec.md:272. `encodingFields` stays at five fields, so
  two different pictures share one digest. Correction: a look with the peak key appends the key; one without appends
  nothing. Resolved: spec.md FR-008; data-model.md §New types; contract §P5; plan.md §Handed to later gates.
- **F5. Stored graphs that already hold a `key`.** contracts/shaders.md §Compatibility, spec.md:268. The validator
  ignored the unknown name with a warning (EffectGraphValidation.swift:77); now it is obeyed or refused. Graphs without
  it read as 0. Correction: both cases stated; no graph in the repository holds a `key`. Resolved: spec.md FR-007, Edge
  Cases; data-model.md §Values that change shape; contract §P5.
- **F6. The failure of the peak program cannot be tested as written.** plan.md:139. `injectedFailures`
  (EffectRenderer.swift:97) acts before the pass exists; the peak program is built later, inside `run`. Correction: an
  internal switch `emissivePeakFragment`, handed on like `forceStandardPrecision`; also stated that a failed pass is not
  tried again until the renderer is invalidated. Resolved: contract §P5; plan.md §Files, §Tests; spec.md FR-007, Files.
- **F7. "Never a zero direction" fails for long vectors on the GPU.** contracts/shaders.md:178 and `vc_dispersedRays`.
  The squared length overflows binary32 above 1.8e19, and the ray normalises to zero; the twin said "any finite" vector
  but refuses above about 1e154. Correction: ranges for both sides. Resolved: contract §P2; spec.md Input schema, Edge
  Cases.
- **F8. Grid `glow-peak` reads an eighth of seven colours.** data-model.md:91. x ÷ 9 reaches 7 at x = 63. Correction:
  min(⌊x ÷ 9⌋, 6). Resolved: data-model.md §Parity grids.
- **F9. Still 2 depends on a sky nobody fixed.** data-model.md:104, spec.md:380. With a sky that is dark at the horizon
  the signed difference red − blue is never above 0, and with a deep chamfer it never reaches 8/255 (computed).
  Correction: solid, sky and chamfer fixed, the absolute difference, at least 40 pixels (computed 90). Resolved:
  data-model.md §Stills; spec.md stills table.
- **F10. "Around the tube" has no outer edge.** data-model.md:107, spec.md:383–384. The glow ends 8 to 10 pixels out, so
  "more than 8/255 outside the mask" is false for the outer pixels. Correction: the ring 3 to 6 pixels out, ring means,
  pure tube colours. Resolved: data-model.md §Stills; spec.md stills table.
- **F11. Still 1 does not show that a vertex stage moved anything.** data-model.md:103, spec.md:379. "More than 0 and
  fewer than all pixels" holds for unmoved cubes. Correction: mask measure with the unmoved mask as control. Resolved:
  data-model.md §Stills; spec.md stills table.
- **F12. The footprint of still 3 is not one pixel.** data-model.md:105, plan.md §Pre-mortem 6. At the stated camera a
  pixel is 0.0469 units, not 0.035, and games are told to copy the formula. Correction: the formula from distance and
  field of view; spacing 0.2, half width 0.02. Resolved: data-model.md §Stills; plan.md §Pre-mortem 6.
- **F13. 2/255 cannot hold over the twin's range of P3.** spec.md:308, contracts/shaders.md:270. At 512 spacings
  binary32 is off by about 3e-5 of a spacing, a third of the thinnest edge. Correction: a footprint of at least 0.02
  spacings goes with the 512. Resolved: contract §P3; spec.md Input schema, FR-010; research.md D5.
- **F14. Scenario 1 of User Story 4 is false for tiny footprints.** spec.md:194. The edge has a floor of s · 10⁻⁴, so
  footprint 0 gives the mean 0.2001, not 0.2 (computed). Correction: the scenario starts at that floor. Resolved:
  spec.md User Story 4; contract §P3.
- **F15. A return error of 1e-12 is promised too widely.** spec.md:349. Growth 1e-3 with shift 1e3 gives 9e-11, rate 1e3
  gives 9e-12 (computed). Correction: tied to M0 … M3 and T0 … T3. Resolved: spec.md SC-004, User Story 2;
  research.md D8; contract §P4.
- **F16. The state between the two commits is only half described.** plan.md:203 and :211. No rule for another gate in
  between, and none for a GLSL fix that changes a twin after its host proof. Correction: what may not be used before W2,
  which rows wait, which run again. Resolved: plan.md §Order of work; spec.md Edge Cases P5.
- **F17. The audit script exits 1 by design while pieces are missing.** plan.md:163, quickstart.md:26. No text said when
  the form without `--before-build` may run, and if P6 is dropped the script would look in a file that never comes.
  Correction: 13, 7 and 0 misses before W1, between and after; no row before step 7; the P6 entry is changed first.
  Resolved: plan.md §Audit, §Two writers, §Checks 25; quickstart.md; spec.md FR-001, Exit gates.
- **F18. Twin and shader test rest differently for the normal of a move.** contracts/shaders.md, `Move.normal` and
  `vc_motionMoveNormal`; :490. The twin asked for growth and shift too. A zero normal gives the input on the CPU and is
  undefined on the GPU. Correction: the same condition; unit normals required. Resolved: contract §P4; spec.md FR-006,
  Edge Cases.
- **F19. FR-001 names four verdicts, the audit has five.** spec.md:246. Correction: "lift" added. Resolved: spec.md
  FR-001.
- **F20. "19 stored look digests" are 18.** plan.md:233, quickstart.md:49. The filter matches 19 tests in 18 games;
  Color Vaults has two. Correction: both numbers given. Resolved: plan.md §Checks 8; quickstart.md.
- **F21. A cap above 3.4e38 is kept on the CPU and black on the GPU.** contracts/shaders.md:546, spec.md:310.
  Correction: cap 0 … 1e6. Resolved: contract §P5; spec.md Input schema.
- **F22. Three argv fail in zsh, one estimate is too low.** spec.md:441–443, plan.md:241. Unquoted `[A-L]*` finds no
  file; row 16 builds for iOS 26.5 first. Correction: quotes; 500 s and the `-r2` rule. Resolved: spec.md Exit gates;
  plan.md §Checks 16.
- **F23. Research quotes replaced statements.** research.md D4, D8, D10 speak of what the specification "says", from
  before A3, A5 and A8. Correction: named as the draft. Resolved: research.md.

## Notes

- **Reproduced by the reader:** the model (26 checks, both digests); the audit script (exit 0 with `--before-build`,
  exit 1 with 13 misses without); 44 new API lines with the repository's own scan; the twin digest from the contract's
  Swift, debug and optimised, before and after the corrections; the four GLSL blocks in both stages, alone and together.
- **Not a finding:** all rulings of the lead stand. No formula, twin digest, test count or API count changed; the
  constants of the stills did.
- A ticked item is not evidence; the exit gates and the check rows are.
