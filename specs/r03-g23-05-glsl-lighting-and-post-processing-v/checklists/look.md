# Requirements Quality Checklist: R03-G23-05 — Aurora Geode lighting and post-processing

**Purpose**: unit tests for English for the requirements of R03-G23-05. It covers the surface classes and their caps,
the caustic lines, the translucent aurora and the readability of every sign, cues without colour, the reversible step
and its camera, glow and flash safety, GLSL ES 3.00 portability, parity, determinism and the digest, memory and cost,
stills and evidence types, licensing, originality, privacy, the premium tier and no advertising.
**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

**Note**: this custom checklist belongs to the `/speckit-checklist` step. Depth: standard. Reader: the reviewer before
the tasks step.
**Review Ownership**: this checklist is a reviewer-owned requirements-quality review artifact. Mark an item `[x]` only
when the reviewer determines that the requirements-quality criterion is satisfied. All items were drafted
unchecked and evaluated by the lead on 2026-12-27.
**Marker Semantics**: `[x]` means that the requirement text was reviewed and is adequate. It does not mean that
implementation work is complete, and it is never evidence of a property: each property is proven by its command in
quickstart.md and its run-check record. Simulator results are never device evidence.

An item that names a correction (F1 … F22) asks about the corrected text; the corrections are listed under Notes.

## Requirement Completeness

- [x] CHK001 Does every drawn part (the nine part kinds, with the aurora split into marks and curtains, and the
  backdrop) have a class with a formula, a program and an uncoded behaviour? [Completeness, Spec §C1, §Surface classes,
  §Edge Cases; contracts/shaders.md §Programs]
- [x] CHK002 Are the inputs of a frame listed completely (one or two snapshots, level, palette, variety, frame index,
  eye, `showsVerdict`, Reduce Motion, Reduce Flashing), with a clock and a random source excluded? [Completeness, Spec
  §Input schema, §Nonfunctional guardrails]
- [x] CHK003 Is the glass of slab and panes fully defined: albedo 0.30, rim, and the film thickness of facet k? (F5, R5)
  [Completeness, Spec §Surface classes, §Input schema; contracts/look.md]
- [x] CHK004 Is the share of every piece in a step stated: curtains, marks, badge light, beads, traces, ring, frame,
  plate and the dark mark? (F9, F10) [Completeness, Spec §Step shares; data-model.md §Derived values]
- [x] CHK005 Is the level camera defined by a formula with the view's aspect, and does one named declaration own it?
  (F3, R3) [Completeness, Spec §FR-007; contracts/look.md §Camera]
- [x] CHK006 Are the refused inputs listed with one reason code, the first bad field named, and at least 12 cases to
  prove it? [Completeness, Spec §Input schema, §FR-011, §SC-007; contracts/look.md §Refusal order]
- [x] CHK007 Is the scope closed on both sides, with camera limits, gestures, spoken words, registration, the replay
  golden and iOS 26.5 each assigned to a later gate? [Completeness, Spec §Canonical overrides, §Exit gates; plan
  §Carried forward]

## Requirement Clarity

- [x] CHK008 Is the height of the verdict's frame unambiguous in story, state cue and requirement: on the bed, 0.10
  below its built height? (F1, R1) [Clarity, Spec §US3 AC3, §State cues, §FR-005]
- [x] CHK009 Is "a line stays visible inside a trace" given a number per tier (at least 1.2 on tiers 0 and 1, 1.1 on
  tier 2)? (F2, R2) [Clarity, Spec §FR-003, §SC-002]
- [x] CHK010 Is it stated which snapshot a cut goes to when the step is an undo? (F7) [Ambiguity, Spec §Edge Cases;
  contracts/look.md §Cut; contracts/shaders.md §Lit drawing]
- [x] CHK011 Is it stated what a given step length of 1 … 19 does? (F8) [Clarity, Spec §FR-007, §Impossible states; plan
  §Fail-closed paths]
- [x] CHK012 Can the canonical encoding be written from the specification alone: six lines, 24 constants in order, 29
  fields, stops before backdrops, and the numbers that are not encoded? (F5) [Clarity, Spec §Canonical encoding, §Input
  schema; contracts/look.md §Canonical encoding]
- [x] CHK013 Are the places of the 1 … 4 dots exact, including the smaller spacing of a three? (F12) [Clarity, Spec §O3;
  contracts/look.md §Dots; research D6]
- [x] CHK014 Is the plate's scale stated as width only, with its top below the mark's lower face? (R6) [Clarity, Spec
  §R6, §Input schema; contracts/shaders.md §Vertex stages]
- [x] CHK015 Are "under a ray", "glowing silhouette" and "pure black" defined so that a mask can be drawn from the text?
  (F14) [Clarity, Spec §SC-002, §SC-007]

## Requirement Consistency

- [x] CHK016 Does the slab's cap read 0.04 + 0.06 · t · line in the ruling, the class table, the contract and the data
  model, with 0.04 and 0.10 as its ends in FR-003? (R2) [Consistency, Spec §R2, §FR-003, §Surface classes;
  data-model.md]
- [x] CHK017 Does FR-005 say about the plate what SC-003 measures, without an exception that covers every plate? (F6,
  R6) [Conflict, Spec §FR-005, §SC-003]
- [x] CHK018 Do all documents name the same camera for each draw: the authored one for stills and check scenes, the
  level camera for play, steps and safety draws, and the flat drawing's own in the fallback? (F3, F20) [Consistency,
  Spec §FR-007, §GL-still acceptance; contracts/shaders.md §Lit drawing]
- [x] CHK019 Are the counts the same everywhere: at most 17 draws at rest and in a step, 25 vectors in the largest
  program, 24 parity grids? (F11) [Consistency, Spec §C1, §Nonfunctional guardrails, §SC-001, §SC-008;
  contracts/shaders.md]
- [x] CHK020 Do specification and contract agree that beads and traces follow their light, also when a second curtain at
  the corner stays? (F10) [Consistency, Spec §Edge Cases, §Step shares; contracts/shaders.md §Programs]
- [x] CHK021 Do the names of the run-checks, the new files and the probe lines match between specification and plan?
  (F15) [Consistency, Spec §Exit gates, §Proposed files; plan §Run-checks]
- [x] CHK022 Does no document still treat R1 … R6 as open, or a figure as unpredicted that the plan's model gives? (F16)
  [Consistency, Spec §How figures are marked, §Model predictions; contracts/look.md; checklists/requirements.md]

## Acceptance Criteria Quality

- [x] CHK023 Are the parity criteria measurable, with tolerance (2/255 per channel, 0.5 px), grid (64 × 64), view size
  (1,024 × 1,024 px) and runtime (iOS 27.2)? (F14) [Measurability, Spec §SC-001, §FR-009]
- [x] CHK024 Does the readability criterion count every opaque piece as an occluder, including the verdict's own frame,
  and can it fail (83 of 343 dark badges miss at the frame's built height)? (F1) [Measurability, Spec §SC-003; research
  D8]
- [x] CHK025 Do the contrast limits also bind the view the player has: level camera, a running beat, 390 × 844? (F4)
  [Coverage, Spec §FR-005, §SC-003; research D12]
- [x] CHK026 Can the flash criterion fail, that is, does its sequence last longer than its 60-frame window and change a
  region by at least 0.1 (0.138 predicted)? (F13) [Measurability, Spec §US4 AC4, §SC-006; research D11]
- [x] CHK027 Is reversibility an exact criterion: bit-equal uniforms over 311 edits at N 20 … 27, kept curtains at
  weight 1, two frames byte-equal, one camera? (F3) [Measurability, Spec §SC-005]
- [x] CHK028 Is the glow criterion bounded on both sides (band at least 0.02, tier 3 below 0.005, far backdrop below 5
  %), and is it stated what a miss leads to, given the predicted 0.026? (F16) [Measurability, Spec §SC-007, §Model
  predictions]
- [x] CHK029 Does every functional requirement map to a success criterion, and every added check to a named test? (F21)
  [Traceability, checklists/requirements.md; plan §Tests by name]

## Scenario Coverage

- [x] CHK030 Are all verdict changes of a step covered: ring, frame and plate appearing or going, and a verdict that is
  equal before and after (111 of 311 edits)? (F9) [Coverage, Spec §Step shares; research D11]
- [x] CHK031 Is every kind of cut and early end (Reduce Motion, another level or tier, a new request during a step)
  covered, with the owner of the rate limits named? (F7, F18) [Coverage, Spec §Edge Cases, §Assumptions; plan §Carried
  forward]
- [x] CHK032 Are recovery requirements defined for a shader failure, uncodable parts, a glow graph above its quota, a
  context loss, a resize and a memory warning, with 0 leaked objects as the measure? (F20) [Coverage, Recovery, Spec
  §FR-011, §Edge Cases, §SC-007]
- [x] CHK033 Are the three counterexamples each tied to a rule and to a named test? [Coverage, Spec §Counterexamples,
  §SC-007; plan §Tests by name]

## Edge Case Coverage

- [x] CHK034 Are the geometric limits addressed: no cuts, a side of length 1, a corner spill, two lights on one lane, a
  half turn, four lights with 24 curtains? [Edge Case, Spec §Edge Cases]
- [x] CHK035 Is it defined what a tier change during a step does, and what "one second" means on a faster display? (F18)
  [Edge Case, Spec §Edge Cases, §Assumptions]

## Non-Functional Requirements

- [x] CHK036 Is there a cue without colour for each of the ten states, including matched, dark and stray?
  [Accessibility, Spec §State cues]
- [x] CHK037 Are Reduce Motion (cut, beat 0, byte-equal frames) and Reduce Flashing (half the glow, 0.3 … 0.7 of the
  band gain, flash limit) separate, measurable behaviours? [Accessibility, Spec §US4 AC3, §SC-006]
- [x] CHK038 Are portability, determinism and cost bounded by numbers: GLSL ES 3.00 without a new extension, constant
  loop bounds, 32 vectors, no noise or random source, 974 kB of coded copies, 30 s of host tests, and is GPU cost left
  to devices? [Non-Functional, Spec §Nonfunctional guardrails, §SC-008; plan §Memory budget]
- [x] CHK039 Are licensing, originality, privacy, no advertising and the premium tier through the shared purchase
  controller stated, with no asset, network or tracking? [Non-Functional, Spec §Canonical overrides, §GL-still
  acceptance, §Rejection as a duplicate]

## Dependencies & Assumptions

- [x] CHK040 Are the preconditions stated with their present state: the four shared pieces in the API baseline, the
  records of R03-G17-05 and R03-G19-05 pending, the base commit after the flat stills? (F15, F17) [Dependency, Spec
  §Exit gates; plan §Technical Context, §Run-checks]
- [x] CHK041 Is it stated who lifts the window share and when, so that no two gates write or lift it twice? (R4)
  [Dependency, Spec §FR-012, §R4; plan §Lift candidates]
- [x] CHK042 Are the evidence types named (command exit, independent model, GL still with SHA-256, simulator result,
  later device samples), are the unsolved scenes available to be looked at, and are predictions kept apart from
  measurements? (F19, F22) [Assumption, Spec §Exit gates, §GL-still acceptance, §Model predictions]

## Notes

- 42 items, all accepted by the lead on 2026-12-27 with the corrections in place. `/speckit-implement` reads the markers
  and does not change them.
- `Spec §FR-nnn` and `§SC-nnn` stand for FR-R03G2305-nnn and SC-R03G2305-nnn; `US3 AC3` is story 3, scenario 3; (M) is a
  figure of the plan's model.
- `checklists/requirements.md` has its own lifecycle; only its header sentence and Notes were brought up to date (F16).
- R1 … R6 are final. A repair marked DECISION goes beyond them and is applied as recommended; the lead
  confirmed all nine on 2026-12-27.
- Figures of research D11 and D12 marked "extra run" (level camera over a beat and at 390 × 844, line contrast on tier
  2, ring by share, verdict and bead counts) come from the model's own modules, not from the 99 checks of `run_all.py`.
- No repair changes an encoded value: the predicted look digest stays `346e1aa9…b3a4b3`, and no test count changes.

| Fix | File | Gap | Repair |
|---|---|---|---|
| F1 (R1) | spec.md US2, US3 AC3, state cues, SC-003 | the frame "stands over" the badge; only curtains and marks count as occluders | the frame lies on the bed around the badge; every opaque piece counts, a hidden point is 1 : 1 |
| F2 (R2), DECISION | spec.md FR-003, SC-002, R2; contracts/look.md; research.md D9 | no number says that a line is visible, so R2 could be undone unseen | contrast at least 1.2 on tiers 0 and 1, at least 1.1 on tier 2 (M 1.24 … 1.40 and 1.15 … 1.24) |
| F3 (R3) | spec.md FR-002, FR-007, SC-005, SC-006, stills; contracts/look.md, shaders.md | the level camera has no formula in the spec, no aspect, no declaration and no criterion; the backdrop follows the snapshot's bounds and would still jump | formula in FR-007, `AuroraGeodeStep.levelCamera(_:aspect:)`, a criterion in SC-005; the backdrop is centred on the camera's target |
| F4 (R3), DECISION | spec.md FR-005, SC-003, US2 AC1, edge case; research.md D12 | the contrast limits bind the authored view only, which the player never plays in | they also bind the level camera, 12 phases of a beat and 390 × 844 (M: least 3.18 and 2.41, so 0.01 of margin for a dark badge on a phone) |
| F5 (R5) | spec.md class table, constants, encoding | `glass(…)` undefined, film thickness missing, constants in another order than the contract, palettes and backdrops interleaved | defined; 24 constants in the encoded order; the encoding as in the contract; the numbers that are not encoded are named |
| F6 (R6), DECISION | spec.md FR-005, O2, R6; plan.md R6 | FR-005 excepts "the plate of the named stray band", which is every plate; O2 has 1 and 28 of 224 | frame and plate bound in the 200 scenes; elsewhere a plate may cover a badge (6 of 224 places); model figures beside the old ones |
| F7 | spec.md edge cases; plan.md; contracts/look.md, shaders.md; data-model.md | a cut, a new request and the fallback go to "the newer" snapshot, which is wrong for an undo | they go to the snapshot the step was going to |
| F8, DECISION | spec.md FR-007, edge case; plan.md; contracts; data-model.md | `setStep` accepts a length, but 1 … 19 is undefined | it cuts, as a too short given length does in R03-G20-05 |
| F9, DECISION | spec.md step shares, class table; contracts; data-model.md; research.md D11 | the ring is "scaled" (it would shrink across badges and crystal); an unchanged frame shrinks and grows again (111 of 311 edits); a mark is dark without its plate | the ring keeps its size and its luminance rises from 0.05 (largest change between two frames 0.032 instead of 0.138, M); an equal verdict stays; a mark is dark only with its plate |
| F10, DECISION | spec.md step shares, corner edge case; contracts/shaders.md; data-model.md | the spec weighs beads and traces by snapshot, the contract by light; "both curtains fade together" is false when another light keeps one; the weight of a trace is not applied anywhere | they follow their light (the contract's rule); each curtain by itself; the weight multiplies t |
| F11 | spec.md C1, guardrails, SC-008; plan.md | 21 draws in a step; about 24 vectors | 17 at rest and in a step; 25 by hand count |
| F12 | spec.md O3; research.md D6 | dots "spaced 0.18" for every number | lattice of 0.09; 0.127 on a three |
| F13, DECISION | spec.md US4 AC4, SC-006; plan.md row 24; contracts/shaders.md | 60 frames hold one window only, while the model checked 180 | 180 frames, built from the 21 distinct ones |
| F14 | spec.md SC-001, SC-002, SC-003, SC-007; plan.md; contracts/shaders.md | no view size for 0.5 px; "under a ray" and "silhouettes" undefined; pure black in no criterion; glow and shimmer unstated for the pixel contrast | 1,024 px; t above 0.25; the five classes of C8; added to SC-002; before the glow at shimmer 0 |
| F15 | spec.md exit gates, proposed files | check names without the export suffix; three rows, `AuroraGeodeStepTests.swift` and the pending records missing | the plan's names and files; both records asked for before this gate's own |
| F16 | spec.md status, marks, predictions, lessons; plan.md summary, rulings; contracts/look.md header, digest; research.md D5, D7, D8; requirements.md | rulings called open; the drafting model as source of the plan's rulings; glow, flashes, digest and occluders "not predicted"; the final row without the frame | states brought up to date, (M) introduced, final figures 3.24 and 2.43 |
| F17 | plan.md §Run-checks; quickstart.md | `<base>` is `ad5c14a7c`, but `31456159d` stored the flat stills later, so rows 1 and 28 would fail | `31456159d` |
| F18, DECISION | spec.md edge case, assumptions; plan.md carried forward; contracts/shaders.md | a tier change during a step, and a display above 60 Hz, are not addressed | the step goes on at its frame; at most 60 frame indices a second, handed to R03-G23-06 |
| F19, DECISION | spec.md stills; plan.md route; quickstart.md steps 5 and 6 | the starts of ag-001 and ag-082 must be looked at but are written nowhere | the write switch writes them in the export; only the five named stills are copied |
| F20 | spec.md edge case; contracts/shaders.md; quickstart.md | the flat fallback cannot take the level camera, and its file is not edited | stated, with the shift of up to 4.4 px |
| F21 | plan.md §Tests by name | replay, line contrast, level camera, verdict share and cut direction have no named test | a table assigns them to existing tests; the counts stand |
| F22 | contracts/shaders.md | "model 1.55" for the bed is no figure the model prints | at most 1.85/255 over the whole top, as printed |

## Proposed evaluation

By the drafting agent, for the lead. "Pass after" means that the text before the correction fails the item and the
corrected text passes it.

| Item | Proposal | Reason |
|---|---|---|
| CHK001 | pass | 15 part rows and the backdrop, programs 0 … 8, uncoded rule per part |
| CHK002 | pass | inputs listed; no time, randomness, seed or noise |
| CHK003 | pass after F5 | the glass had no definition in the class table |
| CHK004 | pass after F9, F10 | ring, equal verdict, dark mark, beads and traces were open or contradictory |
| CHK005 | pass after F3 | the spec said only that the height does not depend on the snapshot |
| CHK006 | pass | 14 refusals in the model, at least 12 asked for |
| CHK007 | pass | each later gate is named |
| CHK008 | pass after F1 | US3 still had the frame above the badge |
| CHK009 | pass after F2 | there was no number |
| CHK010 | pass after F7 | an undo would have cut to the wrong setting |
| CHK011 | pass after F8 | undefined before |
| CHK012 | pass after F5 | two orders were possible |
| CHK013 | pass after F12 | 0.18 is wrong for three dots |
| CHK014 | pass | 1.415 against 1.435 |
| CHK015 | pass after F14 | masks were left to the implementer |
| CHK016 | pass | the old cap stands only in the case for R2 in the plan |
| CHK017 | pass after F6 | the exception covered every plate |
| CHK018 | pass after F3, F20 | backdrop, steps, safety draws and fallback were open |
| CHK019 | pass after F11 | 21 and 24 in the spec, 17 and 25 in the plan |
| CHK020 | pass after F10 | two rules for one bead |
| CHK021 | pass after F15 | the probe lines matched already |
| CHK022 | pass after F16 | see F16 |
| CHK023 | pass after F14 | the view size was missing |
| CHK024 | pass after F1 | it fails with the frame at its built height |
| CHK025 | pass after F4 | the margin on a phone is 0.01 for a dark badge |
| CHK026 | pass after F13 | 2 flashes and 0.138 predicted |
| CHK027 | pass after F3 | the camera had no criterion |
| CHK028 | pass after F16 | the rule for a miss stood only in the plan and in requirements.md |
| CHK029 | pass after F21 | requirement map complete; five checks had no test |
| CHK030 | pass after F9 | the equal verdict was covered for the ring only |
| CHK031 | pass after F7, F18 | 20 and 10 frames belong to R03-G23-06 |
| CHK032 | pass after F20 | the fallback's camera was not mentioned |
| CHK033 | pass | `marksHideNoBadge`, `keptCurtainsStand`, `keyLightsTheTopNotFromBelow` |
| CHK034 | pass after F10 | the corner case was wrong when another light keeps a curtain |
| CHK035 | pass after F18 | neither was addressed |
| CHK036 | pass | ten rows, each with shape, count or place |
| CHK037 | pass | two behaviours with their own numbers |
| CHK038 | pass | every bound is a number |
| CHK039 | pass | stated in three sections |
| CHK040 | pass after F15, F17 | the base commit was one too old |
| CHK041 | pass | no sibling caller is committed on 2026-12-27, so the share is written locally |
| CHK042 | pass after F19, F22 | the unsolved scenes had no picture |
- CHK041 was accepted with the lift rule of the plan step; since 2026-12-27 R03-G20-05 lifts the window share (spec R4,
  FR-012; plan §Lift candidates).
