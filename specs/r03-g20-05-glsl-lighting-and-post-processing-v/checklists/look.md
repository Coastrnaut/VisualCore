# Requirements Quality Checklist: R03-G20-05 — Time-Lock Labyrinth lighting and post-processing

**Purpose**: unit tests for English for the requirements of R03-G20-05. It covers the surface classes and their caps,
cues without colour, the ghost trails, the doors and dials, the reversible step, glow and flash safety, GLSL ES 3.00
portability, parity, determinism and the digest, memory and cost, the `GhostTrail` lift, stills and evidence types,
licensing, originality, privacy, the premium tier and no advertising.
**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

**Note**: this custom checklist belongs to the `/speckit-checklist` step. Depth: standard. Reader: the reviewer before
the tasks step.
**Review Ownership**: this checklist is a reviewer-owned requirements-quality review artifact. Mark an item `[x]` only
when the reviewer determines that the requirements-quality criterion is satisfied. All items were drafted unchecked.
**Marker Semantics**: `[x]` means that the requirement text was reviewed and is adequate. It does not mean that
implementation work is complete, and it is never evidence of a property: each property is proven by its command in
quickstart.md and its run-check record. Simulator results are never device evidence.

An item that names a correction (F1 … F21) asks about the corrected text; the corrections are listed under Notes.

## Requirement Completeness

- [x] CHK001 Does every one of the eleven part kinds have a class with a formula, a program and an uncoded behaviour, so
  that no part is left to the implementer? [Completeness, Spec §Surface classes, §Edge Cases; contracts/shaders.md
  §Programs]
- [x] CHK002 Are the inputs of a frame listed completely (one or two snapshots, level, look, palette, variety, frame
  index, Reduce Motion, Reduce Flashing), with a clock excluded? [Completeness, Spec §Input schema, §FR-010]
- [x] CHK003 Is the length of a step defined for every accepted look, including a scaled value below 16 (raised to 16)
  and a given length of 1 … 15 (a cut)? (F9) [Completeness, Spec §FR-007; contracts/look.md `transitionLength`]
- [x] CHK004 Are the refused inputs listed with one reason code, the field named first, and at least 12 cases to prove
  it? [Completeness, Spec §FR-011, §SC-007; research D8]
- [x] CHK005 Are the readability bounds of the pane stated as an outcome: slat ratio at least 1.76, traveler behind a
  pane at least 3 times the pane over the bed? (F6) [Completeness, Spec §US1 AC3, §SC-005]
- [x] CHK006 Is the scope closed on both sides, with presenter, camera, scrub, spoken descriptions, registration and iOS
  26.5 each assigned to a later gate? [Completeness, Spec §Canonical overrides, §Exit gates]

## Requirement Clarity

- [x] CHK007 Is the cap of a closed sector a number of its own (0.25 · closedShade = 0.1625), so that "darker than an
  open sector" is unambiguous at every normal? (F1) [Clarity, Spec §FR-005, §Surface classes]
- [x] CHK008 Is the motion of a slot pointer stated as a shift along its circle and not as a turned sphere, with the
  0.1000 mismatch that rules the turn out? (F3) [Clarity, Spec §Clarifications Q2; research D4]
- [x] CHK009 Are the pane's across coordinate, the side of slot 0 and the normal at closure c defined for doors along x
  and along z? (F5) [Clarity, Spec §FR-005, §Surface classes; contracts/shaders.md]
- [x] CHK010 Is "red" bound to the warning-red constant, so that the reddish sentinel colours of the palettes do not
  break the rule? (F12) [Ambiguity, Spec §FR-006, §Input schema, §Impossible states]
- [x] CHK011 Are the ranges of beat period and step length stated as values before the pace is applied? (F9) [Clarity,
  Spec §Limits, §Input schema]
- [x] CHK012 Can the canonical encoding be written from the specification's sentence alone, or is the contract's order
  (light before the numbers, all stops before all backdrops) needed to decide it? [Ambiguity, Spec §Canonical encoding;
  data-model.md §Canonical encoding; plan R5]
- [x] CHK013 Is each class luminance comparison defined as a mean over a mask of at least 4 px, before the glow and with
  pulse and rhythm 0? (F20) [Clarity, Spec §Class luminance order, §SC-002]

## Requirement Consistency

- [x] CHK014 Do specification, plan and contracts agree on a step whose two snapshots do not match (the drawing cuts to
  the step's end tick)? (F8) [Consistency, Spec §Edge Cases, §FR-007; plan §Fail-closed paths; contracts/look.md]
- [x] CHK015 Do all documents agree that an uncoded part stands still during a step, while the traveler, which has no
  codes, moves? (F7) [Consistency, Spec §Edge Cases; contracts/shaders.md §Uniforms]
- [x] CHK016 Does User Story 3 ask for the same scenes and ticks as the success criterion that measures it? (F18)
  [Consistency, Spec §US3, §SC-003]
- [x] CHK017 Are the uniform-vector figures the same everywhere: limit 32, largest declared list 20? (F5) [Consistency,
  Spec §Nonfunctional guardrails; contracts/shaders.md §Programs; plan §Technical Context]
- [x] CHK018 Do the names of the run-checks and the fields of the printed probes match between specification and plan?
  (F13, F15) [Consistency, Spec §Exit gates, §Lessons applied up front; plan §Run-checks]
- [x] CHK019 Do the class count (22), the backdrop's five palettes and the grid count (27) agree between the class
  table, the success criterion and the contract's enumeration? [Consistency, Spec §SC-001; contracts/look.md
  `LabyrinthPartClass`]
- [x] CHK020 Is the rule for a refused variety value the same in the edge case, the failure table and the initialisers?
  (F10) [Consistency, Spec §Edge Cases; plan §Fail-closed paths; contracts/look.md `LabyrinthVariety`]

## Acceptance Criteria Quality

- [x] CHK021 Are the parity criteria measurable, with tolerance (2/255 per channel, 0.5 px), grid (64 × 64), view size
  (512 × 512 px) and runtime (iOS 27.2) named? (F19) [Measurability, Spec §SC-001, §FR-009]
- [x] CHK022 Can the class-order criterion fail for every ordered class, given that no still holds an unwalked tile, a
  dim goal ring or a contact frame? (F4) [Measurability, Spec §SC-002; research D10]
- [x] CHK023 Can the flash criterion fail, that is, do its scenes change a region by at least 0.1 (0.4654 and 0.4566
  predicted against 0.0457 of the former scene)? (F2) [Measurability, Spec §SC-006; research D9]
- [x] CHK024 Is reversibility stated as an exact criterion: bit-equal states over 1,365 steps at N 16 … 20, every moved
  vertex within 1e-12, two frames byte-equal? (F3) [Measurability, Spec §SC-004]
- [x] CHK025 Is the glow criterion bounded on both sides (band at least 0.02, far backdrop below 5 %, tier 3 below
  0.005) with its measuring size? [Measurability, Spec §SC-005]
- [x] CHK026 Does every functional requirement map to at least one success criterion? [Traceability,
  checklists/requirements.md; Spec §Requirements, §Success Criteria]

## Scenario Coverage

- [x] CHK027 Are requirements stated for each verdict (escaped, caught, stranded) and for a traveler that is caught on
  the exit, with the goal ring's rule for each? [Coverage, Spec §FR-006, §US3 AC3, §Counterexamples 2]
- [x] CHK028 Is every kind of cut (Reduce Motion, a longer jump, a change of the patterns) covered by the limit of 10
  frames between two cuts, and is the owner of that limit named? (F21) [Coverage, Spec §Assumptions; plan
  §Carry-forward]
- [x] CHK029 Is the flash limit addressed for playback in one direction without rests, and not only for opposite steps?
  (F2) [Coverage, Spec §Model predictions, §SC-006]
- [x] CHK030 Are recovery requirements defined for a shader failure, a context loss, a resize and a memory warning, with
  0 leaked objects as the measure? [Coverage, Recovery, Spec §FR-011, §Edge Cases, §SC-007]
- [x] CHK031 Are the three counterexamples each tied to a rule and to a named test? [Coverage, Spec §Counterexamples,
  §SC-007; plan §Tests by name]

## Edge Case Coverage

- [x] CHK032 Are the boundary cases of gates and time addressed: a gate never open, a gate always open, a loop wrap, the
  first and last tick, and a horizon of 120 with 121 echoes? [Edge Case, Spec §Edge Cases]
- [x] CHK033 Is it defined that an echo coordinate without a tick never emits, in words that hold near tick 0? (F11)
  [Edge Case, plan §Fail-closed paths; contracts/ghost-trail.md]

## Non-Functional Requirements

- [x] CHK034 Is there a cue without colour for every state of the ten rows, including past against future and open
  against closed? [Accessibility, Spec §State cues]
- [x] CHK035 Are Reduce Motion (cut, beat 0, byte-equal frames) and Reduce Flashing (half the glow plus the limiter)
  specified as separate, measurable behaviours? [Accessibility, Spec §US4 AC3, §SC-006]
- [x] CHK036 Are portability and determinism bounded: GLSL ES 3.00, no new extension, constant loop bounds, no time,
  noise or random source, one digest on host and iOS 27.2? [Non-Functional, Spec §Nonfunctional guardrails, §FR-010]
- [x] CHK037 Are memory (about 57 MB of targets, 566,016 and 291,840 bytes of copies), draws (32 of 48) and test time
  (30 s, group e at most 459 s) given as numbers, and is GPU cost left to devices? [Non-Functional, Spec §Nonfunctional
  guardrails, §SC-008]
- [x] CHK038 Are licensing, originality, privacy, no advertising and the premium tier through the shared purchase
  controller stated, with no asset, network or tracking? [Non-Functional, Spec §Canonical overrides, §GL-still
  acceptance, §Rejection as a duplicate]

## Dependencies & Assumptions

- [x] CHK039 Are the preconditions stated with their present state: the records of R03-G20-04 and R03-G19-05 awaited,
  the three shared pieces in the API baseline? (F14, F17) [Dependency, Spec §Reuse, §Exit gates; quickstart
  §Prerequisites]
- [x] CHK040 Is the lift justified by two real callers, and is it stated what the two-caller rule means if the GLSL half
  of Pendulum Timeglass's forwarding is reverted? [Conflict, Spec §FR-012, §Clarifications Q1; contracts/ghost-trail.md
  §Forwarding]
- [x] CHK041 Are the evidence types named (command exit, independent model, GL still with SHA-256, simulator result,
  later device samples), and are predictions kept apart from measurements? (F14) [Assumption, Spec §Exit gates, §Model
  predictions]

## Notes

- 41 of 41 items satisfied, evaluated by the lead on 2026-12-27 after the corrections below. `/speckit-implement` reads
  the markers and does not change them.
- `Spec §FR-nnn` and `§SC-nnn` stand for FR-R03G2005-nnn and SC-R03G2005-nnn; `US3 AC3` is story 3, scenario 3.
- `checklists/requirements.md` has its own lifecycle; only its Notes were brought up to date (F14).
- The figure for playback in one direction (at most 2 flashes, F2) comes from an extra run of the model's own raster
  over the 100 target runs; it is not part of `run_all.py` and its 108 compared figures.
- Corrections made at this step. R1 … R4, R6 and R7 are the plan's rulings; R5 stays in the plan and the contracts.

| Fix | File | Old meaning | New meaning |
|---|---|---|---|
| F1 (R1) | spec.md FR-005, class table, predictions; plan.md R1; research.md D3 | a closed sector is capped at 0.25, so a closed sector as written reaches the open sector's range; ratio at the trough "at least 1.027" | cap 0.25 · closedShade = 0.1625; open ÷ closed at least 1.13, 1.19 in use, 1.026 at the pulse's trough (model 1.0266) |
| F2 (R2, R3) | spec.md US4, FR-010, SC-006, test time, predictions, assumptions | tl-094 ticks 1 and 2, 60 frames without rests; at most 2 flashes, doors only | tl-015 ticks 2 and 3 and tl-019 ticks 1 and 2, 180 frames each, at least 6 resting frames between opposite steps; traveler and echo swings counted |
| F3 (R4) | spec.md clarification 2, US4 AC1, SC-004 | a pointer turns about its axis; moved centres meet the next tick | a pointer is shifted by its turned centre; every moved vertex meets the next tick within 1e-12 |
| F4 (R6) | spec.md SC-002 | class order on the five stills only | also on tl-001's start at tick 4 and tl-063's step 4 → 5 at frame 9 |
| F5 (R7) | spec.md predictions, class rules, portability | half presence from 0.4552; rails of one colour; at most 19 vectors; pane normal and slot side unstated | from 0.4409; rails 0.0454 … 0.0821 over three colours; 20 vectors; pane ranges over all tiers' film; normal and side stated |
| F6 | spec.md SC-005, predictions; plan.md tests; research.md D5 | slat ratio at least 1.77 (the model's least is 1.7685, so the test would fail); the 3-times bound of US1 AC3 in no criterion | slat ratio at least 1.76; the 3-times bound in SC-005 and in `panesShowThePattern` |
| F7 | spec.md edge case; contracts/shaders.md `u_body` | an uncoded part is only kept from pane and pointer rules; the traveler's flag undefined | an uncoded part stands still during a step; the traveler has no codes and its flag is 1 |
| F8 | spec.md edge case; plan.md failure table; contracts/look.md | "the newer" snapshot in one place, the lower tick in another | the drawing cuts to the step's end tick; only the state builder alone rests on the lower tick |
| F9 | spec.md FR-007, limits; data-model.md; contracts/look.md; plan.md failure table | an accepted look of 16 or 17 frames gives N = 15 at pace 1.1; a given length of 1 … 15 undefined | a smaller value is raised to 16, as in R03-G19-05; a given length of 1 … 15 cuts; ranges are before the pace |
| F10 | plan.md failure table | a variety out of range throws and the last look stays | an entry's bad variety gives neutral values; the throwing initialiser names the refusal |
| F11 | plan.md failure table | tick −1 takes the ghost floor | tick −1 has presence 0 and no emission; its weight follows the distance |
| F12 | spec.md FR-006, impossible states | no other part may be red | no other class may use the warning red |
| F13 | spec.md exit gates | check names without the export suffix; `stills-sums-27` missing | the plan's names |
| F14 | spec.md reuse, SC-005, SC-008, predictions; plan.md summary, rulings; requirements.md Notes | three pieces awaited; "a lift, if accepted"; band gain, counts and digest not predicted | pieces in the baseline; the lift is decided; predictions named with their source |
| F15 | spec.md lessons | `PROBE flash` without the largest change; `PROBE reversible` without the naive count | both fields listed |
| F16 | contracts/look.md header; data-model.md encoding | "plan §Open rulings"; tier 3 has no glow fields | "plan §Rulings"; tier 3 writes the one word "none" |
| F17 | quickstart.md | the still table wrapped into prose; the pin suite not skipped; R03-G20-04 missing, step 3 without its precondition | a table; `--skip` as in row 22; both records named |
| F18 | spec.md US3 | every level at every tick | every level at its focus tick, the five still levels at every tick, as SC-003 |
| F19 | spec.md SC-001 (and SC-006) | no view size for 0.5 px; no scene for the beat period | 512 × 512 px, as in R03-G19-05; tl-015's target at rest on tick 2 |
| F20 | spec.md class rules, order, key entities | metal(k) with an unused k; order without its measure; d(p) in two owners | metal; class means over masks; d(p) belongs to the twin |
| F21 | spec.md assumptions; plan.md carry-forward | the 10-frame limit for Reduce Motion only (plan) or without pattern changes (spec) | for every cut, whatever its cause |
| F22 | spec.md encoding (CHK012); contracts/ghost-trail.md proof 3 (CHK040) | the field order not located; a reverted GLSL half stays shared with one caller | the order stands in data-model.md; the GLSL half stays shared with Phase Garden (R03-G21-05) as its second caller |
