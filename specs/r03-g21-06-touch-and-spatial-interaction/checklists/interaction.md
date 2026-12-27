# Requirements Quality Checklist: R03-G21-06 — Phase Garden touch and spatial interaction

**Purpose**: unit tests for English for the requirements of R03-G21-06. It covers completeness, UX clarity,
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

- [x] CHK001 Is one outcome stated for a tap, a drag and a press held longer than 0.3 s on each kind of part and on
  empty space? [Completeness, Spec §FR-003, §FR-005, §Edge Cases; F14]
- [x] CHK002 Is it stated what a key, a row press or an accessibility command does to a scrub, a press or an orbit in
  progress? [Completeness, Spec §Edge Cases, §FR-005; contract §Rules]
- [x] CHK003 Are all ends of a scrub listed (release after steps, release at 0 steps, second finger, cancel, command,
  foreign snapshot), each with its tick and announcement? [Completeness, Spec §Edge Cases; data-model §State changes;
  F18, F20]
- [x] CHK004 Is it specified who makes the drawing of a new level, on which frame, and what is wanted and shown until
  then? [Gap, Spec §Edge Cases; contract §PhaseGardenExperience; research D13; F9]
- [x] CHK005 Does the refusal table give a cue and a text for every refusal reason of the rules, with `levelEnded`
  split into solved and impossible? [Completeness, Spec §Replay]
- [x] CHK006 Is the behaviour defined when Reduce Motion is switched during a step, when the frame index falls back,
  when the view is resized during a gesture and when the flat drawing takes over? [Coverage, Spec §Edge Cases; F6,
  F11, F15, F21]

## Clarity

- [x] CHK007 Is it unambiguous whether selection, tick and scrub in an output are the values before or after the
  input? [Ambiguity, Spec §FR-001; F5]
- [x] CHK008 Are "wanted tick" and "shown tick" kept apart, and is it stated which of them the rows, the words and the
  pointer follow? [Clarity, Spec §Key Entities, §Edge Cases; F20]
- [x] CHK009 Is the scrub quantified by direction, points per tick, rounding and clamping? [Clarity, Spec §FR-005;
  F20]
- [x] CHK010 Is the difference between the slot that led to a tick and the slot that acts next defined, also for the
  first and the last tick? [Clarity, Spec §Edge Cases, §Counterexamples 2]
- [x] CHK011 Is "at rest" bounded by a number of frames after the last change of the wanted state? [Measurability,
  Spec §FR-006; F10]

## Accessibility

- [x] CHK012 Are label, value, adjustment and actions defined for every element, and is their number bounded?
  [Completeness, Spec §FR-010]
- [x] CHK013 Is it specified that an action for an unknown element changes nothing, not even a running touch? [Gap,
  Spec §FR-010, §Edge Cases; F1]
- [x] CHK014 Is it stated which ids join an element's frame to its control? [Clarity, contract §PhaseGardenPicking;
  data-model §Pick ids; F12]
- [x] CHK015 Is a partner named for every touch gesture in the parity criterion, also for the orbit, which has no key?
  [Consistency, Spec §SC-005; F16]
- [x] CHK016 Are button sizes stated in points for every loop length, flower count, window width and text size they
  apply to? [Clarity, Spec §SC-003, §FR-004]
- [x] CHK017 Is every fact that a colour, a symbol or the highlight carries also required in words? [Coverage, Spec
  §FR-004, §FR-008; F2]

## Depth picking

- [x] CHK018 Are all pickable parts listed, with the parts that never win the 22-point fallback, in the same way in
  spec and contract? [Consistency, Spec §FR-002; contract §PhaseGardenPicking; F8]
- [x] CHK019 Is the picture on which a touch during a step is tested given by level, frame and place, so that rounding
  decides nothing? [Measurability, Spec §SC-002; F7]
- [x] CHK020 Is it stated which parts may be hidden, and by which other ways each slot must stay reachable? [Coverage,
  Spec §Edge Cases, §SC-002; F13]
- [x] CHK021 Are window, camera, shown tick and touch radius given for each picking case, the drag beside the trail
  field included? [Completeness, Spec §US3, §SC-002; F8]

## Highlight and GLSL ES 3.00 portability

- [x] CHK022 Is the rise in luminance defined by the pixels it is averaged over, the gain and the pictures it applies
  to? [Ambiguity, Spec §SC-007; F4]
- [x] CHK023 Is the ratio of badge to sector limited to the faces and the state in which it can hold, with a rule for
  the others? [Conflict, Spec §FR-008; research D6; F3]
- [x] CHK024 Are all conditions named under which the picture equals the recorded stills byte for byte? [Completeness,
  Spec §FR-008, §SC-007; F17]
- [x] CHK025 Is the glow bound consistent with parts that are bright from bloom or present light? [Consistency, Spec
  §FR-008, §SC-007; F17]
- [x] CHK026 Are the shader variants limited to GLSL ES 3.00 without extensions, with a uniform limit and unchanged
  base sources? [Coverage, Spec §Non-functional "Portability"; contract §Shader surface]

## Pacer, flash limits, determinism, memory and performance

- [x] CHK027 Are the gaps between two cuts, between a step and a cut, and before an opposite step quantified for every
  cause of a change? [Clarity, Spec §FR-006]
- [x] CHK028 Do the pacing criteria cover every kind of change that FR-006 paces, and are the unpaced ones named?
  [Coverage, Spec §FR-006, §SC-006; F10]
- [x] CHK029 Is the flash criterion written so that a picture that never changes fails it? [Measurability, Spec
  §SC-006; F21]
- [x] CHK030 Is the step length stated for Reduce Motion and for the flat drawing, so that the gap of 10 frames also
  holds there? [Conflict, Spec §Edge Cases; contract §PhaseGardenExperience; F6]
- [x] CHK031 Are the sources of time named, and clocks, randomness and device state excluded? [Completeness, Spec
  §Non-functional "Determinism"]
- [x] CHK032 Are memory, pickables and picks per touch bounded by numbers, with estimates marked and device figures
  left to the device campaign? [Measurability, Spec §Non-functional]

## Shared reuse, originality, paid content, privacy

- [x] CHK033 Is each shared piece named with the gate it comes from and its present state, and is a private copy
  excluded? [Dependency, Spec §Lift candidates; plan §Copy check; F19]
- [x] CHK034 Do the fields of the row buttons match the committed shared strip, symbols included? [Conflict, contract
  §Content of the rows; research D10; F2]
- [x] CHK035 Are licensing, originality, privacy, the absence of ads and the untouched entitlement of the premium
  experience stated as requirements? [Coverage, Spec §Canonical overrides, §Non-functional]

## Testing and evidence

- [x] CHK036 Does every success criterion name its levels, start state, window and count, so that two testers get the
  same cases? [Measurability, Spec §SC-001 … §SC-008]
- [x] CHK037 Is each success criterion tied to a run-check with an exact command, and is a run without tests excluded
  as a pass? [Traceability, plan §Run-checks]
- [x] CHK038 Are model figures, recorded figures and figures still to be measured told apart wherever they appear?
  [Clarity, Spec §Source provenance; quickstart §Measured values]
- [x] CHK039 Are the evidence types listed (exit status, replay proof, stills with SHA-256, source hash, simulator
  result, later device samples), and is a ticked box excluded as proof? [Completeness, Spec §Exit gates]
- [x] CHK040 Are the work left to later gates and the order of simulator and device tests stated, so that no simulator
  figure counts as a device figure? [Scope, Spec §Canonical overrides; plan §Risks]

## Findings

Ranked by severity: F1 … F4 high, F5 … F19 medium, F20 … F22 low. Line numbers are those of the documents of
2026-12-27 before the correction. "Resolved" names where the proposed documents carry the correction. [M] is a model
figure, a prediction.

| Finding | Severity | Items |
|---|---|---|
| F1 An unknown accessibility id would end a running touch | high | CHK013 |
| F2 The strip has symbols, but the contract still puts glyphs into text | high | CHK017, CHK034 |
| F3 The badge ratio of FR-008 cannot be met as written | high | CHK023 |
| F4 The rise of 0.05 in SC-007 has no unit | high | CHK022 |
| F5 The output of a selecting command may carry the old selection | medium | CHK007 |
| F6 The flat fallback would jump twice within 7 frames | medium | CHK006, CHK030 |
| F7 "Half-way through the step" is the one place where the pick is not defined well | medium | CHK019 |
| F8 The ring in the 22-point fallback, and a drag beside the field that meets a bead | medium | CHK018, CHK021 |
| F9 A step cannot be refused by the drawing of another level | medium | CHK004 |
| F10 The pacing rule has no first picture, no camera and no end; its test leaves out selection and gain | medium | CHK011, CHK028 |
| F11 Reduce Motion switched during a step is not specified | medium | CHK006 |
| F12 Two id spaces for flowers; accessibility frames could be lost | medium | CHK014 |
| F13 Parts that are hidden may be demanded by a tap test | medium | CHK020 |
| F14 A long press has two answers | medium | CHK001 |
| F15 A resize during a gesture reframes the orbit, or does not | medium | CHK006 |
| F16 "20 of 20" for keys counts gestures that have no key | medium | CHK015 |
| F17 Byte equality and the glow bound lack their conditions | medium | CHK024, CHK025 |
| F18 Input with a snapshot of another level has two results | medium | CHK003 |
| F19 The state of the shared pieces is out of date, and two new ones are not named | medium | CHK033 |
| F20 Small rules of the scrub, the strip and the taps stand in one document only | low | CHK003, CHK008, CHK009 |
| F21 The frame index that falls back, and a flash test that an idle pacer would pass | low | CHK006, CHK029 |
| F22 Leftovers of earlier drafts | low | — |

### F1 — An unknown accessibility id would end a running touch

- **Where**: contracts/interaction.md:235-242, 250-261; spec.md:313-315, 400-409; plan.md:188-204.
- **What is wrong**: The rule says that `accessibility` begins with ending the touch. So an action for an id that
  names nothing discards a scrub before it is refused. The spec says nothing about unknown ids.
- **Correction**: Look up the id first. An unknown id returns the unchanged output, and a running touch goes on.
  SC-001 gets a step for it.
- **Resolved**: spec.md §Edge Cases, FR-010, SC-001; contract §Rules; data-model.md §State changes; plan.md A14,
  §Fail-closed; research D11.

### F2 — The strip has symbols, but the contract still puts glyphs into text

- **Where**: contracts/interaction.md:145-151, 280-290; research.md:208; plan.md:17-18, 285-286, 374-377.
- **What is wrong**: Ruling OR1 is accepted and `PuzzleSlot.symbols` is committed (`23e16e274`). `BloomStripButton`
  has no such field, the table puts glyphs into `title` and `state`, and research D10 says that the field is missing.
  An implementer would build the rejected way.
- **Correction**: Add `symbols: [String]`. The slot row passes the flower's shape and `lock.fill`, the wind row the
  shape. Words stay in `state`, `label` and `value`. The note on the returning run-checks goes.
- **Resolved**: spec.md FR-004; contract §PhaseGardenScene, §Content of the rows; research D10; plan.md §Summary, A8,
  §Run-checks, OR1.

### F3 — The badge ratio of FR-008 cannot be met as written

- **Where**: spec.md:387-388, 509; plan.md:168, 211, 355; research.md:117-122.
- **What is wrong**: "At least 1.5 to its sector" names no faces. The model gives 1.64 at 0.2 and 1.54 at 0.8 on top
  faces with the sector in use at the wind crest, and pixel means of at least 1.70 and 1.54. On side faces that look
  into the lamp it gives 1.00 without a highlight and 1.28 at 0.2 [M]. A twin test over all normals would fail.
- **Correction**: Ask for 1.5 on top faces and between pixel means, at both gains. Elsewhere the highlight must not
  lower the ratio. Name it as a deviation.
- **Resolved**: spec.md FR-008; plan.md §Summary, A4, §Deviations; research D6.

### F4 — The rise of 0.05 in SC-007 has no unit

- **Where**: spec.md:506-509; plan.md:216, 365; research.md:128-148.
- **What is wrong**: "The selected parts' luminance by at least 0.05 on average" can mean the selection or each piece.
  Per piece it fails: low petals rise by 0.036 … 0.051, the sector of pg-041 slot 0 by 0.047 [M]. That slot as a whole
  has 0.051 on 18 pixels, no room for a measurement.
- **Correction**: Ask for 0.05 as the mean over all visible pixels of the whole selection, on the six selection stills
  (predicted least 0.063 [M]). Everything else that is visible only has to rise. Pixels lit by bloom or present light
  are left out, and a part without a visible pixel is not tested.
- **Resolved**: spec.md SC-007; plan.md §Pre-mortem 7, §Deviations; research D7; quickstart.md §Measured values.

### F5 — The output of a selecting command may carry the old selection

- **Where**: contracts/interaction.md:63-75, 127-130; spec.md:342-344, 447; data-model.md:19.
- **What is wrong**: No document says whether selection, tick and scrub in the output are those before or after the
  input. The sibling gate had this fault.
- **Correction**: They are the values after the input, for commands too. The output is made last. SC-001 checks it.
- **Resolved**: spec.md FR-001, SC-001, §Key Entities; contract §Rules; data-model.md §Entities; research D11.

### F6 — The flat fallback would jump twice within 7 frames

- **Where**: spec.md:333-334; contracts/interaction.md:337-339; research.md:241-244.
- **What is wrong**: The spec says that every change is a cut then, but the caller passes 0 as step length only under
  Reduce Motion. The pacer would go on answering steps. The flat drawing shows the lower tick during a step, so a step
  and the step back jump at frame N and at N + 7 (arithmetic from the code), below the 10.
- **Correction**: The caller passes step length 0 under Reduce Motion and as soon as `fallbackReason` is set.
- **Resolved**: spec.md §Edge Cases, FR-006; contract §PhaseGardenExperience; data-model.md §Life of one frame;
  plan.md A13, §Fail-closed, §Risks; research D14.

### F7 — "Half-way through the step" is the one place where the pick is not defined well

- **Where**: spec.md:465-466; research.md:177-178.
- **What is wrong**: Half-way the pointer is equally near to two slots, so rounding decides. Up to about frame 8
  petals also hide the pointer in pg-001 [M]. A touch on the ring gives the same control as the field below it, so the
  control cannot show that the ring was picked as drawn.
- **Correction**: Test at frame 10 of 19, where the pointer stands for slot 0 (at rest slot 2). Take the ring at 150
  degrees by its own id, and the tip of flower 0's opening petal 6, below which the bed lies at both rest ticks. A ray
  test in the model confirms all three.
- **Resolved**: spec.md FR-002, SC-002; research D9.

### F8 — The ring in the 22-point fallback, and a drag beside the field that meets a bead

- **Where**: spec.md:352-353, 462-465; contracts/interaction.md:98; research.md:179-180.
- **What is wrong**: The contract keeps field, ring and blocker out of the fallback, the spec only the field. And "a
  drag that starts 20 points beside the trail field orbits" is false near a bead: on every level some of 72 directions
  have a bead within 22 points there [M], and a bead scrubs.
- **Correction**: Exclude the ring in the spec too. Name the place of the drag: 150 degrees clockwise from the far
  side, free on all 100 levels [M].
- **Resolved**: spec.md FR-002, SC-002; research D9.

### F9 — A step cannot be refused by the drawing of another level

- **Where**: contracts/interaction.md:326-328, 340-341; plan.md:203, 343-344; research.md:235-239; spec.md:326-327.
- **What is wrong**: "A picture of another level changes nothing" holds for a cut only: `.step` names no level. It is
  also open which state the caller wants while the old picture still stands.
- **Correction**: `show` ignores a cut to another level. The caller never passes a step to another level's drawing.
  Until the cut is answered it forms the wanted state from the new play: its level id and loop, no selection, its
  `focusTick`.
- **Resolved**: contract §PhaseGardenExperience; research D13; data-model.md §Life of one frame; plan.md §Fail-closed,
  §Risks; spec.md §Edge Cases.

### F10 — The pacing rule has no first picture, no camera and no end; its test leaves out selection and gain

- **Where**: spec.md:293-294, 372-378, 494-497; data-model.md:105.
- **What is wrong**: FR-006 paces selection and gain, but the host series alternate only ticks, edits and levels.
  FR-006 does not say that the first picture is drawn at once and that the camera is not paced. "The last wanted state
  is reached" has no bound.
- **Correction**: Add selection and gain to the series, both exceptions to FR-006, and the bound of 46 frames (20 + 6
  + 20, the pacer's own contract).
- **Resolved**: spec.md US5 scenario 3, FR-006, SC-006; research D4.

### F11 — Reduce Motion switched during a step is not specified

- **Where**: spec.md:302-336, 372-378; research.md:76.
- **What is wrong**: The drawing jumps to the end tick at once, while the pacer goes on with the step. The jump may
  lie nearer than 10 frames to the cut before it. No document says so.
- **Correction**: State both directions of the switch, and that this single change comes from the setting. SC-006
  tests it.
- **Resolved**: spec.md §Edge Cases, SC-006; research D4.

### F12 — Two id spaces for flowers; accessibility frames could be lost

- **Where**: contracts/interaction.md:88-97, 167-168; data-model.md:36-47.
- **What is wrong**: A flower's element id is its index, its pick id is `flowerBase` + k. The shared view matches
  frames to controls by id and hides a control without a frame. `elementPickables` does not say which ids it uses.
- **Correction**: The element pickables carry the element ids.
- **Resolved**: contract §PhaseGardenPicking; data-model.md §Pick ids.

### F13 — Parts that are hidden may be demanded by a tap test

- **Where**: spec.md:320-321, 460-469; plan.md:216.
- **What is wrong**: At the starts another part covers the centre of 107 of 392 badges and of 228 of 540 marks, and
  slot 1 of pg-081 has no visible pixel [M]. Nothing says that a tap need not reach them.
- **Correction**: Say so, and prove the selection of all slots by row, keys and element.
- **Resolved**: spec.md §Edge Cases, SC-002; research D9; plan.md §Pre-mortem 7.

### F14 — A long press has two answers

- **Where**: spec.md:316-317; contracts/interaction.md:234.
- **What is wrong**: The spec calls every press that does not move a tap. The contract, and the shared recognizer,
  give nothing after 0.3 s, and the contract says it for the field only.
- **Correction**: A tap is lifted within 0.3 s. A longer press does nothing, on every part.
- **Resolved**: spec.md §Edge Cases; contract §Rules; data-model.md §State changes.

### F15 — A resize during a gesture reframes the orbit, or does not

- **Where**: spec.md:330; contracts/interaction.md:223-224.
- **What is wrong**: The spec reframes during the gesture. The contract reframes only while no pointer is down.
- **Correction**: The contract is right: reframe once no finger is down.
- **Resolved**: spec.md §Edge Cases.

### F16 — "20 of 20" for keys counts gestures that have no key

- **Where**: spec.md:473-474; data-model.md:121-122.
- **What is wrong**: The orbit has no key, and Escape as partner of a second finger clears the selection, which the
  touch does not. data-model.md already says it otherwise.
- **Correction**: The partner of the orbit is "Reset view". The partner of a discarded scrub is the same ticks moved
  there and back.
- **Resolved**: spec.md SC-005.

### F17 — Byte equality and the glow bound lack their conditions

- **Where**: spec.md:391, 509-512; plan.md:231-232.
- **What is wrong**: The stills are equal only with nothing selected, no camera set and 256 × 256; the spec names the
  first alone. And "no highlighted pixel reaches the glow threshold" is false for a selected flower in full bloom,
  whose bloom light is above it by design.
- **Correction**: Name all three conditions. Limit the glow bound to pixels without bloom or present light.
- **Resolved**: spec.md FR-008, SC-007.

### F18 — Input with a snapshot of another level has two results

- **Where**: contracts/interaction.md:262; data-model.md:74; plan.md:193.
- **What is wrong**: data-model.md sets the tick to `focusTick` for "another level", which is true for a new
  controller. A controller that gets a foreign snapshot keeps its own level, and a running scrub returns to its start.
- **Correction**: Two rows: a new controller, and foreign input.
- **Resolved**: spec.md §Edge Cases; contract §Rules; data-model.md §State changes; plan.md §Fail-closed.

### F19 — The state of the shared pieces is out of date, and two new ones are not named

- **Where**: spec.md:54-56, 604-607; plan.md:66-68, 285, 304-316; contracts/interaction.md:215-219;
  quickstart.md:28-29.
- **What is wrong**: The pieces called planned or missing are committed (`40a437737`, `ba0c2c24f`, `23e16e274`), but
  their three gates are still pending. A second lift of R03-G19-06, `TickScrubSession` and `PuzzleTimeStrip`, was
  committed during this review (`7ba6db2d7`). It holds what this gate would write again (wanted tick, scrub, flag of
  an ended touch, tick row), against rule 13.
- **Correction**: Correct the status and adopt both pieces.
- **Resolved**: spec.md §Canonical overrides, §Lift candidates; plan.md §Summary, §Copy check, §Order of work;
  contract §Needed; research D10, D11; quickstart.md.

### F20 — Small rules of the scrub, the strip and the taps stand in one document only

- **Where**: spec.md:249-250, 304-305, 368-371; contracts/interaction.md:228-230; data-model.md:61-64.
- **What is wrong**: Not in the spec: a scrub rounds half away from zero; at 0 steps it ends silently; "next" in the
  strip follows the wanted tick. And a double tap on empty space also clears the selection by its first tap, while
  data-model.md says that the selection is unchanged.
- **Correction**: State the four rules.
- **Resolved**: spec.md US3 scenario 4, §Edge Cases, FR-004, FR-005; contract §Rules; data-model.md §State changes.

### F21 — The frame index that falls back, and a flash test that an idle pacer would pass

- **Where**: spec.md:331-332, 496-505; plan.md:201.
- **What is wrong**: "Nothing is drawn at once" is wrong for a running step, which shows its end; only the wanted
  state is not drawn. The flash cases do not say whether the beat runs, and a pacer that never answers would show no
  flash.
- **Correction**: Say "the wanted state", name the longer rest, let the beat run with the frame index, and compare the
  list of frames on which the picture changed.
- **Resolved**: spec.md §Edge Cases, SC-006; plan.md §Fail-closed.

### F22 — Leftovers of earlier drafts

- **Where**: spec.md:315, 498-500, 511-512, 546, 610-611; research.md:5-6; data-model.md:46-47.
- **What is wrong**: An own cut for the marks although `Pickable.coded` is used; "the spec counts three pieces as
  one", which it no longer does; a placeholder for the model folder; one line over 120 characters and two broken
  lines; it is not said that the cue `none` is reported too; and the requirements have no short names.
- **Correction**: Correct them.
- **Resolved**: spec.md §Edge Cases, SC-006, SC-007, §Replay, §Lift candidates; research.md head; data-model.md §Pick
  ids.

### Areas without a finding

- Refusal reasons, their order and cues agree with `PhaseGardenPlay`.
- The scrubs of SC-001 move on all four levels (first ticks 3, 3, 5, 6; last ticks 4, 5, 7, 11), and the ticks of the
  fixture example are right.
- US3 scenarios 1 and 2 hold in a ray test of the model: a raised petal lies before the bead in the first, and the
  bead is the nearest hit in the second.
- Pick counts 81 and 515; strip widths; the rule for the CI group; the rule for a filter that matches no test; the
  form of the `vc-untouched` row.
- Licensing, paid content, privacy, no ads, and device order.

## Notes

- The lead accepted the findings (F1 … F22), the documents were corrected, and on 2026-12-27 the lead evaluated every
  item against the corrected text: 40 of 40 hold.
- Mark items `[x]` only after review of the corrected text. `/speckit-implement` reads the markers and never changes
  them.
- `checklists/requirements.md` has its own life under `/speckit-specify` and `/speckit-clarify`.
