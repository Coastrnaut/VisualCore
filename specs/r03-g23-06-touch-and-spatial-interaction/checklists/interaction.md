# Requirements Quality Checklist: R03-G23-06 — Aurora Geode touch and spatial interaction

**Purpose**: unit tests for English for the requirements of R03-G23-06. It covers completeness, UX clarity,
accessibility, depth picking, GLSL ES 3.00 portability, determinism, memory and performance, the pacer and its flash
limits, the two shared lifts, licensing and originality, paid content, privacy and no ads, testing and evidence.

**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

**Note**: drafted by an independent reader who did not write the documents. The items test how the requirements are
written, not the implementation. The lead accepted the findings (F1 … F12), the documents were corrected,
and on 2026-12-27 the lead evaluated every item against the corrected text: 40 of 40 hold.

**Review Ownership**: the lead reviews each item against the corrected text and marks it `[x]` only when the criterion
is met.

**Marker Semantics**: `[x]` means that the wording was reviewed and is good enough. It does not mean that anything is
built.

A checked box is never evidence of a property. Each property is proven by its run-check of plan.md (evidence types:
exact command exit, independent replay proof, final render still with SHA-256, source hash, simulator result bundle,
and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Is one outcome stated for a tap, a drag, a press held longer than 0.3 s and an arrow on each of free light,
  locked light, fan, facet and empty space, before and after the end? [Completeness, Spec §FR-003, §FR-004, §FR-009,
  §Edge Cases; data-model §State changes; F10]
- [x] CHK002 Is it stated what a key, a row button and an accessibility command each do to a pull, a swing, a press on
  empty space, an orbit and a pinch in progress? [Completeness, Spec §Edge Cases; contract §Controller; F3]
- [x] CHK003 Is one result given for a preview by keys in every command, and for one that a drag replaced and then
  dropped? [Conflict, Spec §Edge Cases, §FR-009; data-model §State changes; F3]
- [x] CHK004 Does the refusal table give a cue and a text for all eleven reasons, with `levelEnded` split into solved
  and impossible, and are the answers given without the rules listed in full? [Completeness, Spec §Replay, §SC-005; F10]
- [x] CHK005 Is it specified who makes the drawing of another level, on which frame, and what is shown until then?
  [Coverage, Spec §Edge Cases; contract, caller step 6]
- [x] CHK006 Is the behaviour defined for Reduce Motion switched both ways, a frame index that falls back, a resize and
  a picture of another level? [Coverage, Spec §Edge Cases, §FR-008; plan §Fail-closed]

## Clarity

- [x] CHK007 Do all sentences on dragging agree: the preview follows live, one drag moves one place, one edit is sent
  only by lifting the finger? [Consistency, Spec §O1, §FR-004, §Edge Cases]
- [x] CHK008 Is a swing quantified by degrees per aim, sense seen from above, rounding, wrap and the rule within 8
  points of the centre, and a move by its least travel? [Clarity, Spec §FR-004, §Input schema; contract §Picking]
- [x] CHK009 Is it unambiguous whether selection, preview and camera in an output are the values before or after the
  input? [Ambiguity, Spec §FR-001; contract §Controller]
- [x] CHK010 Are the setting of the play, the wanted and the drawn setting kept apart, and is it said which one rows,
  words, Check and picks follow? [Clarity, Spec §Key Entities, §FR-002; plan §Architecture; research D4]
- [x] CHK011 Is the cost of every input stated as a number of edits, equal for touch, key, button and assistive action?
  [Measurability, Spec §FR-011, §SC-005]

## Accessibility

- [x] CHK012 Is a partner named for every touch gesture on the button, key and assistive route, each with an action that
  this route has? [Consistency, Spec §SC-005; contract, key table; F10]
- [x] CHK013 Is the 44-point rule given with its text size, windows and settings, and is it said what holds where grown
  frames overlap? [Measurability, Spec §FR-010, §SC-003; research D5]
- [x] CHK014 Are label, value, adjustment and actions defined for free and locked lights and the crystal, with at most 9
  elements, and is an unknown id told apart from "Reset view"? [Completeness, Spec §FR-010; contract §Settings, keys,
  rows, §Controller]
- [x] CHK015 Is every fact that light or colour could suggest (selected, preview, in use, locked, wanted colour) also
  required in words or by a shape? [Coverage, Spec §FR-003, §FR-005, §FR-007]

## Depth picking

- [x] CHK016 Are order, radius, ties and the parts that are let through listed alike in spec and contract, at rest and
  during a step, with their greatest numbers? [Consistency, Spec §FR-002; contract §Picking; data-model §Ids]
- [x] CHK017 Is the pick proven against an independent test on named points, so that a curtain in front of a badge would
  fail it? [Measurability, Spec §SC-002, counterexample 2]

## Pacer and flash limits

- [x] CHK018 Do spec, contract, data-model and research give the same answer for a new light with a new setting, for two
  changed lights and for a length of 0? [Consistency, Spec §FR-008, §Edge Cases; contract, table of `next`; research D2;
  F12]
- [x] CHK019 Does the flash bound hold for every camera the player can reach, and is the rule for a near camera
  testable? [Coverage, Spec §FR-008, §SC-006; contract §Controller `allowsSteps`; research D2; F1]
- [x] CHK020 Is it said in the spec, not only in research, that the bound has no spare swing and what it leaves out
  (beat, tiers, window shape, camera)? [Clarity, Spec §What the flash model says; plan §Risks; F7]
- [x] CHK021 Is every condition left out handed to a named gate with what it has to measure? [Traceability, Spec §Handed
  to later gates; plan §Risks; F1, F7]
- [x] CHK022 Are all changes outside the pacer named (first picture, camera, beat, tier, Reduce Motion), each with its
  bound? [Completeness, Spec §What the flash model says, §FR-006, §FR-008; F7]
- [x] CHK023 Are the six flash cases given with level, order, start, tier, glow, beat and gaps, with a least change that
  an empty picture fails and a consequence above 2? [Measurability, Spec §SC-006; research D2; quickstart §Measured
  values; F8]
- [x] CHK024 Do all numbers derived from the gaps agree: 36, 16, 63, 79, five swings, with no old 30, 12 or 57 left as a
  demand? [Consistency, Spec §FR-008, §Input schema, §SC-006, §Contradictions; data-model §The picture's line; F7]

## Highlight and GLSL ES 3.00 portability

- [x] CHK025 Are the new programs numbered so that no class of an existing part or test is met, limited to GLSL ES 3.00
  and at most 32 uniform vectors? [Conflict, contract §Programs, §GLSL; Spec §FR-007; F2]
- [x] CHK026 Can "the nine recorded texts and five stills do not change" fail, with a reference recorded before the
  first edit? [Measurability, plan §Run-checks `sim-27-digests`, `sim-27-base`; Spec §SC-007; F4]
- [x] CHK027 Is the blind look specified by what is lit, shown, told and withheld, who looks, where the answer is
  written and what a wrong or unsure one stops? [Clarity, Spec §SC-007; quickstart step 5; F9]

## Shared lifts, determinism, memory and performance

- [x] CHK028 Can the claim that `SphereView` keeps every other game's bits fail, by a comparison with the old
  expressions and not with the new default? [Measurability, contract §VisualCoreScenes; plan pre-mortem 4; F6]
- [x] CHK029 Does the contract of `BlendPacer` answer every state for gaps 16 and 16 with blends of 18 … 27 frames as
  well as for 36 and 16? [Completeness, contract §VisualCoreParameters; F5]
- [x] CHK030 Do the tests of the shared pacer cover both games' gaps and both kinds of `next`? [Coverage, plan, file
  table; research D3; F5]
- [x] CHK031 Is the VisualCore window defined by its content, its order before Moire Observatory's pacer, the API
  baseline and the reference regression? [Dependency, plan §The VisualCore window]
- [x] CHK032 Are the sources of time named, with at most 60 frame indices a second also at 120 Hz, and are clock,
  randomness and device state excluded? [Completeness, Spec §Non-functional "Determinism", §FR-008, §Assumptions]
- [x] CHK033 Are memory (under 1 MB) and picks per touch-down bounded or marked as to be measured, with latency left to
  the device campaign? [Measurability, Spec §Non-functional; plan §Technical Context]

## Originality, paid content, privacy

- [x] CHK034 Are originality and licensing of code and shader stated, with no third-party asset or library? [Coverage,
  Spec §Non-functional "Originality and licensing"; plan §Constitution Check X, XIII]
- [x] CHK035 Is it stated that the experience is premium, that its entitlement comes from the shared purchase
  controller, and that this gate does not touch it? [Coverage, Spec §Canonical overrides; plan §Constitution Check XII]
- [x] CHK036 Are privacy and the absence of ads, tracking, accounts and network stated as requirements, and is all that
  is never saved listed? [Coverage, Spec §Non-functional "Privacy, no ads", §FR-012]

## Testing and evidence

- [x] CHK037 Is each success criterion tied to a run-check with an exact command and no placeholder filter, and is a run
  with 0 tests excluded as a pass? [Traceability, plan §Run-checks; F11]
- [x] CHK038 Can every comparison row fail: stills against freshly drawn ones, and test time against a limit that a row
  measures? [Measurability, plan §Run-checks `stills-copy-equal`, `cpu-new-suites`; F11]
- [x] CHK039 Does every success criterion name its levels, start, window and counts (81 transcripts, 2 × 192 picks, 13
  refusals, nine stills)? [Measurability, Spec §SC-001 … §SC-008; data-model §Fixture; F10]
- [x] CHK040 Are the evidence types listed (exit status, replay proof, stills with SHA-256, source hash, simulator
  result, later signed device samples), model figures marked as predictions, and a ticked box excluded as proof?
  [Completeness, Spec §Exit gates, §Three kinds of figures; plan §Simulator route]

## Findings

F1 … F4 are high, F5 … F11 medium, F12 low. The places are those of the documents of 2026-12-27 before the correction.
[M] is a model figure, a prediction. F1: decided by the lead, cuts only when near.

### F1 — A step seen from near gives four flashes

- **Where**: spec FR-008, SC-006; research D2 ("not covered: … a moved camera"); plan §Risks (silent)
- **What is wrong**: The bound of 2 flashes holds for the level camera only, and that stood in research alone. The
  camera may come to 1.2 radii. There the plan's own engine, with the camera as a parameter, gives up to 8 swings, 4
  flashes, at 36 and 16 (ag-002, -010, -026 at the pitch of the level camera; ag-010, -050 at pitch 0.6) [M]. One edit
  to and fro on ag-010 is enough. That is above the safety bound of 3. At 1.6 and 1.9 radii 6 swings occur. No gap mends
  it: with 90 frames 6 stay.
- **Correction**: Nearer than the level camera no step starts, every change is a cut (`allowsSteps`): at most 4 swings
  from any camera. A host case, a simulator case and the row `flash-near`. Decided so by the lead: this changes what a
  zoomed-in player sees. The other way, no zoom in at all, makes lights of 10 points hard to hit.
- **Reason**: Flashing is a safety matter, and zooming in is what a player does with small lights.
- **Resolved**: spec FR-008, §Edge Cases, SC-006; contract §Controller, caller step 2; plan A9, pre-mortem 2; research
  D2; `models/near_model.py`, `near_bound.txt`

### F2 — Program 10 would have been the pins

- **Where**: contract §Programs ("two more classes, 9 and 10"); plan, file table ("no existing test file changes")
- **What is wrong**: `AuroraGeodeShaders.slotStride` is 10 and a class is program + 10 · slot, so class 10 is program 0
  in slot 1: the pins. A lit fan would have been drawn with the pins' program or the pins with the fan's. And
  `uniformVectorsStayBelow32` asserts that class 9 cannot be built and that `AuroraGeodeProgram` has nine cases; both
  would fail in `sim-27-lit`.
- **Correction**: Programs 10 and 11, stride 12, number 9 stays free, the two stand beside the enumeration in a table of
  their own. The existing test passes unedited.
- **Reason**: The plan forbids an edit of existing tests, and the fault would have shown in the simulator only.
- **Resolved**: contract §Programs, §GLSL; plan, file table, §Fail-closed; research D7; quickstart

### F3 — A command during a touch clears what it just chose

- **Where**: spec §Edge Cases, FR-009; contract "A command during a touch"; data-model §State changes
- **What is wrong**: (a) Escape during a drag first drops the preview of the finger, then finds none and clears the
  selection as well. (b) `CarrySession.forget()` calls `makeInert()`, which leaves a press on empty space alone: Tab
  during such a press selects a light, and the lift clears it. "The touch is silent" was not true. (c) A preview by keys
  that a drag replaced: nothing said whether it comes back. (d) Return and arrows during a drag were not described. (e)
  "A button press drops it" and "stays for the same control" contradicted each other.
- **Correction**: Escape is used up by the drag; the controller drops every event while `suppressed` is true; a replaced
  preview does not return; Return reads the control; the button of the same control keeps the preview. Three host cases.
- **Reason**: This is the point the lead named, and the shared call does less than its description here said.
- **Resolved**: spec §Edge Cases, FR-009, SC-001; contract §Controller; data-model §State changes

### F4 — The nine shader texts have no recorded digest

- **Where**: plan `sim-27-base` ("nine texts … byte-equal")
- **What is wrong**: No log of R03-G23-05 holds a digest of the nine texts, and no row printed one. After the first
  shader edit nothing is left to compare with.
- **Correction**: `sim-build-27-digests` and `sim-27-digests` print them from the shaders of `<base>` before any edit;
  order of work step 1.
- **Reason**: The same gap was K2 of R03-G22-06.
- **Resolved**: plan §Run-checks, §Order of work; contract §Programs

### F5 — The contract of BlendPacer is open where the two games differ

- **Where**: contract, `BlendPacer`; research D3; plan, file table
- **What is wrong**: (a) `blendGap` said "least frames … to the next start"; for Moire Observatory (16, blends of 18 …
  27) that is wrong, the length decides. (b) After a falling index it was open which of two gaps counts. (c) No answer
  for a `next` that names the shown picture. (d) The scratch body subtracts frame indices with a plain minus and can
  trap; `DrawnStatePacer`, which it replaces for Moire, cannot. (e) It ran with 36 and 16 only; Moire's pair and Moire's
  `next` never ran.
- **Correction**: All five are said; `BlendPacerTests` runs table and series with both pairs of gaps and both kinds of
  `next`. **The contract does serve both games**: Moire's table of R03-G22-06 has the same answers in every state.
- **Reason**: A shared piece is opened once; the second game must not find a hole after the window is closed.
- **Resolved**: contract §VisualCoreParameters; plan, file table, §Numeric stability; research D3

### F6 — "Bit for bit" would have compared the new code with itself

- **Where**: contract, `SphereView`; plan pre-mortem 4, `api-update`, `host-other-framers`; quickstart
- **What is wrong**: The scratch test compares the default with `view: .standard`; both run the edited function. Six
  signatures change, not five. Three of about fifteen games are run, the text said "the games". The quickstart filter
  leaves out the reframe tests of the twist session. "The level camera exactly" is not true for the near and far planes.
- **Correction**: The test keeps its own copy of the old expressions; numbers and filter corrected; "exactly" means
  target, distance, yaw and pitch. The lifted bodies themselves were compared line by line with the sources of HEAD:
  with the default every expression is the same, and the total `init` keeps both `try!` safe.
- **Reason**: All round-three scenes stand on these five functions.
- **Resolved**: contract §VisualCoreScenes; plan pre-mortem 4, §Run-checks; quickstart; spec US3, FR-006

### F7 — What the flash bound leaves out stood only in research

- **Where**: research D2 "not covered"; spec §What the flash model says; plan §Risks; spec §Contradictions
- **What is wrong**: No spare swing, a still beat, one tier, a square window: neither spec nor plan said it, and no gate
  was named. The switch of a tier and of Reduce Motion lie outside the pacer without a figure. One row still asked for
  30 and 12.
- **Correction**: Said plainly in the spec, handed to R03-G23-10 and the device campaign by name. New samples [M]: the
  beat at four phases and the three lower tiers leave the five cases at 5 swings; with a threshold lowered by the whole
  beat one of 15 cases reaches 6 (ag-010), played with the beat at 14 phases it stays at 4.
- **Reason**: A bound without a margin must carry its conditions where the next gate reads them.
- **Resolved**: spec §What the flash model says, §Handed to later gates, §Contradictions, §Assumptions; plan §Risks;
  research D2

### F8 — The six simulator cases were not fully given

- **Where**: spec SC-006; quickstart §Measured values
- **What is wrong**: Tier, gain, glow and beat were not named. Cases 2 and 3 start from a neighbour of the level's
  start, reachable only because one wish replaces another; read as edits they cannot be played. 0.385 is the largest
  change of a whole case, the played orders change a region by at most 0.31 [M]. "The driver reports" names a part that
  no longer exists. 30 and 12 are refused by the settings, so the control needs a pacer of its own.
- **Correction**: All given. Played in a loop, the five orders give 5 swings each and case 2 gives 6 at 30 and 12, as
  the text predicts.
- **Reason**: Two testers must get the same cases.
- **Resolved**: spec SC-006; research D2; quickstart

### F9 — The blind look has no order

- **Where**: spec SC-007; quickstart step 5; plan §Simulator route
- **What is wrong**: Which control is lit, what is shown and told, where the key lies, and what an unsure answer means
  were open. "Six pictures of three lights" told to the looker makes the last ones a matter of counting.
- **Correction**: "Move" lit, the halo alone; neutral names, mixed order, no unselected picture, key moved away unread;
  what is told and not told; unsure counts as wrong; a task of its own before any still.
- **Reason**: A look that can be guessed proves nothing.
- **Resolved**: spec SC-007; quickstart steps 5 and 6; plan §Simulator route

### F10 — Inputs after the end and partners without a route

- **Where**: spec FR-009, §Replay, SC-005; data-model; contract, key table
- **What is wrong**: An arrow after the end was undefined. The shared flow reports `.blocked`, not `.explain`, for a
  locked light after the end, so the text would have been the wrong one. The second finger had a partner by key only,
  the orbit none on the button route.
- **Correction**: Arrows after the end give the ended text; the controller maps both reports to it; partners for all
  four routes; 81 fixture cases counted.
- **Reason**: 20 of 20 on each route cannot be written without them.
- **Resolved**: spec FR-009, §Replay, SC-005; data-model §State changes, §Fixture; contract §Controller, key table

### F11 — Rows that cannot fail or cannot run

- **Where**: plan §Run-checks
- **What is wrong**: `stills-copy-equal` compares committed stills with themselves once the export holds them. The
  filter of `ci-mirror-h` was a placeholder. "30 s or below" did not say which time and no row measured it.
- **Correction**: The drawn folder is removed before both picture rows and both switches carry their path; the filter is
  written out; 60 s of CPU time with the row `cpu-new-suites`, as confirmed for R03-G22-06.
- **Reason**: Lessons K3 and K6 of R03-G22-06.
- **Resolved**: plan §Run-checks; quickstart

### F12 — A pulled light waits 16 frames

- **Where**: spec §Edge Cases; research D2
- **What is wrong**: That an unselected light, pulled at once, is lit first and moves a quarter of a second later stood
  only in research. So did the rule for cuts, where both change together.
- **Correction**: Said in the edge case. All places agree now that a new light is a cut of its own before a step and
  that only one changed light is a step.
- **Reason**: It is what a player notices first.
- **Resolved**: spec §Edge Cases
### Areas without a finding

- The rules of light and step: spec, contract table, data-model, research and models give the same answers in every
  place; the search uses them as written.
- 936 cases = 128 + 128 + 240 + 256 + 128 + 56; the counts and the largest swings agree with the recorded outputs. Gain
  0.5 was run with 34, 16 and 36, 14, which allow everything that 36, 16 allows.
- At rest after 63 = 36 + 27 and 79 = 36 + 16 + 27 frames.
- Edits 2, 2, 3, 5 and 311; 220 lights, 128 free; the places and directions of US1 and of the 13 refusals; eleven
  reasons.
- `CarrySession`, `HandleDrag`, `litContent` during a step and `setStep` with `undo: false` do what the contract says of
  them, F3 and F10 aside.
- Increase Contrast: the drawing has no look of its own for it, so only the gain can change, and that is paced.
- The pin lines 84 and 62 … 154 hold the digests named. The slab uses 25 vectors and the fan at most 15 today.
- The bound rows run in 76 + 166 and 4 + 14 s with four processes by their records, below 540 s together.
- Licensing, originality, paid content, privacy, no ads and the order of devices.

## Notes

- Mark items `[x]` only after review of the corrected text. `/speckit-implement` reads the markers and never changes
  them.
- `checklists/requirements.md` has its own life under `/speckit-specify` and `/speckit-clarify`.

**Corrected at analyze, 2026-12-27** (A15): CHK039 counts 192 points for each of two cameras. The list stands at the
end of [plan.md](../plan.md).
