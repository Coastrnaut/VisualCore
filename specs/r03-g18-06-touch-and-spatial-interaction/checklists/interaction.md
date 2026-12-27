# Requirements Quality Checklist: R03-G18-06 — Wavefront Weaver touch and spatial interaction

**Purpose**: unit tests for English for the requirements of R03-G18-06, modelled on R03-G17-06's interaction.md. It
covers completeness, UX clarity, accessibility, depth picking, GLSL ES 3.00 portability, determinism, memory and
performance, drawn-change spacing, shared reuse, licensing and originality, paid content, privacy and no ads, edge
cases, testing and evidence.

**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

Drafted by an independent reader. The lead accepted the findings
(F1 … F24), the documents were corrected, and on 2026-12-27 the lead evaluated every item against the corrected text:
40 of 40 hold.

A checked box is never evidence of a property. Each property is proven by its run-check of plan.md (evidence types:
exact command exit, independent replay proof, final render still with SHA-256, source hash, simulator result bundle,
and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Is one outcome stated for a tap, a drag and a press held longer than a tap on each kind of target (ball,
  dial, fixed source, mark, rock, unmarked bead, empty space)? [Completeness, Spec §FR-002 … 006; research D3; F23]
- [x] CHK002 Is the outcome stated for a key, button or accessibility command that arrives during a carry or a press,
  and does the release after it send nothing? [Gap, Spec §Edge Cases, §FR-008, §Impossible states; F1]
- [x] CHK003 Is every event that ends a carry listed once, and does the contract detect each of them (changed play,
  changed view size, another level, second finger, cancel)? [Conflict, Spec §Edge Cases; contract §Controller; F2]
- [x] CHK004 Does the keyboard table say, besides each key's action, where cycling starts, what is announced, and what a
  key answers on a fixed control or an ended play? [Completeness, Spec §FR-008; research D10; F11]
- [x] CHK005 Does the refusal table hold all 10 values of `ActionRejected.Reason`, with `levelEnded` split into solved
  and impossible and `blockedCell` into taken and edge? [Completeness, Spec §Replay "Refusal table"]
- [x] CHK006 Are the texts after an accepted move, turn, undo, redo, restart and check given for each judgement?
  [Completeness, Spec §Replay "After an accepted action"]
- [x] CHK007 Are the five settings given with type, range, default and the refusal code `r3-g18.input`, apart from the
  fixed values? [Completeness, Spec §Input schema]
- [x] CHK008 Is it stated what the input view holds between the choice of a new level and its first picture? [Gap, Spec
  §Edge Cases "Next level"; contract §What the caller does; F5]

## Clarity

- [x] CHK009 Is the direction chosen by a drag defined by one rule with a threshold, a shortest step and a tie rule?
  [Clarity, Spec §FR-003; research D5]
- [x] CHK010 Is it unambiguous when a dial drag reads the ring and when screen x, and that this is decided once?
  [Ambiguity, Spec §FR-004; research D4; F15]
- [x] CHK011 Are "within its limits" for yaw, pitch and distance, and "a tap", given as numbers? [Ambiguity, Spec
  §FR-005, §FR-006, SC-004; F23]
- [x] CHK012 Is every reading fixed word for word, with the joiner of its parts and the first number counted from?
  [Clarity, Spec §FR-005; contract §Texts; F13]
- [x] CHK013 Do User Story 3 and FR-005 agree on whether a forbidden cell reads its arrivals? [Conflict, Spec US3,
  §FR-005; F13]
- [x] CHK014 Is the answer of a fixed source on an ended play decided, given that User Story 2 and User Story 5 both
  apply? [Conflict, Spec US2 AS4, US5 AS4, §FR-006; F12]

## Accessibility

- [x] CHK015 Is parity of keyboard and assistive technology with touch stated over intents that exist in all three?
  [Measurability, Spec SC-003; F8]
- [x] CHK016 Is the number of elements consistent between spec and data model, where "Reset view" is an action of the
  container and not an element? [Consistency, Spec §FR-009; data-model.md §Accessibility elements; F17]
- [x] CHK017 Is it stated what happens to the element of an object outside the view, and how it is reached then? [Edge
  Case, Spec §FR-009; F18]
- [x] CHK018 Are the answers to activate, to an adjustment and to a named move stated for an element that is not
  selected? [Gap, Spec §FR-009; F11]
- [x] CHK019 Is the written fallback for targets below 44 points complete, with measured shares per window and the gate
  that draws the step buttons? [Completeness, Spec §Hit targets]
- [x] CHK020 Is colour excluded as the only carrier of state, selection and direction? [Completeness, Spec §FR-005,
  §FR-007]

## Depth picking

- [x] CHK021 Does every pickable piece have an id, a shape and a rule for the near miss, with shells and bed excluded?
  [Completeness, Spec §FR-002; contract §Picking]
- [x] CHK022 Is it stated which snapshot a touch-down picks on, and at which state its steps and ring are measured,
  while a drawn change waits for its 10 frames? [Gap, Spec §FR-002, §FR-010; F3]
- [x] CHK023 Does SC-002 name the window, camera, state and touch radius of its 64-point lattice? [Measurability, Spec
  SC-002; F14]
- [x] CHK024 Do all documents give the same largest number of pickables and of projections? [Consistency, Spec
  §Non-functional guardrails; plan §Constitution Check; research D6; F19]
- [x] CHK025 Are the fail-closed cases (failed codes, refused query, short direction, snapshot of another level) listed
  with one result each? [Coverage, plan §Fail-closed paths]

## Highlight and GLSL ES 3.00 portability

- [x] CHK026 Is the highlight limited to GLSL ES 3.00 without extensions, with a limit of 32 uniform vectors and a
  planned count per variant (15 and 28)? [Measurability, Spec §Non-functional guardrails "Portability"; research D7]
- [x] CHK027 Can every lit role meet SC-007 as written, the grey roles and the woven ring included? [Conflict, Spec
  SC-007; research D7; F6]
- [x] CHK028 Is the byte-equal picture conditioned on the camera as well as on "nothing selected"? [Clarity, Spec
  §FR-007, SC-007; F16]
- [x] CHK029 Is the same camera required for the flat fallback, also when the fallback starts after an orbit?
  [Completeness, Spec §FR-006; plan §Summary, §Context lifecycle; F4]

## Drawn-change spacing, determinism, memory and performance

- [x] CHK030 Is the 10-frame rule tied to a frame rate, and does it cover a new level, a replay, a hint and the
  highlight? [Measurability, Spec §FR-010, §Assumptions; plan O2; research D8]
- [x] CHK031 Do spec, plan, data model and shared contract agree on a repeated and on a lower frame number?
  [Consistency, Spec §FR-010; plan O1; contracts/shared.md L1]
- [x] CHK032 Are clock, random source and device state excluded, with time only from event timestamps, ticks and frame
  numbers? [Completeness, Spec §Non-functional guardrails "Determinism"]
- [x] CHK033 Are memory and work per event bounded by numbers with one stated way of proof, and is latency left to
  devices after ImplementationLock-100? [Consistency, Spec §Non-functional guardrails; data-model.md §Memory; F19]

## Shared reuse, originality, paid content, privacy

- [x] CHK034 Does the spec name each lift with all its callers, and every new or changed file of the plan?
  [Consistency, Spec §Lift candidates, §Proposed files; plan §Project Structure; F24]
- [x] CHK035 Are the conditions for rejection as a duplicate, own code only, untouched entitlement, no advertising and
  no recorded input stated? [Completeness, Spec §Rejection as a duplicate, §Non-functional guardrails]

## Testing and evidence

- [x] CHK036 Does the fixture list reach both ways of reading a dial, the ring twist and screen x? [Coverage, Spec
  SC-001; research D4, D9; F7]
- [x] CHK037 Do the camera, interrupted and opposite-view transcripts have levels and a count, so that the digest over
  all transcripts is fixed? [Measurability, Spec SC-001, SC-004; research D9; F10]
- [x] CHK038 Is a level named for each refusal case, on which that case can be made? [Measurability, Spec SC-005; F9]
- [x] CHK039 Is each requirement tied to a success criterion and each criterion to a run-check? [Traceability, Spec
  §Traceability; plan §Run-checks; F22]
- [x] CHK040 Are the nine stills defined by level, part and step, and are the evidence types named, with simulator
  results kept apart from device results? [Measurability, Spec SC-008, §Exit gates; F20]

## Findings

Ranked by importance. Line numbers are those of the committed documents of 2026-12-27. "Resolved" names where the
amended documents carry the correction.

Compared with the sibling gate R03-G17-06: its F1, F4, F5, F7 … F15, F17 … F20 exist here in some form. Its F2 (new
level and lower frame number), F3 (frames without a rate), F6 (a lift the spec does not name) and F16 (lift tests
missing in the quickstart) do not.

### F1 — A key pressed during a carry still lets the release send the step

- **Where**: spec.md:258-286 (§Edge Cases), spec.md:347; data-model.md:98; contracts/shared.md:169-170;
  contracts/interaction.md:407-412.
- **What is wrong**: no document says what a command does during a carry. `CarryGesture` keeps its own hover and gives
  `.drop` at release (`CarryGesture.swift:314-321`), whatever the controller forgot. The player presses ⌘Z with the
  finger down, lifts, and loses a step; after a check that solved the level the release sends a refused step. Reset
  view is worse: `resetView()` keeps the touch, so the camera moves under a carry, against the invariant of
  data-model.md:61. A finger resting on a source would also still give its tap and replace a selection made by key.
- **Correction**: every command calls `CarrySession.forget()` first, which makes the touch inert (`makeInert()`) and
  suppressed. No new shared declaration is needed; its text now names this use, and its tests cover it.
- **Resolved**: spec.md §Edge Cases, FR-008, SC-001, §Impossible states; plan.md §Architecture, §Fail-closed paths, P9;
  research D3, D9; data-model.md §State transitions; both contracts; quickstart.md.

### F2 — A changed play and a resized view do not end the carry

- **Where**: spec.md:279-282 against contracts/interaction.md:264, 279-280; contracts/shared.md:138.
- **What is wrong**: the spec promises that a gesture ends when the play or the view size changes under it. The contract
  checks only whether snapshot and play belong to the level, so a replay or a hint that acts during a carry does not
  end it. For a resize the shared view reframes only without a finger down (`SceneInteractionView.swift:511`), and
  nothing cancels the gesture. The steps were measured for the old size, so the drag may name another direction.
- **Correction**: the controller keeps the play and the view size of the touch-down and calls `forget()` when they
  differ. The spec no longer says that the camera is framed again during the gesture.
- **Resolved**: spec.md §Edge Cases; plan.md §Architecture, §Fail-closed paths; data-model.md; contract §Controller.

### F3 — "Touch-down snapshot" does not say drawn snapshot

- **Where**: spec.md:296-297 (FR-002); contracts/interaction.md:80, 97-100, 570.
- **What is wrong**: a drawn change may wait up to 9 frames. Only the plan (line 158) says that picking uses the drawn
  snapshot. The spec can be met with the play's snapshot, and then a finger meets a source that is not drawn there. The
  contract also gives `twist` and `candidates` a `state` without saying which; with the play's state the steps would be
  measured from another cell than the touched one.
- **Correction**: pick, steps and ring use the drawn snapshot and its state; previews, actions and texts use the play.
- **Resolved**: spec.md FR-002, §Impossible states; plan.md §Architecture; research D5; data-model.md §WeaveDrawnStep;
  contract §Picking rules, caller item 3.

### F4 — The flat fallback ignores the camera

- **Where**: plan.md:26-27; research.md:206; spec.md:283, 326-327.
- **What is wrong**: the plan says the camera needs no change. `WavefrontWeaverGeometryDrawing.swift:156` always draws
  the authored view, and the setter's own text says so (`WavefrontWeaverLitDrawing.swift:91`). After a lit failure an
  orbit moves the picking and not the picture, against FR-006.
- **Correction**: the flat drawing gets an optional camera, nil as before. The lit drawing passes it when the fallback
  is made and on every change.
- **Resolved**: spec.md FR-006, §Edge Cases, §Proposed files; plan.md §Summary, §Project Structure, §Context lifecycle;
  research D7; contract §iOS drawing; quickstart.md.

### F5 — A new level may reach the input before its picture

- **Where**: contracts/interaction.md:552-554, 570-571; research.md:219-220.
- **What is wrong**: `replace(_:at:)` may answer false for up to 9 frames. The caller list does not say what the input
  view gets meanwhile. Given the new level with the old drawn snapshot, the new controller would frame its orbit by the
  old scene and keep that frame.
- **Correction**: level, snapshot and play go to the input view in the frame in which `replace` answers true.
- **Resolved**: spec.md §Edge Cases "Next level"; plan.md §Fail-closed paths, §Risks; research D8; contract, caller
  item 4.

### F6 — Two groups of roles cannot meet SC-007

- **Where**: spec.md:437-441; research.md:194-204.
- **What is wrong**: (a) The hue must stay within 15° of the role. Research D7 says that grey roles have no hue to
  compare, the spec does not. By a small model over 4,000 directions the block of source 2 turns by up to 20° at the
  default gain. (b) Research D7 says the woven ring meets the rise "only just". Between its top and its white sides lies
  a band (encoded luminance 0.93 … 0.99) where neither luminance nor saturation rises by 0.05: 16 % of the directions
  that face the viewer.
- **Correction**: judge the mean per role (0.10 predicted for the woven ring, at least 0.12 elsewhere); compare hues
  only from an encoded saturation of 0.10 on, and hold grey roles at or below it.
- **Resolved**: spec.md SC-007; plan.md P6; research D7; quickstart.md.

### F7 — No transcript reaches the ring twist

- **Where**: spec.md:314-316, 411-420; research.md:225-226.
- **What is wrong**: all fixtures use the 390 × 844 view, where no ring reaches 22 points. So every dial transcript
  reads screen x, and half of FR-004 has no proof. A wrong sense of the arc would pass.
- **Correction**: two sweeps of ww-001 on the 1024 × 768 view, where its ring reaches about 38 points.
- **Resolved**: spec.md SC-001; research D4, D9; quickstart.md.

### F8 — "The 16 intents" are 8

- **Where**: spec.md:426-427 (SC-003).
- **What is wrong**: four of the 16 gestures are drags that return and send nothing, and four are long drags with the
  intent of the first. A key has no counterpart for either.
- **Correction**: the 8 different intents: one step and a different step per control.
- **Resolved**: spec.md SC-003; quickstart.md.

### F9 — The refusals name no level

- **Where**: spec.md:430-431; research.md:226-227, 236.
- **What is wrong**: not every level can give every refusal, and "the test level of R03-G18-01" is not named; four of
  its test levels are marked impossible. `blockedCell` has two texts but one transcript.
- **Correction**: 13 named cases, checked against the stored levels: ww-001, ww-021, ww-062 and `r03-g18-cx-parity`.
- **Resolved**: spec.md SC-005, §Assumptions; research D9; quickstart.md.

### F10 — Camera, interrupted and opposite-view gestures have no count

- **Where**: spec.md:428-429 (SC-004); research.md:225-232.
- **What is wrong**: "camera transcripts" have neither level nor number. Second finger, cancel and a turned camera are
  edge cases without a fixture. The pinned digest runs over the file, so the set must be fixed.
- **Correction**: 6 camera, 3 interrupted and 1 opposite transcript; 41 in all.
- **Resolved**: spec.md SC-001, SC-004; research D9; quickstart.md.

### F11 — What keys and activate announce is not required

- **Where**: spec.md:337-351 (FR-008), 352-359 (FR-009).
- **What is wrong**: only a tap reads. That Tab or C announces what it selected, that activate reads, that an adjustment
  selects its source first, and what a key answers on an anchored source, a locked dial or an ended play stands in
  research D10 or nowhere. By ear alone the keys would be of no use.
- **Correction**: the answers of D10 become part of FR-008 and FR-009; the order for turn keys is added.
- **Resolved**: spec.md FR-008, FR-009; research D10; contract §Input map.

### F12 — A fixed source on an ended play has two answers

- **Where**: spec.md:180-181, 253-254, 326; data-model.md:99, 104.
- **What is wrong**: User Story 2 and FR-006 want the lock cue, User Story 5 the ended text. The shared flow and the
  rules ask for the end first.
- **Correction**: the ended text, once per gesture, no lock cue.
- **Resolved**: spec.md US5 AS4, FR-006; research D3; data-model.md; contract, event table.

### F13 — Readings: arrivals of forbidden cells, joiner, first number

- **Where**: spec.md:187, 318-323; contracts/interaction.md:389-390, 423-426.
- **What is wrong**: User Story 3 promises "what arrives there" for a forbidden cell too, FR-005 and the contract leave
  it out, while `WavefrontWeaverField.describe` gives it. No text says how arrivals are joined or that numbers start at
  0.
- **Correction**: arrivals for both kinds of mark, parts joined by ", ", numbers and cells from 0 as in the Core.
- **Resolved**: spec.md FR-005; research D10; contract §Texts.

### F14 — SC-002 names no view

- **Where**: spec.md:422-424.
- **What is wrong**: the lattice depends on window, camera, state and touch radius. An exact ray test alone would also
  differ from the picker at every near miss.
- **Resolved**: spec.md SC-002.

### F15 — Ring or screen x: small rings and later moves

- **Where**: spec.md:314-316; research.md:107-108.
- **What is wrong**: FR-004 names only a start near the centre. The case of a ring that is too small is "settled" in the
  research and never entered the spec. When the choice is made, and what a move through the centre does, is open.
- **Resolved**: spec.md FR-004; research D4; contract §Picking rules.

### F16 — Byte equality needs the camera in its condition

- **Where**: spec.md:334-335, 440-441.
- **What is wrong**: after an orbit the picture differs although nothing is selected. Even at the authored view the
  controller's camera has other near and far planes than the one of the stored stills, and another distance in portrait.
- **Resolved**: spec.md FR-007, SC-007; research D7; quickstart.md.

### F17 — "Reset view" is not an element

- **Where**: spec.md:352-353; data-model.md:82-84.
- **What is wrong**: the shared code offers it as a custom action of the container (`SceneAccessibility.swift:53`). A
  test that counts elements would expect one too many.
- **Resolved**: spec.md FR-009; data-model.md §Accessibility elements.

### F18 — Objects outside the view

- **Where**: spec.md:267-268, 358-359, 471.
- **What is wrong**: the fallback list says that VoiceOver reaches every control, while an off-screen part is hidden.
- **Resolved**: spec.md FR-009; data-model.md §Accessibility elements.

### F19 — Three numbers for one bound

- **Where**: spec.md:485-490; plan.md:53, 69; data-model.md:116-120; research.md:145.
- **What is wrong**: the spec counts 16 rocks and 64 beads as pickables, the plan 26 in all. The spec allows 6
  projections per move, the design makes 7 once and none later. The spec wants memory "to be measured", the data model
  says it is not.
- **Resolved**: spec.md §Non-functional guardrails; plan.md §Technical Context; research D6; contract §Picking rules.

### F20 — The stills do not say what is selected

- **Where**: spec.md:442-444.
- **What is wrong**: ww-081 has three sources, two of them anchored. Without names the stills cannot be repeated.
- **Resolved**: spec.md SC-008; quickstart.md.

### F21 — Ruling O3 is missing from the hand-over

- **Where**: plan.md:320 against 334-335.
- **What is wrong**: O3 says the hand-over names the new play for "restart"; the row does not. The shared ended text
  also names undo, which the rules refuse after the end.
- **Resolved**: plan.md §Risks handed to later gates; spec.md §Assumptions. The ruling itself stands.

### F22 — FR-009 and FR-011 have no success criterion

- **Where**: spec.md:352-370, 407-444.
- **What is wrong**: elements, frames and the hand-over of beat and Reduce settings are required but not measured.
- **Resolved**: spec.md SC-003, SC-006, new §Traceability; quickstart.md.

### F23 — Limits and tap without numbers

- **Where**: spec.md:318, 324-326, 428.
- **Resolved**: spec.md FR-005 (0.3 s, 10 points; a longer press does nothing), FR-006 (`SphereFraming`).

### F24 — File and caller lists are behind the plan

- **Where**: spec.md:573, 600-610; plan.md:136-137; quickstart.md:14-21.
- **What is wrong**: the frame driver and the reach tests are missing in the spec, Photon Orchard is missing as a caller
  of L1, and the quickstart leaves out the pin suites of row 23.
- **Resolved**: spec.md §Lift candidates, §Proposed files; plan.md §Project Structure; quickstart.md §Host.

### Areas without a finding

- Refusal table and rule facts: the 10 reasons, their cues and order, costs, wrap and the texts agree with
  `WavefrontWeaverPlay`.
- Fixture facts: the start cells, phases, rocks, budgets and the legality of every step of SC-001 and SC-005 agree with
  the stored curriculum; at most 16 pickables and 11 elements.
- The pacer: first state, repeated and lower frame number, new level and frame rate agree in all documents.
- The Spires adoption: the order in one event is the one of today's `handle`; the digest covers outputs only.
- Licensing, paid content, privacy, no ads, and device order.
