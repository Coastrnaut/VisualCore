# Requirements Quality Checklist: R03-G22-06 — Moire Observatory touch and spatial interaction

**Purpose**: unit tests for English for the requirements of R03-G22-06. It covers completeness, UX clarity,
accessibility, depth picking, GLSL ES 3.00 portability, determinism, memory and performance, the pacer and its flash
limits, shared reuse, licensing and originality, paid content, privacy and no ads, edge cases, testing and evidence.

**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

**Note**: drafted by an independent reader who did not write the documents. The items test how the requirements are
written, not the implementation. The lead accepted the findings (F1 … F14), the documents were
corrected, and on 2026-12-27 the lead evaluated every item against the corrected text: 40 of 40 hold.

**Review Ownership**: the lead reviews each item against the corrected text and marks it `[x]` only when the criterion
is met.

**Marker Semantics**: `[x]` means that the wording was reviewed and is good enough. It does not mean that anything is
built.

A checked box is never evidence of a property. Each property is proven by its run-check of plan.md (evidence types:
exact command exit, independent replay proof, final render still with SHA-256, source hash, simulator result bundle,
and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Is one outcome stated for a tap, a drag, a press held longer than 0.3 s and an arrow on each of free dial,
  locked dial, lock mark, star, sky, console and empty space, before and after the end? [Completeness, Spec §FR-003,
  §FR-004, §Edge Cases; data-model §State changes; F12]
- [x] CHK002 Is it stated what a key, a row button and an accessibility command each do to a turn, a press on empty
  space, an orbit and a pinch in progress? [Completeness, Spec §Edge Cases; contract §Controller; F2]
- [x] CHK003 Is one result given for Escape, Return and an arrow during a turn, and for a preview by key that the turn
  had replaced? [Conflict, Spec §Edge Cases, §FR-009; data-model §State changes; F2]
- [x] CHK004 Does the refusal table give a cue and a text for all nine reasons, with `levelEnded` split into solved and
  impossible, and are the answers given without the rules listed in full? [Completeness, Spec §Replay, §SC-005; F12]
- [x] CHK005 Is it specified who makes the drawing of another level, on which frame, and what is wanted and shown until
  then? [Coverage, Spec §Edge Cases; contract §Experience; research D12]
- [x] CHK006 Is the behaviour defined for Reduce Motion switched both ways during a change, a frame index that falls
  back, a resize and a picture of another level? [Coverage, Spec §Edge Cases, §FR-008; plan §Fail-closed; F4]

## Clarity

- [x] CHK007 Do all sentences on turns agree: the count starts at the value of the play, a command drops the turn, and
  one edit is sent only by lifting the finger? [Consistency, Spec §FR-004, §Edge Cases, §Amended P1, P2; contract
  §Controller; F2]
- [x] CHK008 Is a turn quantified by travel per place, direction seen from the front, rounding, wrap, limit and the rule
  within 8 points of the centre? [Clarity, Spec §FR-004, §Q2; contract §Picking]
- [x] CHK009 Is it unambiguous whether selection, preview and camera in an output are the values before or after the
  input? [Ambiguity, Spec §FR-001; contract §Controller]
- [x] CHK010 Are the setting of the play, the shown setting and the drawn setting kept apart, and is it said which one
  rows, words, readings, Check and picks follow? [Clarity, Spec §Key Entities, §Edge Cases, §FR-002; plan §Architecture]
- [x] CHK011 Is the cost of every input stated as a number of edits, equal for touch, key, button and assistive action?
  [Measurability, Spec §FR-011, §Q1, §SC-005]

## Accessibility

- [x] CHK012 Is a partner named for every touch gesture on the key route and on the assistive route, each with an action
  that this route has? [Consistency, Spec §SC-005; contract, key table; data-model §Fixture; F11]
- [x] CHK013 Is the 44-point rule for frames given with its text size, its windows and what holds where grown frames
  overlap? [Measurability, Spec §FR-010, §SC-003; research D5; F8]
- [x] CHK014 Is it stated for the sky's frame over a dial, for a dial outside the window and for one seen from behind,
  whether the element exists and how it is reached? [Coverage, Spec §FR-010, §Edge Cases; F8]
- [x] CHK015 Are label, value, adjustment and actions defined for each free dial, locked dial, lock mark and the sky,
  with at most 9 elements? [Completeness, Spec §FR-003, §FR-010; contract §Settings, keys, rows, texts; F14]
- [x] CHK016 Is every fact that light or colour could suggest (selected, preview, in use, locked, star, forbidden star)
  also required in words or by a shape? [Coverage, Spec §FR-003, §FR-005, §FR-007]

## Depth picking

- [x] CHK017 Are the parts that are picked, that block and that are passed through listed alike in spec and contract, at
  rest and during a blend, with their greatest numbers? [Consistency, Spec §FR-002; contract §Picking; data-model §Pick
  ids; F9]
- [x] CHK018 Do the counts of stars and pickables hold for every setting a player can reach, and not only for the stored
  ones? [Measurability, Spec §What the model says, §FR-002; research D4; F9]

## Highlight and GLSL ES 3.00 portability

- [x] CHK019 Is "the lit dial is seen" replaced by a margin in encoded luminance that a test decides, above the
  tolerance of the parity test? [Measurability, Spec §FR-007, §SC-007; F10]
- [x] CHK020 Is it stated what the blind look adds, who may give it, where the answer is written and what follows a
  wrong one? [Clarity, Spec §SC-007; research D7; plan §Pre-mortem; F10]
- [x] CHK021 Is the new program limited to GLSL ES 3.00 with at most 32 uniform vectors, and are the conditions under
  which the ten texts and five stills stay byte-identical all named? [Coverage, Spec §Non-functional "Portability",
  §FR-007, §SC-007; contract §Shader surface; research D8]

## Pacer, flash limits, determinism, memory and performance

- [x] CHK022 Does the bound of 2 flashes follow from 16 frames by an argument that counts the late swing of an earlier
  blend? [Measurability, Spec §FR-008; research D1; data-model §Pacing; F3]
- [x] CHK023 Are all changes that are not paced named (first picture, camera, beat, jumps caused by a setting), each
  with its bound? [Completeness, Spec §FR-008, §Impossible states; contract §Pacer; F4]
- [x] CHK024 Is the length for the flat fallback given by a piece of this gate, on every frame, with a test, and is the
  case of a blend in progress stated? [Gap, Spec §Edge Cases, §SC-006; contract §Experience; data-model §Life of one
  frame; F5]
- [x] CHK025 Does the flash criterion name its five cases, a least change that an empty picture fails, and what is done
  when a case shows more than 2? [Measurability, Spec §SC-006; quickstart §Measured values; F13]
- [x] CHK026 Do all numbers derived from the gap agree: 16, 4 starts, 54 frames, at most 15 frames for a cut, no old 10
  or 64 left as a requirement? [Consistency, Spec §US5, §FR-008, §Input schema, §SC-006; data-model §Pacing; research
  D1]
- [x] CHK027 Are the sources of time named, with at most 60 frame indices a second also at 120 Hz, and are clock,
  randomness and device state excluded? [Completeness, Spec §Non-functional "Determinism", §FR-008, §Assumptions]
- [x] CHK028 Does the contract declare every function that the pacer's answers need, outside of comments, with range,
  cost and thread? [Completeness, contract §Experience, §Pacer; F1]
- [x] CHK029 Are memory (under 1 MB), picks per touch-down and rebuilds bounded or marked as to be measured, with
  latency left to the device campaign? [Measurability, Spec §Non-functional; data-model §Memory; quickstart §Measured
  values]

## Shared reuse, originality, paid content, privacy

- [x] CHK030 Is each shared piece named with its gate and commit, and is the reason against a lift of the pacer
  checkable? [Dependency, plan §Copy check; contract §Needed; research D2, D3]
- [x] CHK031 Are originality and licensing of code and shader stated, with no third-party asset or library? [Coverage,
  Spec §Non-functional "Originality and licensing"; plan §Constitution Check X, XIII]
- [x] CHK032 Is it stated that the experience is premium, that its entitlement comes from the shared purchase
  controller, and that this gate does not touch it? [Coverage, Spec §Canonical overrides; plan §Constitution Check XII]
- [x] CHK033 Are privacy and the absence of ads, tracking, accounts and network stated as requirements, and is all that
  is never saved listed? [Coverage, Spec §Non-functional "Privacy, no ads", §FR-012]

## Testing and evidence

- [x] CHK034 Does every success criterion name its levels, start, window, gestures and counts, so that two testers get
  the same cases (20 + 20 + 20 + 1 transcripts, 192 taps, 11 refusals, nine stills)? [Measurability, Spec §SC-001 …
  §SC-008; data-model §Fixture]
- [x] CHK035 Do the file lists of spec and plan agree, with one writer for each file? [Consistency, Spec §Proposed
  files; plan §Files; F14]
- [x] CHK036 Is each success criterion tied to a run-check with an exact command, the fallback length included, and is a
  run with 0 tests excluded as a pass? [Traceability, plan §Run-checks; Spec §SC-006; F5]
- [x] CHK037 Is the change of `describe` proven by a test that fails on the old code and by the whole Core bundle, with
  digests unchanged? [Coverage, Spec §FR-003; plan §Run-checks `core-reading`, `core-all`; research D10; F7]
- [x] CHK038 Does the plan name the new CI group, its place, its filter and its moment, and the case that Phase Garden
  moved first? [Clarity, plan §CI groups, §Order of work; F6]
- [x] CHK039 Are model figures, recorded figures and figures still to be measured told apart, and is each model figure
  found in an output? [Clarity, Spec §Three kinds of figures; research D0; quickstart §Measured values]
- [x] CHK040 Are the evidence types listed (exit status, replay proof, stills with SHA-256, source hash, simulator
  result, later signed device samples), and is a ticked box excluded as proof? [Completeness, Spec §Exit gates; plan
  §Simulator route]

## Findings

F1, F2, F3, F5 and F6 are high, F4 and F7 … F12 medium, F13 and F14 low. Line numbers are those of the documents of
2026-12-27 before the correction. [M] is a model figure, a prediction.

| Finding | Severity | Items |
|---|---|---|
| F1 The contract hides two functions in comments | high | CHK028 |
| F2 A command during a touch can clear what it just chose | high | CHK002, CHK003, CHK007 |
| F3 The bound of 2 flashes leaves out a blend that began earlier | high | CHK022 |
| F4 Changes that a system setting causes are outside the rule without being named | medium | CHK006, CHK023 |
| F5 The duty of the caller in the flat fallback has no test and no owner | high | CHK024, CHK036 |
| F6 CI group g passes its line at the upper end of the estimate | high | CHK038 |
| F7 A Core source changes, but only one suite is run | medium | CHK037 |
| F8 The 44-point frames overlap on both phones, and more with large text | medium | CHK013, CHK014 |
| F9 Counts of stars rest on the stored settings only | medium | CHK017, CHK018 |
| F10 "Found at once" still rests on a person, and a wrong answer has two outcomes | medium | CHK019, CHK020 |
| F11 The assistive route has no Escape | medium | CHK012 |
| F12 A drag after the end does not move the camera; arrows after the end are missing | medium | CHK001, CHK004 |
| F13 Two figures for the largest region change | low | CHK025 |
| F14 Small gaps and leftovers | low | CHK015, CHK035 |

### F1 — The contract hides two functions in comments

- **Where**: contracts/interaction.md:354-357
- **What is wrong**: A line break inside the code block put `setHighlight` and `show` into the comment lines before
  them. Two writers build against this block; both functions are missing in it.
- **Correction**: The two declarations stand on lines of their own again.
- **Reason**: They are the only way from the pacer to the picture.
- **Resolved**: contract §Experience

### F2 — A command during a touch can clear what it just chose

- **Where**: spec.md §Edge Cases, FR-009; contract §Controller; data-model §State changes
- **What is wrong**: P1 is written for the turn only. (a) Escape first drops the turn, then finds no preview and clears
  the selection too. (b) `endForCommand()` does not end a press on empty space (its own doc comment says so): Tab during
  such a press chooses a dial, and the lift clears it. (c) A preview by key that the turn replaced "stays" in one
  sentence and is gone in another. (d) Return during a turn is not described.
- **Correction**: Escape is used up by the turn. The controller drops every flow event until the next touch, by a flag
  of its own. A replaced preview does not come back. Return has nothing to send and reads the dial. Two host cases.
- **Reason**: Siblings get the flag from `TickScrubSession`; this game does not use that type, so the fault would be new
  here.
- **Resolved**: spec §Edge Cases, FR-009, SC-001; contract §Controller; data-model §State changes; research D11

### F3 — The bound of 2 flashes leaves out a blend that began earlier

- **Where**: spec.md FR-008, counterexample 4; research D1; plan A1; data-model §Pacing
- **What is wrong**: "At most 4 starts, so at most 2 flashes" counts starts, not swings. A blend may swing a region at
  its last frame. A window that begins there holds this swing and four starts: 5. With 12 frames it is 6 swings, 3
  flashes, so "with 12 the bound is also 2" is false, and so is "16 has room for one extra swing".
- **Correction**: 5 swings, 2 flashes at 16 frames; 12 is refused by arithmetic, not by a reserve. `cutGap` stays 16.
- **Reason**: The number is right, its reason was not. A later gate could have taken 12 with the old reason.
- **Resolved**: spec FR-008, counterexample 4; research D1; plan §Summary, A1; data-model §Pacing

### F4 — Changes that a system setting causes are outside the rule without being named

- **Where**: spec.md FR-008, §Edge Cases, §Impossible states; contract §Pacer
- **What is wrong**: FR-008 says every change of the picture is paced. Reduce Motion and a tier change end a blend at
  once; Increase Contrast and a lost program change the look of the whole picture. None is in `MoirePicture`.
  §Impossible states forbids what the edge case allows.
- **Correction**: Named as exceptions with their bounds: the end of a blend is the late swing of F3; the other two add
  one swing, at most 3 flashes in that second.
- **Reason**: A test of FR-008 as written would fail on a correct build.
- **Resolved**: spec FR-008, §Edge Cases, §Impossible states; contract §Pacer

### F5 — The duty of the caller in the flat fallback has no test and no owner

- **Where**: contract §MoirePicturePacer, §Experience "The caller"; plan A9, §Risks; spec §Handed to later gates
- **What is wrong**: Length 0 in the fallback is a rule for a caller that is written at R03-G22-10. The contract's list
  of the caller's steps, the risks and the hand-over leave it out. It is also open what a change of selection costs when
  no highlight is drawn.
- **Correction**: The drawing gives the length: `pacedLength`, 0 under Reduce Motion or with a `fallbackReason`. A host
  series and a simulator test use it. A selection counts as a start there too; that is accepted.
- **Reason**: A new public member, so the lead must agree; it was not in the type check of the contract.
- **Resolved**: contract §Pacer, §Experience; spec §Edge Cases, SC-006, §Handed to later gates; data-model §Life of one
  frame; research D6; plan A9, §Fail-closed, §Risks

### F6 — CI group g passes its line at the upper end of the estimate

- **Where**: plan.md §CI groups, §Run-checks; research D13; quickstart
- **What is wrong**: 333 s [L] + 30 … 60 s + 20 … 40 s is 383 … 433 s, against the line of 432 s. The plan waits for a
  measurement and moves only at 459 s, "whichever of the two gates".
- **Correction**: Moire Observatory leaves g now and gets the new group i: directly after h in the matrix of
  `round03-host-tests`, filter `MoireObservatory`; g keeps `PhaseGarden`. Rows `ci-mirror-i` and `ci-mirror-g`. If Phase
  Garden has moved first, nothing moves here.
- **Reason**: It is done before the first host test is pushed. This game is the larger half of g.
- **Resolved**: plan §CI groups, §Files, §Run-checks, §Order of work; research D13; quickstart

### F7 — A Core source changes, but only one suite is run

- **Where**: plan.md §Run-checks `core-reading`; contract §Core; research D10
- **What is wrong**: `core-reading` runs `MoireObservatorySkyTests` only. The doc comment of `describe` lists three star
  texts and would stay wrong. The contract's `skyText` and `describe` name layers differently ("0", "l0") without saying
  so.
- **Correction**: New row `core-all` for the whole Core bundle. The doc comment is corrected with the code. `skyText`
  has its own words; its facts are compared with the Core for every point.
- **Reason**: The fault itself is confirmed in the source: `isStar && !isTarget` gives "a stray star" for a forbidden
  point, and the test asks for it at line 973.
- **Resolved**: plan §Run-checks, §Order of work; contract §Core, §Settings, keys, rows, texts; research D10

### F8 — The 44-point frames overlap on both phones, and more with large text

- **Where**: spec.md FR-010, SC-003; plan A7; research D5
- **What is wrong**: FR-010 names the sideways phone only; the model has 65 pairs in 27 levels upright too. The shared
  view grows frames up to 79.2 points at the largest text; sideways the centre of a dial is free up to 67 only. On
  mo-076 the sky's frame holds a dial's centre; only research says so. A dial seen from behind is not mentioned.
- **Correction**: Both phones named; the criterion for the centres is asked at the default text size; the sky's frame
  may hold a centre; a dial from behind keeps its element.
- **Reason**: The old "MUST" cannot be kept at large text sizes. Order and id stay the guarantee.
- **Resolved**: spec FR-010, SC-003; research D5; plan A7, §Risks

### F9 — Counts of stars rest on the stored settings only

- **Where**: spec.md §What the model says, FR-002, FR-007; research D4; data-model §Pick ids
- **What is wrong**: A player can try every value of a dial for free, so the 491 stored settings are not the bound. The
  counts during a blend are missing.
- **Correction**: Computed over every setting a player can reach: at most 12 stars and 47 pickables at rest, 24 and 66
  during a blend. Two sky points come to 2.8 pixels of a dial (mo-069, mo-076); their limit is stated.
- **Reason**: The figures hold, now for the right reason. Eleven levels reach 12 stars.
- **Resolved**: spec §What the model says, FR-002, FR-007; research D4; data-model §Pick ids; quickstart

### F10 — "Found at once" still rests on a person, and a wrong answer has two outcomes

- **Where**: spec.md FR-007, SC-007; research D7; plan §Pre-mortem 1; quickstart step 5
- **What is wrong**: "Lighter than every other dial" has no margin, although parity allows 0.008. After a wrong blind
  answer the spec stops the stills, research hands the matter to R03-G22-07. It is not said where the answer is written.
- **Correction**: A margin of 0.04 decides (predicted 0.078 and 0.054). The look is an addition; after a wrong answer
  the selection shape of R03-G22-07 comes forward into this gate. The answer stands in the task and in quickstart.md.
- **Reason**: The archived prompt asks for criteria that need no human judgement.
- **Resolved**: spec FR-007, SC-007; research D7; plan §Pre-mortem 1; quickstart

### F11 — The assistive route has no Escape

- **Where**: spec.md SC-005; data-model §Fixture; contract, key table
- **What is wrong**: The partner of the second finger is Escape "by accessibility" too, but no element has such an
  action. The transcripts could not be written.
- **Correction**: One adjustment and the opposite one, back to the play's value.
- **Reason**: It gives the same result, no action and no preview, without a new element action.
- **Resolved**: spec SC-005; data-model §Fixture; contract, key table

### F12 — A drag after the end does not move the camera; arrows after the end are missing

- **Where**: data-model.md §State changes; spec.md §Edge Cases, §Replay
- **What is wrong**: The table says "ended text once, camera". The shared flow enters a phase that does nothing until
  the finger is lifted. The spec counts two answers without the rules; the contract has a third, the arrow after the
  end.
- **Correction**: The view stays still. Three cases in two kinds of answer; after the end the ended text wins, for a
  locked dial too.
- **Reason**: The shared flow stays as it is; no change of VisualCore is worth this.
- **Resolved**: data-model §State changes; spec §Edge Cases, §Replay

### F13 — Two figures for the largest region change

- **Where**: spec.md SC-006 (0.212), §What the flash model says (0.209); pacing model (0.210)
- **What is wrong**: 0.212 stands in no output of the models. It is also not said what happens when a series shows more
  than 2 flashes; only research has it.
- **Correction**: 0.21 in SC-006, 0.209 and 0.210 with their runs. `cutGap` grows, the bound never does.
- **Reason**: Every model figure must be found in its output.
- **Resolved**: spec SC-006, §What the flash model says; research D1

### F14 — Small gaps and leftovers

- **Where**: spec.md FR-003, §Proposed files, §Edge Cases
- **What is wrong**: FR-003 speaks of the lock mark of a locked layer only, data-model of any. `MoirePartCodes.swift`,
  the twin tests and `ci.yml` are missing in the file list. One line was broken in two.
- **Correction**: Added and joined.
- **Reason**: The plan is the final list; the spec must not contradict it.
- **Resolved**: spec FR-003, §Proposed files, §Edge Cases

### Areas without a finding

- The lift of P1 against the transcripts: 20 gestures, the partners by key and by button, the 61 rows.
- P3: 60 / 16 gives 4 starts; the fifth comes 64 frames after the first, 1.07 s; at most 15 frames of waiting for a cut;
  2N = 54 at N = 27; N is never below 18, so the gap is over when a blend ends. All table rows of research D1 equal the
  output of the pacing model.
- 11 refusal cases for nine reasons, 13 key rows, 311 = 16 + 4 + 288 + 3, brightest lit part 0.40 + 0.0142 below 0.42.
- The growing of frames: the shared view does it (`SceneElement.grown`).
- `r03-g22-cx-parity` exists in the scene fixtures too, so SC-005 can be tested in the scene target.
- `git log --exit-code --grep` gives 1 with a hit and 0 without one, so `vc-untouched` proves what it says.
- Waiting for commits and not for records is the lead's ruling of R03-G20-06. R03-G17-06, R03-G18-06 and R03-G19-06 are
  pending in the ledger, their shared pieces are committed.
- The pin lines 835, 69 … 75 and 1071 … 1103 of the two scene test files hold the digests named.
- Licensing, originality, paid content, privacy, no ads and the order of devices.

## Notes

- Mark items `[x]` only after review of the corrected text. `/speckit-implement` reads the markers and never changes
  them.
- `checklists/requirements.md` has its own life under `/speckit-specify` and `/speckit-clarify`.
