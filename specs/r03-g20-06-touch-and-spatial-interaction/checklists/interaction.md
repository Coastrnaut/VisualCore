# Requirements Quality Checklist: R03-G20-06 — Time-Lock Labyrinth touch and spatial interaction

**Purpose**: unit tests for English for the requirements of R03-G20-06. It covers completeness, UX clarity,
accessibility, depth picking, GLSL ES 3.00 portability, determinism, memory and performance, the pacer and its flash
limits, shared reuse, licensing and originality, paid content, privacy and no ads, edge cases, testing and evidence.

**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

**Note**: drafted by an independent reader who did not write the documents. The items test how the requirements are
written, not the implementation. The corrections of F1 … F22 are proposed with this list; no item is ticked yet.

**Review Ownership**: the lead reviews each item against the corrected text and marks it `[x]` only when the criterion
is met.

**Marker Semantics**: `[x]` means that the wording was reviewed and is good enough. It does not mean that anything is
built.

A checked box is never evidence of a property. Each property is proven by its run-check of plan.md (evidence types:
exact command exit, independent replay proof, final render still with SHA-256, source hash, simulator result bundle,
and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Is one outcome stated for a tap, a drag and a press held longer than 0.3 s on each of slot, hub, frame,
  pane, echo, traveler, sentinel, rail and empty space? [Completeness, Spec §FR-003, §FR-005, §Edge Cases; data-model
  §State changes; F21]
- [x] CHK002 Is it stated what a key, a strip press and an accessibility command do to a scrub, a press and an orbit
  in progress? [Completeness, Spec §Edge Cases, §FR-005; contract §Rules]
- [x] CHK003 Are all six ends of a scrub listed (release after steps, release at 0 steps, second finger, cancel,
  command, foreign snapshot), each with its tick and announcement? [Completeness, Spec §Edge Cases; data-model §State
  changes; F8]
- [x] CHK004 Is it specified who makes the drawing of a new level, on which frame, and what is wanted and shown until
  then? [Gap, Spec §Edge Cases; contract §Experience; research D10; F7]
- [x] CHK005 Does the refusal table give a cue and a text for each of the eight refusal reasons, with `levelEnded`
  split into solved and impossible? [Completeness, Spec §Replay, §SC-005]
- [x] CHK006 Is the behaviour defined for Reduce Motion switched during a step, a frame index that falls back, a
  resize during a gesture and the flat fallback? [Coverage, Spec §Edge Cases; F4, F9, F21]

## Clarity

- [x] CHK007 Is it unambiguous whether selection, tick and scrub in an output are the values before or after the
  input? [Ambiguity, Spec §FR-001; contract §Rules; F21]
- [x] CHK008 Are "wanted tick" and "drawn tick" kept apart, and is it stated which of them strip, words, readings,
  pointer and pane follow? [Clarity, Spec §Key Entities, §Edge Cases; F14]
- [x] CHK009 Is the scrub quantified by direction, points per tick, rounding and clamping, and is the quarter turn
  limited to touches that start on an echo or the rail? [Clarity, Spec §FR-005, §O1; contract §Rules; F21]
- [x] CHK010 Is the difference between the slot that led to a tick and the slot that acts next defined, also for tick
  0 and tick H? [Clarity, Spec §Edge Cases, §Counterexamples 2]
- [x] CHK011 Is "at rest" bounded by a number of frames after the last change of the wanted state? [Measurability,
  Spec §FR-006, §SC-006; F10]

## Accessibility

- [x] CHK012 Are label, value, adjustment and actions defined for each element, with their number bounded (5 in the
  curriculum, 7 by the rules)? [Completeness, Spec §FR-010, §O5]
- [x] CHK013 Is it specified that an action with an unknown id changes nothing, not even a running touch? [Coverage,
  Spec §FR-010, §SC-005; contract §Rules]
- [x] CHK014 Is it stated which ids join an element's frame to its control, and which identifiers the strip has?
  [Clarity, contract §Picking, §Experience; data-model §Pick ids; F13]
- [x] CHK015 Is a partner named for every touch gesture in the parity criterion, also for the orbit and the second
  finger? [Consistency, Spec §SC-005]
- [x] CHK016 Are button sizes stated in points for loops of 2 … 8, the window width and the text size they apply to?
  [Clarity, Spec §SC-003, §FR-004]
- [x] CHK017 Is every fact that brightness, colour or the highlight could suggest (open, walked, selected, next) also
  required in words, and is brightness excluded as a sign of openness? [Coverage, Spec §FR-004, §FR-008, §Edge Cases;
  F5, F6]

## Depth picking

- [x] CHK018 Are pickable parts and excluded parts listed in the same way in spec and contract, the rail without the
  pointer spheres? [Consistency, Spec §FR-002; contract §Rules; F15]
- [x] CHK019 Is the picture on which a touch during a step is tested given by level, frame and point, and does the
  picture at rest fail the test? [Measurability, Spec §US3 scenario 2, §SC-002; F12]
- [x] CHK020 Is it stated that parts may be hidden, and by which other ways each slot must stay reachable? [Coverage,
  Spec §Edge Cases, §SC-002, §SC-003; F16]
- [x] CHK021 Do 41 and 75 pickables follow from the block table, and is the tick of an echo defined by the height of
  the hit with its tolerance? [Measurability, data-model §Pick ids; research D8]

## Highlight and GLSL ES 3.00 portability

- [x] CHK022 Is the rise in luminance defined by its unit, the pixels it is averaged over, the gain and the pictures
  it applies to? [Ambiguity, Spec §SC-007; F2]
- [x] CHK023 Is "found at once" replaced by a count of pixels that a test can decide? [Measurability, Spec §FR-008,
  §SC-007; F3]
- [x] CHK024 Is it required that every unselected part, the lit exit ring included, keeps its colour while a gate is
  selected? [Gap, Spec §FR-008; contract §Shader surface; F1]
- [x] CHK025 Are all conditions of byte equality named (no selection, no camera set, 256 × 256), and are the cap and
  glow rules given for selected and unselected parts? [Completeness, Spec §FR-008, §SC-007; F17]
- [x] CHK026 Are the three variants limited to GLSL ES 3.00 without extensions, with at most 32 uniform vectors and
  byte-identical base texts? [Coverage, Spec §Non-functional "Portability"; contract §Shader surface; research D7]

## Pacer, flash limits, determinism, memory and performance

- [x] CHK027 Are the gaps between two cuts, between a step and a cut, and before an opposite step quantified (16 and
  16 frames) for every cause of a change? [Clarity, Spec §FR-006, §O2; data-model §Settings]
- [x] CHK028 Do the pacing criteria cover every kind of change that FR-006 paces, and are the first picture and the
  camera named as exceptions? [Coverage, Spec §FR-006, §SC-006; F10]
- [x] CHK029 Is the flash criterion written so that it includes a selection and that a picture which never changes
  fails it? [Measurability, Spec §SC-006; F11]
- [x] CHK030 Is the step length bounded per level (16 … 20 frames, never shorter), and is it stated for Reduce Motion
  and the flat fallback? [Conflict, Spec §FR-006, §Edge Cases; contract §LabyrinthStepLength; F4]
- [x] CHK031 Are the sources of time named, and are clocks, randomness and device state excluded? [Completeness, Spec
  §Non-functional "Determinism"]
- [x] CHK032 Are memory (under 1 MB), pickables and picks per touch bounded by numbers, with estimates marked and
  latency left to the device campaign? [Measurability, Spec §Non-functional; data-model §Memory]

## Shared reuse, originality, paid content, privacy

- [x] CHK033 Is each shared piece named with its gate, its commit and its state in the ledger, and is a private copy
  excluded? [Dependency, contract §Needed; plan §Copy check, §Order of work; F19]
- [x] CHK034 Is it stated which settings and states cause a change of the picture, so that none costs a cut without
  showing anything? [Consistency, Spec §FR-006; contract §LabyrinthPictureContent; F20]
- [x] CHK035 Are licensing, originality, privacy, the absence of ads and the untouched entitlement of the premium
  experience stated as requirements? [Coverage, Spec §Canonical overrides, §Non-functional]

## Testing and evidence

- [x] CHK036 Does every success criterion name its levels, start state, window and count, the nine stills included, so
  that two testers get the same cases? [Measurability, Spec §SC-001 … §SC-008; F18]
- [x] CHK037 Is each success criterion tied to a run-check with an exact command, and is a run with 0 tests excluded
  as a pass? [Traceability, plan §Run-checks; F18]
- [x] CHK038 Are model figures, recorded figures and figures still to be measured told apart wherever they appear?
  [Clarity, Spec §Three kinds of figures; quickstart §Values to be measured]
- [x] CHK039 Are the evidence types listed (exit status, replay proof, stills with SHA-256, source hash, simulator
  result, later device samples), and is a ticked box excluded as proof? [Completeness, Spec §Exit gates]
- [x] CHK040 Are the work left to later gates and the order of simulator and device tests stated, so that no simulator
  figure counts as a device figure? [Scope, Spec §Canonical overrides; plan §Risks, §Simulator route]

## Findings

Ranked by severity: F1 … F4 high, F5 … F19 medium, F20 … F22 low. Line numbers are those of the documents of
2026-12-27 before the correction. "Resolved" names where the proposed documents carry it. [M] is a model figure, a
prediction.

| Finding | Severity | Items |
|---|---|---|
| F1 With a gate selected, the lit exit ring would go out | high | CHK024 |
| F2 The rise of 0.05 has two units and no room for one part | high | CHK022 |
| F3 "MUST be found at once" cannot be checked without a person | high | CHK023 |
| F4 The flat fallback would still be asked for steps | high | CHK006, CHK030 |
| F5 A chosen closed slot looks as bright as an open one | medium | CHK017 |
| F6 What the lit floor tile means is not stated | medium | CHK017 |
| F7 A step cannot be refused by the drawing of another level | medium | CHK004 |
| F8 Input with a picture of another level has two results | medium | CHK003 |
| F9 Reduce Motion switched during a step is not specified | medium | CHK006 |
| F10 The pacing rule has no first picture, no camera and no end; its test leaves out selection, gain and level | medium | CHK011, CHK028 |
| F11 The simulator flash cases never select a gate, and an idle pacer passes them | medium | CHK029 |
| F12 US3 scenario 2 has no middle frame | medium | CHK019 |
| F13 The ids of the accessibility frames and of the strip are not stated | medium | CHK014 |
| F14 The reading of a body tapped during a step is ambiguous | medium | CHK008 |
| F15 The cursor rail could be cut out with the pointer spheres | medium | CHK018 |
| F16 Hidden slots may be demanded by a tap test | medium | CHK020 |
| F17 Byte equality and the cap rule lack their conditions | medium | CHK025 |
| F18 Run-check rows and evidence that prove less than they say | medium | CHK036, CHK037 |
| F19 Three earlier gates are still pending | medium | CHK033 |
| F20 Increase Contrast without a selection would cost a cut that shows nothing | low | CHK034 |
| F21 Small rules stand in one document only, or are wrong there | low | CHK001, CHK006, CHK007, CHK009 |
| F22 Leftovers of earlier drafts | low | — |

### F1 — With a gate selected, the lit exit ring would go out

- **Where**: contracts/interaction.md:405-411; research.md:166-171.
- **What is wrong**: Every other tile and the ring get strength 0, but the raised cap of 0.40 stands for all of class
  12. The ring of a solved run gives light at 0.93 … 0.95 encoded; capped it falls to 0.66 [M]. So the exit light goes
  out as soon as any gate is selected, and the still without a selection cannot show it.
- **Correction**: At strength 0 the base expression runs unchanged, in a branch. The twin test compares ring and other
  tiles with and without a selection on an escaped level.
- **Resolved**: spec.md FR-008; contract §Shader surface; research D5; plan.md A13, §Pre-mortem 12.

### F2 — The rise of 0.05 has two units and no room for one part

- **Where**: research.md:147-165, 197-202; spec.md:581-584; plan.md:386.
- **What is wrong**: SC-007 asks for encoded luminance; research D5 calls its table linear, although the model
  encodes. The least part (other slots of tl-041 gate 1) has 0.056 [M]. That leaves 0.006, less than the 2/255 = 0.008
  which the parity test allows, so a correct picture can fail.
- **Correction**: Name the unit. Ask for 0.05 as the mean over all visible pixels of the whole selection: 0.094 at
  least on the stills, 0.081 on all 100 levels [M]. Each visible part only has to rise. This changes ruling Q1.
- **Resolved**: spec.md SC-007; research D5; quickstart.md §Values; plan.md §Rulings.

### F3 — "MUST be found at once" cannot be checked without a person

- **Where**: spec.md:446; plan.md:17, 226; quickstart.md:77.
- **What is wrong**: The archived prompt asks for criteria that need no human judgement. No test decides "at once".
- **Correction**: At least 60 pixels of the selected gate rise by 0.05 or more on each selection still. Predicted:
  313, 199 and 84 [M]. On all 100 levels the least is 36 (tl-093), so it is a claim for the three stills only. Looking
  at the still stays, as an extra.
- **Resolved**: spec.md FR-008, SC-007; research D5; plan.md §Pre-mortem 10; quickstart.md.

### F4 — The flat fallback would still be asked for steps

- **Where**: spec.md:385-386; contracts/interaction.md:111-113, 383-385, 392.
- **What is wrong**: The spec says that every change is a cut then. The caller passes `reduceMotion` for Reduce Motion
  only, so the pacer answers steps. The flat drawing shows the lower tick during a step: it jumps at the last frame of
  a step up and at the first of a step down, not where the pacer counts.
- **Correction**: The caller passes true also as soon as `fallbackReason` is set.
- **Resolved**: spec.md §Edge Cases, FR-006; contract §LabyrinthPicturePacer, §Experience; data-model.md §Life of one
  frame; research D13; plan.md A14, §Fail-closed, §Risks.

### F5 — A chosen closed slot looks as bright as an open one

- **Where**: quickstart.md:78; spec.md:445-452; research.md:149-150.
- **What is wrong**: On faces that look up a chosen closed slot has 0.38 at gain 0.16 and 0.66 at 0.8; an open one
  without the highlight has 0.31 … 0.52 [M]. No document says that brightness tells nothing. The row "the chosen slot
  is the brightest of its dial" is false: on tl-041 gate 1 slot 0 has 0.545 and slot 2, which acts next, 0.550 [M].
- **Correction**: State that openness is told by height, pane, lintel light and words. Compare the chosen slot with
  itself on the selection still.
- **Resolved**: spec.md §Edge Cases; research D5; quickstart.md §Simulator.

### F6 — What the lit floor tile means is not stated

- **Where**: spec.md:444-448; research.md:173-196; contracts/interaction.md:408-409.
- **What is wrong**: Nobody says how it differs from an open gate and from a walked tile. It does not pass for an open
  gate: at most 0.66, the dimmest open lintel 0.76 [M]. But at gain 0.8 a walked and a plain tile look alike (0.66 and
  0.66), and the traveler and the gate can hide it: 11 of 450 gate pictures show fewer than 8 pixels, one none [M].
- **Correction**: State all three. The walked state is given in words, and no test asks for a visible tile.
- **Resolved**: spec.md §Edge Cases; research D5.

### F7 — A step cannot be refused by the drawing of another level

- **Where**: contracts/interaction.md:378, 386-391; plan.md:210; data-model.md:93-98.
- **What is wrong**: "A picture of another level changes nothing" holds for a cut only: `.step` names no level. It is
  also open what is wanted while the old picture still stands.
- **Correction**: `show` ignores a cut to another level; the caller never passes such a step. Until the cut the wanted
  state is that of the new play: its level id, no selection, its `focusTick`.
- **Resolved**: spec.md §Edge Cases; contract §Experience; data-model.md §Life of one frame; plan.md A12,
  §Fail-closed.

### F8 — Input with a picture of another level has two results

- **Where**: data-model.md:78; contracts/interaction.md:335; plan.md:199.
- **What is wrong**: The row "another level" sets `focusTick`. That is true for a new controller. One that is given a
  foreign snapshot keeps its level, and a running scrub returns to its start.
- **Correction**: Two rows: a new controller, and foreign input.
- **Resolved**: spec.md §Edge Cases; contract §Rules; data-model.md §State changes; plan.md §Fail-closed.

### F9 — Reduce Motion switched during a step is not specified

- **Where**: spec.md:371-386, 425-438; plan.md:193-212.
- **What is wrong**: The drawing jumps to the end of the step at once, while the pacer goes on counting. The jump can
  lie nearer than 16 frames to the last change.
- **Correction**: State both directions of the switch, and that this one change comes from the setting. SC-006 tests
  it at frame 10.
- **Resolved**: spec.md §Edge Cases, SC-006; contract §Experience; plan.md §Fail-closed.

### F10 — The pacing rule has no first picture, no camera and no end; its test leaves out selection, gain and level

- **Where**: spec.md:425-438, 564-567; US5 scenario 3.
- **What is wrong**: FR-006 paces selection and gain, the host series alternate ticks and edits only. The first
  picture and the unpaced camera stand in other documents. "The last wanted state is reached" has no bound.
- **Correction**: Add the three kinds of change, both exceptions, and the bound of 56 frames: a step of 20, a rest of
  16, a step of 20. A search over mixed orders finds 55 [M].
- **Resolved**: spec.md US5, FR-006, SC-006; research D13.

### F11 — The simulator flash cases never select a gate, and an idle pacer passes them

- **Where**: spec.md:571-580; plan.md:387.
- **What is wrong**: A selection alone changes a region by up to 0.20 (tl-019 start, gain 0.8), twice what counts as a
  swing [M]; none of the seven cases has one. The cases do not say whether the beat runs. A pacer that never answers
  in one case would show no flash there.
- **Correction**: An eighth case, tl-038 start with gate 0 selected; as a closed loop it has 6 swings, 3 flashes [M].
  The beat runs with the frame index, and the list of change frames is compared with the host's.
- **Resolved**: spec.md SC-006; research D13; plan.md §Run-checks, §Rulings.

### F12 — US3 scenario 2 has no middle frame

- **Where**: spec.md:267-270, 532.
- **What is wrong**: "Half way through the step" does not exist: the step of tl-041 has 19 frames. The point itself is
  good: at frames 7 to 12 the traveler is the nearest surface there, at rest none is [M, own ray test].
- **Correction**: Name frame 10 of 19.
- **Resolved**: spec.md US3 scenario 2; research D13.

### F13 — The ids of the accessibility frames and of the strip are not stated

- **Where**: contracts/interaction.md:150-151, 353-360; data-model.md:36-54.
- **What is wrong**: The shared view joins frame and control by id. An element is k or 16, a pick id `frameBase` + k.
  `elementPickables` does not say which it returns; with pick ids every element would lose its frame. The strip's
  identifier has no value, but the interface test needs it.
- **Correction**: The frames carry the element ids. The strip is "time-lock-labyrinth.slots" with the shared endings.
- **Resolved**: contract §Picking, §Experience; data-model.md §Pick ids.

### F14 — The reading of a body tapped during a step is ambiguous

- **Where**: spec.md:332-334, 365-366, 409; contracts/interaction.md:299.
- **What is wrong**: "At the shown tick" has no meaning between two ticks. Strip and words follow the wanted tick at
  once, but only plan.md says so.
- **Correction**: Readings, strip and words use the wanted tick; pointer, pane and bodies in the picture the drawn
  one.
- **Resolved**: spec.md §Edge Cases, FR-003; contract §Rules.

### F15 — The cursor rail could be cut out with the pointer spheres

- **Where**: contracts/interaction.md:138-149; spec.md:399-400.
- **What is wrong**: Rail and pointers are one coded part: code 0 is the bar, 1 + k are the spheres. The spec excludes
  the spheres. The contract does not say that the pickable is code 0 alone. With the spheres in it a tap beside a dial
  would start a scrub.
- **Correction**: Say it in both, and that a touch near a sphere is a touch near its dial.
- **Resolved**: spec.md FR-002; contract §Rules; data-model.md §Pick ids.

### F16 — Hidden slots may be demanded by a tap test

- **Where**: spec.md:526-536.
- **What is wrong**: SC-007 excludes hidden parts, SC-002 and SC-003 do not. A slot sector may have no visible point.
- **Correction**: No tap has to reach a hidden part; the selection of all slots is proven by strip and keys.
- **Resolved**: spec.md §Edge Cases, SC-002.

### F17 — Byte equality and the cap rule lack their conditions

- **Where**: spec.md:451, 584-587.
- **What is wrong**: "The caps of R03-G20-05 still hold" contradicts the raised cap: 0.25 there, 0.16 for a closed
  slot, 0.40 here. FR-008 names the missing selection as the only condition of byte equality; camera and size count
  too.
- **Correction**: Old caps for unselected parts, 0.40 for selected ones without light, none of these at the glow
  threshold 0.55. Name all three conditions.
- **Resolved**: spec.md FR-008, SC-007.

### F18 — Run-check rows and evidence that prove less than they say

- **Where**: plan.md:252, 275; data-model.md:102-121; spec.md:589-592; quickstart.md:79.
- **What is wrong**: `baseline` compares with the commit before the first change, so it cannot show a move since the
  plan. `shared-untouched` sees only commits that name this gate. The fixture has no `method`, and the 61st transcript
  has no name. The nine stills have no gate, slot, tick, size or gain; quickstart puts the scrub still between two
  ticks, the spec at a tick.
- **Correction**: Compare with the plan's commit; list every commit on the shared paths; add `method`, `during` and
  the name; fix all nine stills.
- **Resolved**: plan.md §Run-checks; data-model.md §Fixture; spec.md SC-008; quickstart.md §Simulator.

### F19 — Three earlier gates are still pending

- **Where**: spec.md:706-707; plan.md:327.
- **What is wrong**: "No step waits for another gate", but R03-G17-06, R03-G18-06 and R03-G19-06 are pending in the
  ledger. The plan of R03-G21-06 waits for their records from its step 4 on.
- **Correction**: The same rule here. The pieces themselves are in the sources.
- **Resolved**: spec.md §Exit gates; plan.md §Order of work.

### F20 — Increase Contrast without a selection would cost a cut that shows nothing

- **Where**: contracts/interaction.md:95-107; data-model.md:19.
- **What is wrong**: The gain is part of the paced content also with nothing selected. A switch then gives a cut
  without a visible change and holds back the next step by 16 frames.
- **Correction**: Without a selection the content stores a gain of 0.
- **Resolved**: spec.md FR-006; contract §LabyrinthPictureContent; data-model.md §Entities; research D13; plan.md A15.

### F21 — Small rules stand in one document only, or are wrong there

- **Where**: spec.md:285, 384, 418-423; data-model.md:66; plan.md:207; contracts/interaction.md:328-332.
- **What is wrong**: Half a tick rounds away from zero. A double tap on empty space also clears the selection by its
  first tap; data-model.md says that it does not. After a frame index that falls back a running step shows its end;
  "nothing is drawn" is wrong. That an output carries the values after the input stands in the contract only.
- **Correction**: State the four rules.
- **Resolved**: spec.md US3 scenario 5, §Edge Cases, FR-001, FR-005; contract §Rules; data-model.md §State changes;
  plan.md §Fail-closed.

### F22 — Leftovers of earlier drafts

- **Where**: spec.md:31-33; contracts/interaction.md:14-18, 268-270; plan.md:319.
- **What is wrong**: Two broken lines, a table cut in two by a blank line, "model scripts moved" although they are,
  and requirements without short names.
- **Correction**: Correct them.
- **Resolved**: spec.md §Source provenance, §Requirements; contract §Needed, §Shading; plan.md §Order of work.

### Areas without a finding

- The quarter turn. Its pivot is set only by a touch-down on an echo or the rail, so an orbit never sees it. A second
  finger is turned about the same point, so the pinch distance stays, and after a pinch the last finger does nothing.
- Rests of 16 and 16 lie inside the ranges of the shared pacer (6 … 60 and 10 … 60); step lengths are 16 … 20.
- 41 and 75 pickables: 24 or 54 dial pieces, 4 or 6 frames and as many panes, 4 echo fields, traveler, rail and 3
  sentinels. Both counts and the memory figures come out of the model again.
- Part codes: tile i has route index i, no route cell repeats, and a gate never stands on index 0. In 24 levels one
  stands on the exit cell; the ring has its own code, so only the tile is lit.
- US3 scenario 1: a slot of gate 1 is the nearest surface at (185, 475) in the model's own ray test.
- An unknown accessibility id, a long press, a resize, the partner of an orbit, `levelEnded` for a locked gate and the
  filter that matches no test are stated already.
- Licensing, paid content, privacy, no ads, and device order.

## Notes

- Mark items `[x]` only after review of the corrected text. `/speckit-implement` reads the markers and never changes
  them.
- `checklists/requirements.md` has its own life under `/speckit-specify` and `/speckit-clarify`.
- The lead accepted the findings (F1 … F22; F19 with commits instead of ledger records), the documents were corrected,
  and on 2026-12-27 the lead evaluated every item against the corrected text: 40 of 40 hold.
