# Requirements Quality Checklist: R03-G22-05 — Moire Observatory lighting and post-processing

**Purpose**: unit tests for English for the requirements of R03-G22-05. It covers the star visibility rule, the fringes,
the pixel-wide lines, the dials and the reversible change, cues without colour, glow and flash safety, GLSL ES 3.00
portability, parity, determinism and the digest, memory and cost, stills and evidence types, licensing, originality,
privacy, the premium tier and no advertising.
**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

**Note**: this custom checklist belongs to the `/speckit-checklist` step. Depth: standard. Reader: the reviewer before
the tasks step.
**Review Ownership**: this checklist is a reviewer-owned requirements-quality review artifact. Mark an item `[x]` only
when the reviewer determines that the requirements-quality criterion is satisfied. The lead reviewed all items on
2026-12-27.
**Marker Semantics**: `[x]` means that the requirement text was reviewed and is adequate. It does not mean that
implementation work is complete, and it is never evidence of a property: each property is proven by its command in
quickstart.md and its run-check record. Simulator results are never device evidence.

An item that names a correction (F1 … F22) asks about the corrected text; the corrections are listed under Notes.

## Requirement Completeness

- [x] CHK001 Does every one of the 24 surface classes and the backdrop have a formula, a program and, where it is coded,
  an uncoded behaviour? [Completeness, Spec §Surface classes, §Q11, §Edge Cases; contracts/shaders.md §Programs]
- [x] CHK002 Are the inputs of a frame listed completely (one or two snapshots, level, palette, variety, frame index,
  camera, view size, three accessibility flags), with a clock and a random source excluded? [Completeness, Spec §Input
  schema, §Nonfunctional guardrails]
- [x] CHK003 Is it stated where on the board the fringe is drawn and where it ends, so that no pool can shine off the
  sky? (F1) [Gap, Spec §Q2, §FR-004, §SC-002]
- [x] CHK004 Are width, fade and edge defined for bars, and radius, opacity and outline for balls? (F5) [Completeness,
  Spec §Q1, §FR-003; contracts/shaders.md §Vertex rules]
- [x] CHK005 Is the camera of every figure and every draw named, with the view's aspect, and that of the flat fallback?
  (F6) [Gap, Spec §FR-011, §Edge Cases; contracts/look.md §The CPU twin]
- [x] CHK006 Are all visibility bounds of the refusal listed in the specification, in one refusal order with one reason
  code, and proven by at least 12 cases? (F18) [Completeness, Spec §Input schema, §FR-011, §SC-008; contracts/look.md
  §Refusal order]
- [x] CHK007 Is the scope closed on both sides, with camera limits, gestures, the contrast flag, registration, the
  replay golden and iOS 26.5 each assigned to a later gate? [Completeness, Spec §Canonical overrides, §Exit gates; plan
  §Carried forward]

## Requirement Clarity

- [x] CHK008 Are "front pixel", "within 3 pixels", "connected group" and the phase of shimmer and breathing defined, so
  that two people measure the same number? (F8) [Clarity, Spec §Star visibility rule]
- [x] CHK009 Is it stated on which tiers and meshes the visibility rule is claimed and tested? (F9) [Ambiguity, Spec
  §Star visibility rule, §FR-005, §SC-001]
- [x] CHK010 Is "the new snapshot" unambiguous for a cut when the change is an undo, a tier step or falls back? (F21)
  [Ambiguity, Spec §Q7, §Edge Cases; contracts/look.md §The change]
- [x] CHK011 Is it stated what a given change length of 1 … 17 or above 60 does? (F14) [Gap, Spec §Q7, §FR-007]
- [x] CHK012 Can the canonical encoding be written from the documents alone: six lines, 5 colours and 22 numbers, 32
  fields, palettes before backdrops, contrast values last, and the sizes that are not encoded? (F5) [Clarity,
  data-model.md §Canonical encoding; contracts/look.md]
- [x] CHK013 Is the glow band defined so that its mask can be drawn, and is it stated what a miss leads to? (F12)
  [Clarity, Spec §SC-006; plan §Rulings, R10]
- [x] CHK014 Is the tooth described by sector, inner and outer radius, length ratio and light, and is the reason given
  why the rotation dial has none? [Clarity, Spec §Q5, §SC-004]

## Requirement Consistency

- [x] CHK015 Do rule, requirement, schema, class table, contract and data model agree on the rods: 0.30, no glow, 2.2
  and 1.3 beside a star? (F7, F10) [Consistency, Spec §Star visibility rule, §FR-005, §Impossible states; R1]
- [x] CHK016 Do the class table and the contract give the free pip the cap of a low sector? (F10) [Consistency, Spec
  §Surface classes; contracts/look.md; R2]
- [x] CHK017 Is the factor 2.4 bound to the face to the viewer wherever it appears? [Consistency, Spec §US4 AC1,
  §SC-004; data-model.md §Light at rest; R3]
- [x] CHK018 Do all statements on mirrored frames leave out dials, field and tally, or name the test seam? (F11)
  [Conflict, Spec §US4 AC2, §SC-005, §Impossible states; data-model.md; R4]
- [x] CHK019 Do schema, contract and refusals agree on starOut + starIn = 1, capLimit 0.26 … 0.40 and N within 18 … 60?
  [Consistency, Spec §Input schema, §Q7; contracts/look.md; R5, R6, R7]
- [x] CHK020 Are the counts and lengths equal in all documents: 761 of 909 bars, 83 targets with enlarged caps, half a
  strip 0.272, 16 shifts on the simulator? (F13) [Consistency, Spec §Q1, §Q4, §US3, §SC-003; research D0, D4; R11]
- [x] CHK021 Do the documents say of a turn only what is true of it: parallel lines, unlike line distances, no common
  opacity? (F3) [Conflict, Spec §Q7, §Model predictions; contracts/look.md §Host tests]
- [x] CHK022 Do the uniform names of the look keep clear of the names that the shared light already uses? (F2)
  [Conflict, contracts/shaders.md §Programs and uniform vectors]
- [x] CHK023 Do the names of run-checks, files, tests and probe lines match between specification, plan, contracts and
  quickstart, and do the test counts add up (24, 1, 1; 5, 9, 5)? [Consistency, Spec §Exit gates, §Files; plan
  §Run-checks]

## Acceptance Criteria Quality

- [x] CHK024 Can the visibility criterion fail, and does it fail for the flat drawing (4 and 2 pixels, contrast 1.29)?
  [Measurability, Spec §Star visibility rule, §SC-001, §Counterexamples]
- [x] CHK025 Are the parity criteria measurable, with tolerance (2/255 per channel, 0.5 px), grid (64 × 64), view sizes
  and runtime? (F16) [Measurability, Spec §FR-009, §SC-006]
- [x] CHK026 Does the fringe criterion cover every place of the board, not only the sky, with 510 stars and bounds of
  0.487 and 0.25? (F1) [Measurability, Spec §SC-002]
- [x] CHK027 Can the flash criterion fail, that is, does its sequence last longer than its 60-frame window and change a
  region by at least 0.1? (F15) [Measurability, Spec §SC-007]
- [x] CHK028 Is reversibility an exact criterion: 391 edits, N 22 … 27, bit-equal uniforms, two edits byte-equal?
  [Measurability, Spec §SC-005]
- [x] CHK029 Does every functional requirement map to a success criterion, and every promised check to a named test?
  (F19) [Traceability, checklists/requirements.md; plan §Tests by name]

## Scenario Coverage

- [x] CHK030 Are all verdict changes covered: rods or hoop that appear, go, move, or stay the same (256 of 391 edits)?
  (F4) [Coverage, Spec §Q7, §Surface classes; contracts/look.md §The change]
- [x] CHK031 Is every kind of cut covered (two layers, level, tier, detail row, N = 0, bad frame, Reduce Motion, a new
  edit), with the owner of the rate limit named? (F21) [Coverage, Spec §Q7, §Edge Cases, §Assumptions]
- [x] CHK032 Are recovery requirements defined for a refused snapshot, uncodable parts, a shader failure, a glow graph
  above its quota, a context loss, a resize and a memory warning, with 0 leaked objects as the measure? (F21) [Coverage,
  Recovery, Spec §FR-011, §Edge Cases, §SC-008; plan §Fail-closed paths]
- [x] CHK033 Are the three counterexamples each tied to a rule and to a named test? [Coverage, Spec §Counterexamples,
  §SC-008; plan §Tests by name]

## Edge Case Coverage

- [x] CHK034 Are the geometric limits addressed: no star, two stars side by side, a layer without light, equal layers, a
  90° turn, half a period, a locked layer, a forbidden star beside the console? [Edge Case, Spec §Edge Cases; R8]
- [x] CHK035 Is it stated what "one second" means on a display faster than 60 Hz? (F20) [Gap, Spec §Assumptions; plan
  §Carried forward]

## Non-Functional Requirements

- [x] CHK036 Is there a cue without colour for each of the eleven states? [Accessibility, Spec §State cues]
- [x] CHK037 Are Reduce Motion, Reduce Flashing and increased contrast three separate, measurable behaviours, including
  the missing fringe with increased contrast? (F22) [Accessibility, Spec §FR-004, §SC-007, §Accessibility]
- [x] CHK038 Are portability, determinism, memory and cost bounded by numbers: GLSL ES 3.00 without extensions, constant
  loops, 32 vectors, 19 draws, the bytes at rest and in a change, 30 s of host tests, and is GPU cost left to devices?
  (F22) [Non-Functional, Spec §Nonfunctional guardrails; plan §Memory budget]
- [x] CHK039 Are licensing, originality, privacy, no advertising and the premium tier through the shared purchase
  controller stated, with no asset, network or tracking? [Non-Functional, Spec §Canonical overrides, §GL-still
  acceptance, §Rejection as a duplicate]

## Dependencies & Assumptions

- [x] CHK040 Is it stated who installs the window share, that it is not in HEAD yet, and what this gate does until then?
  (F17) [Dependency, Spec §Reuse, §FR-012; plan §Window share branches; contracts/window-share.md; R9]
- [x] CHK041 Are the preconditions stated with their present state: the shared pieces in the API baseline, the open
  proofs of R03-G17-05 and R03-G19-05, the base commit? [Dependency, Spec §Reuse, §Exit gates; plan §Run-checks]
- [x] CHK042 Are the evidence types named (command exit, independent model, GL still with SHA-256, simulator result,
  source pins, later device samples), and predictions kept apart from measurements? (F12) [Assumption, Spec §Exit gates,
  §Model predictions, §GL-still acceptance]

## Notes

- 42 items, all accepted by the lead on 2026-12-27; the nine repairs marked DECISION are accepted as written.
  `/speckit-implement` reads the markers and does not change them.
- `Spec §FR-nnn` and `§SC-nnn` stand for FR-R03G2205-nnn and SC-R03G2205-nnn; `US3 AC3` is story 3, scenario 3; (M) is a
  figure of the plan's model, "extra run" one that its modules give and `run_all.py` does not print.
- R1 … R11 are final. R3, R5, R6, R7, R8 and R11 were carried into all documents correctly; R1, R2, R4, R9 and R10 had
  the remainders of F7, F10, F11, F12 and F17. A repair marked DECISION goes beyond the rulings, is written into the
  documents as recommended and was accepted by the lead on 2026-12-27.
- The model ran again on 2026-12-27: 60 of 60 checks, look digest `4943cfa0…af4427`, prediction digest
  `1c8d0923…4dc1d4`. No repair changes an encoded value or a test count.

| Fix | File | Gap | Repair |
|---|---|---|---|
| F1, DECISION | spec.md Q2, US2, FR-004, SC-002; contracts/look.md, shaders.md; data-model.md; plan.md | the board reaches 1.0 beyond the outermost points, and there 228 whole points in 120 of 200 scenes are lit by every layer (M, extra run): pools without a star. Only the model leaves them out | the fringe ends 0.5 beyond the outermost points and lies on the front face only, as in the model; tests 10 and 11 cover the whole board |
| F2 | contracts/shaders.md; quickstart.md | the look declares `u_sky` as `vec4` in four programs, but `u_sky` is the shared ambient colour (`vec3`): no program with both compiles | own name `u_grid`; the rule that no own uniform takes a shared name |
| F3 | contracts/look.md test 22; spec.md predictions; data-model.md; research.md D5 | test 22 asks for equal line distances in every frame, which is false in all 204 turns (period ÷ length of the normal); "at least 0.669 together" holds only where the gratings coincide | angles are compared in every frame, lines only in a slide; 0.669 for a slide, 0.425 each in a turn |
| F4, DECISION | spec.md Q7, class rules; contracts; data-model.md; research.md | "rods and hoops follow the same shares" makes an unchanged hoop shrink and grow in 256 of 391 edits; the model keeps it | an equal verdict, and rods between two solved skies, are drawn once with share 1; `sameVerdict` in `MoireChange` |
| F5, DECISION | spec.md Q1, FR-003, class table; contracts | the ball has "the opacity of Q1", which holds the fade, while the shader leaves the fade and the weight out; the outline of the flattened mesh reaches 0.8436 of its radius, so the soft edge is cut to a polygon | opacity 0.85 · weight · edge without fade, as in the model; vertices 1 ÷ 0.84 farther out; 0.84 is a mesh size, not encoded |
| F6, DECISION | spec.md FR-011, schema, edge case, assumptions; contracts; plan.md | no document names the camera; the scene compiler's leaves out the aspect, but every figure at 390 × 844 uses it; the flat fallback cannot take one | the shared authored camera with aspect, an optional `camera`; the fallback keeps its own, said so |
| F7 (R1) | spec.md visibility rule, SC-001, impossible states | the fifth point of the rule is missing; "glowing rods on an unsolved sky" is left over | point 5; rods are among what never glows, and are absent on an unsolved sky |
| F8 | spec.md visibility rule | front pixel, 3 pixels, connection and shimmer phase undefined | centre covered in front; a square of 7 × 7; 8 neighbours; shine 1 |
| F9, DECISION | spec.md visibility rule, US1, FR-010, SC-001; plan.md; test 13 | claimed for tiers 0 … 3 but modelled and tested on one; "only glow and shimmer differ" though the meshes differ | an extra run gives the same least figures on all four detail rows; the host test runs tiers 0 and 3 |
| F10 (R1, R2) | contracts/look.md | "Changes to the spec's surface table" still shows the values from before the rulings | replaced by the rule for classes with a share |
| F11 (R4) | spec.md SC-005, impossible states | "a mirrored frame that differs" is impossible, yet dials, field and tally differ by Q7 | the exception is written there too |
| F12 (R10) | spec.md marks, SC-006, SC-007, predictions | glow, flashes, vectors and digest called "not predicted"; the band undefined; what a miss leads to stands only in the plan | (M) introduced, figures given, band and miss rule in SC-006 |
| F13 | spec.md Q1, Q4, US3; contracts/shaders.md; research.md D4 | half a strip 0.24 (model 0.272); "bars 0.447 apart" (the lines are, bars 0.894); 87 targets with enlarged caps (model 83); 64 shifts on the simulator in US3, 16 in SC-003 | 0.272, both distances, 83, 16 |
| F14, DECISION | spec.md Q7, FR-007; contracts; data-model.md; plan.md | `length` is a parameter, but 1 … 17 and above 60 are undefined | they cut, as in R03-G23-05 |
| F15, DECISION | spec.md US5, SC-007; plan.md row 25; contracts/shaders.md | 60 frames hold one window, so "any 60-frame window" is one; the model used 180 | 180 frames built from the 23 distinct ones; 10 samples a window for the beat |
| F16, DECISION | spec.md FR-009, SC-006; contracts/shaders.md | 0.5 pixels without a view size | 256 × 256, where the rules widen, and 1,024 × 1,024 |
| F17 (R9) | spec.md FR-012, exit gates, files; plan.md; contracts/window-share.md; research.md; quickstart.md | install still conditional, "recommended", "branch C today" | R03-G20-05 installs, branch A is the plan and waits for it; B and C only if the order changes |
| F18 | spec.md FR-011, schema | "in the order of the schema" is not the contract's order; the bounds for stray, forbidden star and rods are missing | the contract's order and all six bounds |
| F19 | plan.md §Tests by name; contracts/look.md | ring, mast and ball rules, caps 0.20 apart, new dials at frame 0, the end of a cut and others have no named test | a table assigns them to existing tests; the counts stand |
| F20, DECISION | spec.md assumptions; plan.md carried forward | beat, change and flashes count frames; a faster display would double them | at most 60 frame indices a second, handed to R03-G22-06 |
| F21 | spec.md Q7, edge cases; contracts; data-model.md; plan.md | the end of a cut is "the new snapshot"; a tier step in a change, a refused end and a fallback in a change are open | all end on the setting the change was going to; a refused setting keeps the picture |
| F22 | spec.md US2, FR-004, guardrails | the fringe MUST be shown, yet increased contrast removes it; the bytes of a change stand only in the plan | exception named; at most 541,696 bytes more |

## Proposed evaluation

By the drafting agent, for the lead. "Pass after" means that the text before the correction fails the item and the
corrected text passes it.

| Item | Proposal | Reason |
|---|---|---|
| CHK001 | pass | 24 classes and the backdrop, programs 0 … 9, uncoded rule per coded part |
| CHK002 | pass after F6 | the camera had no way in |
| CHK003 | pass after F1 | 228 pools without a star would have been drawn |
| CHK004 | pass after F5 | two opacities for one ball, and a cut edge |
| CHK005 | pass after F6 | no camera was named |
| CHK006 | pass after F18 | 22 cases in the model, 12 asked for |
| CHK007 | pass | each later gate is named |
| CHK008 | pass after F8 | four terms were open |
| CHK009 | pass after F9 | four tiers claimed, one looked at |
| CHK010 | pass after F21 | an undo could have cut to the wrong setting |
| CHK011 | pass after F14 | undefined before |
| CHK012 | pass after F5 | the encoding was complete; the sizes outside it were not named |
| CHK013 | pass after F12 | band and miss rule stood only in the plan |
| CHK014 | pass | 0.24 P to 0.14 P, 1.6 times, 0.20 against 0.08 |
| CHK015 | pass after F7, F10 | one glowing rod and one 0.45 were left |
| CHK016 | pass after F10 | the spec was right, the contract still quoted the old row |
| CHK017 | pass | front face in all three places; 2.33 in the mean is explained |
| CHK018 | pass after F11 | the impossible states contradicted Q7 |
| CHK019 | pass | the three values agree |
| CHK020 | pass after F13 | four figures differed |
| CHK021 | pass after F3 | test 22 could not have passed |
| CHK022 | pass after F2 | four programs would not have compiled |
| CHK023 | pass | names read one by one; 24 + 1 + 1 + 41 = 67 |
| CHK024 | pass | it fails there on size and on contrast |
| CHK025 | pass after F16 | the view size was missing |
| CHK026 | pass after F1 | the grid ended with the sky's cells |
| CHK027 | pass after F15 | 1 flash and 0.1281 predicted |
| CHK028 | pass | 59,823 frames in the model |
| CHK029 | pass after F19 | requirement map complete; ten checks had no named test |
| CHK030 | pass after F4 | the unchanged verdict was wrong |
| CHK031 | pass after F21 | the ten frames between cuts belong to R03-G22-06 |
| CHK032 | pass after F21 | refused end and fallback in a change were open |
| CHK033 | pass | `crossingsAreNoPools`, `drawnIsNotSeen`, `aHardLineComesAndGoes` |
| CHK034 | pass | each has its own case |
| CHK035 | pass after F20 | not addressed before |
| CHK036 | pass | eleven rows, each with shape, count, place or motion |
| CHK037 | pass after F22 | FR-004 contradicted the contrast mode |
| CHK038 | pass after F22 | every bound is a number |
| CHK039 | pass | stated in three sections |
| CHK040 | pass after F17 | three documents still treated R9 as open |
| CHK041 | pass | `76fd3f497` is still the last commit that touched the game |
| CHK042 | pass after F12 | predictions were listed as missing |
