# Requirements Quality Checklist: R03-G17-06 — Photon Orchard touch and spatial interaction

**Purpose**: unit tests for English for the requirements of R03-G17-06, modelled on R03-G16-06's interaction.md. It
covers completeness, UX clarity, accessibility, depth picking, GLSL ES 3.00 portability, determinism, memory and
performance, drawn-change spacing, shared reuse, licensing and originality, paid content, privacy and no ads, edge
cases, testing and evidence.

**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

Drafted by an independent reader. An item that names a finding (F1 … F20) failed on the text as first planned. The
lead accepted all findings, the documents were corrected, and the lead then evaluated every item against the corrected
text on 2026-12-27: 40 of 40 hold.

A checked box is never evidence of a property. Each property is proven by its run-check of plan.md (evidence types:
exact command exit, independent replay proof, final render still with SHA-256, source hash, simulator result bundle,
and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Is one outcome stated for a tap and for a drag on each kind of target (turnable prism, pinned prism, fruit,
  lantern, leaf, blocker, ground, empty space)? [Completeness, Spec §FR-002 … 006, §Edge Cases; data-model.md §State
  transitions]
- [x] CHK002 Is the outcome stated for a key, button or accessibility command that arrives while a sweep is running,
  and does it agree with "no action from a sweep whose pending count was 0 at release"? [Gap, Spec §FR-003, §FR-007,
  §Impossible states; F1]
- [x] CHK003 Does the keyboard map name every key, the cycling order, wrapping, the start without a selection, and what
  is announced after a selection by key? [Completeness, Spec §FR-007; F8]
- [x] CHK004 Does the refusal table hold all 8 values of `ActionRejected.Reason`, with levelEnded split into solved and
  impossible, each with one cue and one text? [Completeness, Spec §Replay "Invalid actions", §FR-009]
- [x] CHK005 Are the texts after an accepted turn, undo, redo, restart and commit given for each judgement (solved,
  dark, bruised, lost, impossible)? [Completeness, Spec §Replay "After an accepted action"]
- [x] CHK006 Are the three settings given with type, range, default and the refusal code `r3-g17.input`, apart from the
  fixed values? [Completeness, Spec §Input schema]

## Clarity

- [x] CHK007 Is "+1" defined by an axis, a centre, a radius and a sense, for the authored view and for a view from the
  opposite side? [Clarity, Spec Q1, §FR-003; research D1]
- [x] CHK008 Is it unambiguous whether "within 8 points of its centre" is judged once at touch-down or on every move of
  a sweep? [Ambiguity, Spec §FR-003, §Edge Cases; F18]
- [x] CHK009 Are the drag start (10 points), half a step (12 points at the default) and the clamp ±1 quantified?
  [Measurability, Spec §Input schema; plan §Numeric stability]
- [x] CHK010 Are "within limits" and "within its limits" for yaw, pitch and distance given as numbers or as a named
  source? [Ambiguity, Spec US3, §FR-005, SC-003; F19]
- [x] CHK011 Is every reading fixed word for word, including how several arriving hues are joined? [Clarity, Spec
  §Readings; F17]
- [x] CHK012 Is the answer of a pinned prism on an ended level decided, given that User Story 2 and User Story 5 both
  apply? [Conflict, Spec US2 AS1, US5 AS4; F7]

## Accessibility

- [x] CHK013 Is parity of keyboard, buttons and assistive technology with touch stated as the same actions and the same
  move costs, with a count? [Measurability, Spec §FR-010, SC-004]
- [x] CHK014 Is the number of elements consistent between spec, data model and the shared input view, where "Reset view"
  is an action of the container and not an element? [Consistency, Spec §FR-008; data-model.md §Elements; F13]
- [x] CHK015 Is it stated what the element of an object outside the view does after an orbit or a zoom? [Edge Case,
  Spec §FR-008; F14]
- [x] CHK016 Is the answer to VoiceOver's activate gesture stated for each element? [Gap, Spec §FR-008; F8]
- [x] CHK017 Is the written fallback for targets below 44 points complete, with measured shares per window and the gate
  that draws each part of it? [Completeness, Spec §Hit targets; Q3]
- [x] CHK018 Is colour excluded as the only carrier of direction, hue, fruit state, beam end and selection?
  [Completeness, Spec §FR-004, §Readings; plan O1]

## Depth picking

- [x] CHK019 Does every pickable piece have an id, a shape and a rule for the 22-point reach, with beams and crowns
  excluded? [Completeness, Spec §FR-002; data-model.md §Controls, picks and ids]
- [x] CHK020 Do the ground rules (in the list only with the eye below y 0.10, read as empty space) agree in spec, plan
  A2, research D2 and contract? [Consistency, Spec §Edge Cases "Ground"]
- [x] CHK021 Is it stated which snapshot a touch-down picks on while a drawn change waits for its 10 frames? [Gap, Spec
  §FR-002, §FR-011, §Impossible states; F5]
- [x] CHK022 Does SC-002 name the window, camera and touch radius of its 64-point lattice? [Measurability, Spec SC-002;
  F11]
- [x] CHK023 Do all documents give the same largest number of pickables? [Consistency, Spec §Non-functional guardrails;
  plan §Technical Context; F15]
- [x] CHK024 Are the fail-closed cases (failed codes, uncut foliage, refused query, snapshot of another level) listed
  with one result each? [Coverage, Spec §Edge Cases; plan §Fail-closed paths]

## Highlight and GLSL ES 3.00 portability

- [x] CHK025 Is the highlight limited to GLSL ES 3.00 without extensions, with a uniform budget (at most 32 vectors) and
  a planned count per variant? [Measurability, Spec §Non-functional guardrails "Portability"; research D5]
- [x] CHK026 Does SC-007 state the known exception of the ripe crystal, and does the exception list cover the fruit glow
  range of the levels and both gains? [Conflict, Spec SC-007, §FR-006; plan O1; research D5; F4]
- [x] CHK027 Is the bit-identical picture conditioned on the camera as well as on "no selection"? [Clarity, Spec
  §FR-005, §FR-006; F20]
- [x] CHK028 Is the drawing's camera required for the flat fallback too, whenever the fallback is made? [Completeness,
  Spec §FR-005; plan §Where the drawing changes, O2; F12]
- [x] CHK029 Are the blending order of translucent bodies and its renewal after an orbit required and measurable?
  [Measurability, Spec §FR-005, SC-003; research D3, D4]

## Drawn-change spacing, determinism, memory and performance

- [x] CHK030 Is the 10-frame rule tied to a frame rate, so that "at most three flashes" also holds per second?
  [Measurability, Spec §FR-011, §Drawn-change spacing, §Assumptions; F3]
- [x] CHK031 Does the use of the pacer agree with the documents of R03-G18-06 on a new level and on a frame index that
  goes back? [Conflict, Spec §Edge Cases "Next level"; plan §Fail-closed paths; F2]
- [x] CHK032 Are clock, random source and device state excluded, with time only from event timestamps, ticks and frame
  indices? [Completeness, Spec §Non-functional guardrails "Determinism"]
- [x] CHK033 Are memory and work per event bounded by numbers, and latency left to devices after ImplementationLock-100?
  [Measurability, Spec §Non-functional guardrails; plan §Memory budget]

## Shared reuse, originality, paid content, privacy

- [x] CHK034 Does the spec name every lift of this gate, including the one added by ruling O3? [Conflict, Spec Q5, §Lift
  candidates, §Proposed files; F6]
- [x] CHK035 Are the conditions for rejection as a duplicate, own code only, untouched entitlement, no advertising and
  no recorded input stated? [Completeness, Spec §Rejection as a duplicate, §Non-functional guardrails]

## Testing and evidence

- [x] CHK036 Does every success criterion give a count, named levels and a fixture kind? [Measurability, Spec SC-001 …
  008; research D8; F10]
- [x] CHK037 Can each refusal case be made on the level its fixture names? [Consistency, Spec SC-005; research D8; F9]
- [x] CHK038 Is each success criterion tied to a run-check, and does quickstart.md run the same tests? [Traceability,
  plan §Run-checks; quickstart.md §Host; F16]
- [x] CHK039 Is it stated which steps wait for `DrawnStatePacer`, and that the gate cannot be recorded without it?
  [Dependency, plan §Order of work]
- [x] CHK040 Are the evidence types named, simulator results kept apart from device results, and ticked boxes excluded
  as evidence? [Completeness, Spec §Exit gates, §Canonical overrides "Device-only items"]

## Findings

Ranked by importance. Line numbers are those of the documents as first planned on 2026-12-27, before the amendment.
The lead accepted all 20 findings on 2026-12-27; "Resolved" names where the amended documents carry the correction.

### F1 — A key pressed during a sweep still lets the release turn the prism

- **Where**: spec.md:368 (FR-007), spec.md:602 (first impossible state); data-model.md:39.
- **What is wrong**: no document says what a command does during a sweep, and the shared flow gives a bad answer.
  `TwistControlGesture` keeps its own travel. When the controller drops the pending turn (as Color Vaults does for
  undo, restart and check), the preview ends, but a release without another move still gives `.commit`. The player
  presses ⌘Z, sees no preview, lifts the finger and loses a move. The same happens after a check that solved the
  level: the release sends a turn that is refused. data-model.md:39 does not list commands as a reset at all.
- **Replacement**: add to §Edge Cases, after "Touch cancelled by the system":
  "- **A command during a sweep.** A key, button or accessibility command ends the sweep first: the pending turn is
  discarded, and the rest of that touch turns nothing and does not orbit (`TwistControlGesture.makeInert()`). Then the
  command runs. Reset view is no exception."
  data-model.md:39, last cell: "release, second finger, cancel, any command, another selection".
  research.md:195, `kind`: add "interrupted", with one transcript: sweep to +1 on po-001, undo, release; no turn is
  sent.
- **Resolved**: spec.md §Edge Cases, FR-007, §Impossible states; plan.md §Commands during a touch; data-model.md;
  research D8; contract.

### F2 — The two gates disagree on what the pacer does at a new level

- **Where**: spec.md:323 and 608, plan.md:218, contracts/interaction.md:98-109.
- **What is wrong** (compared with the spec of R03-G18-06 and with its plan and contracts, which appeared in the working
  tree on 2026-12-27 during this review and were not committed yet):
  - spec.md:323 lets the spacing start afresh on the next level. FR-R03G1806-010 counts a new level among the changes
    that are spaced, and that gate's data model keeps the pacer over a level change. FR-011 here says "whatever causes
    them".
  - `OrchardDrawnState` holds no level, so two levels with equal directions and no selection compare equal: the pacer
    would see no change. The state of Wavefront Weaver holds the level.
  - plan.md:218 says a smaller frame index "starts afresh". The shared contract restarts only the count: the drawn state
    stays. Read as "draw at once", the plan would allow two changes one frame apart.
- **Replacement**:
  - spec.md:323: "- **Next level.** The selection and the pending turn start afresh. The spacing goes on: the first
    picture of the new level is a drawn change like any other, and the caller keeps its pacer."
  - spec.md:608: remove "on one level".
  - contracts/interaction.md:101: add to `OrchardDrawnState` "/// The level's fingerprint." and "public let
    levelFingerprint: String", also as the first parameter of `init`.
  - plan.md:218: "| pacer given a smaller frame index | the drawn state stays; the 10 frames count afresh from that
    index (contract of R03-G18-06) |"
- **Resolved**: spec.md §Edge Cases, FR-011, SC-008; plan.md §Fail-closed paths; research D6; data-model.md; both
  contracts.

### F3 — Ten frames are not a time

- **Where**: spec.md:392 (FR-011), spec.md:503-511, spec.md:689-690.
- **What is wrong**: the flash limit protects against flashes per second. "10 frames" equals 6 changes a second only at
  60 frames per second; at 120 it allows 12 changes, 6 flashes. §Assumptions has the index rise by 1 per drawn frame
  and names no rate. R03-G18-06 states the condition (its §Assumptions); this gate does not.
- **Replacement**: spec.md:689-690: "The caller supplies ticks that rise by at least 1 per applied action, and a frame
  index that counts frames at 60 per second. At 60 or fewer drawn frames per second it rises by 1 per drawn frame; a
  faster display scales it. That belongs to the presenter of R03-G17-10."
  Add to **Handed on** (spec.md:683): "the frame index at 60 per second".
- **Resolved**: spec.md FR-011, §Drawn-change spacing, §Assumptions, Handed on; research D6; contract, caller item 2.

### F4 — The ripe crystal misses SC-007, and the exception list is too short

- **Where**: spec.md:466-467 (SC-007), plan.md:233, plan.md:374-376 (O1), research.md:145-151.
- **What is wrong**: SC-007 says a ripe crystal changes its saturation by at least 0.05. The model of research D5 finds
  samples below that. Ruling O1 accepts them but was never written into the spec. O1 pins hues 3, 4 and 5, while D5's
  own table lists hues 2 … 6 at glow 0.8 and gain 1.0. The curriculum uses fruit glow 0.80 … 1.18, so that row is
  real: 8 levels hold a fruit of hue 2 or 6 with a glow below 0.95 (po-003, 022, 026, 052, 064, 067, 074 and 088).
- **Replacement**:
  - spec.md:466-467: "raises the mean encoded luminance of the selected object by at least 0.05; a ripe crystal near
    white is judged by its mean saturation instead (at least 0.05). Known exception (plan ruling O1): a ripe crystal of
    hue 2 … 6 may stay below both. For it the badge above the crystal rises by at least 0.05, and its reading is
    announced;"
  - plan.md:374-375: "Samples are judged as Color Vaults does. The exceptions are pinned by hue, gain (0.5 and 1.0) and
    fruit glow (0.8, 1.0 and 1.2): hues 2 … 6."
  - plan.md:233: "a selected ripe crystal of hue 2 … 6 looks unselected".
- **Resolved**: spec.md SC-007; plan.md pre-mortem 3, O1; research D5.

### F5 — A touch may pick on a picture that is not drawn yet

- **Where**: spec.md:336-337 (FR-002), spec.md:606; contracts/interaction.md:223-225 and 497-502.
- **What is wrong**: a drawn change may wait up to 9 frames. The documents forbid a pick with another camera than the
  drawn one but say nothing about another setting. A caller that passes the play's snapshot lets the finger meet a
  prism pointer the player does not see yet. The plan of R03-G18-06 states the rule: "Picking uses the snapshot that
  is drawn."
- **Replacement**: spec.md:336-337: "A touch-down MUST pick at most one object through the shared scene picker on the
  snapshot and camera that are drawn at that moment; the nearest solid object in depth wins."
  spec.md:606: "… or a pick made with another camera or another snapshot than the drawn ones."
  contracts/interaction.md, after item 3 of the caller's list: "4. passes the drawn snapshot (the paced one) to
  `handle` and to the input view; actions, readings and texts use the play;" and renumber.
- **Resolved**: spec.md FR-002, §Impossible states; plan.md pre-mortem 10; research D2; contract, caller item 4.

### F6 — The spec still says two lifts, the plan makes three

- **Where**: spec.md:133 (Q5), spec.md:615-619, spec.md:650-651, plan.md:123-124.
- **What is wrong**: ruling O3 adds L4 (`Pickable.coded`, `Mesh.mergedOrFirst`). Q5, the lift table and the proposed
  files know only L2 and L3. plan.md:123 speaks of "the two VisualCore test files"; there are three, and
  `Mesh+MergedOrFirst.swift` is also missing from the spec.
- **Replacement**:
  - under Q5: "Amended 2026-12-27 (plan ruling O3): L4, the coded pieces of a merged part and the blocker mesh, is
    lifted too; Color Vaults adopts it in the same commit."
  - lift table: "| L4 coded pieces of a merged part; one mesh of several that only block | `ColorVaultsPicking.pieces`,
    `blockerMesh` | Color Vaults; Photon Orchard |"
  - spec.md:650: "`Pickable+Slices.swift` (L2, L4), `Mesh+MergedOrFirst.swift` (L4), `TwistInputSettings.swift` (L3)."
  - plan.md:123-124: "The probe, the two pacing files, `PhotonOrchardGeometryDrawing.swift` and the three VisualCore
    test files are not in the spec's list of proposed files."
- **Resolved**: spec.md Q5, §Lift candidates, §Proposed files; plan.md §Files.

### F7 — A pinned prism on an ended level has two answers

- **Where**: spec.md:291 (US5 AS4), data-model.md:50 and 58.
- **What is wrong**: US5 AS4 says "a prism is swept" and gives the level-ended text. US2 gives "Prism k is pinned".
  FR-009 wants "the same cue and text" as the rules' refusal, and the rules check levelEnded first. The shared flow
  answers "blocked" for a fixed control whether or not the level ended.
- **Replacement**: spec.md:291: "**Given** a level that ended, **When** a turnable prism is swept, **Then** nothing is
  pending and the level-ended text is announced once per gesture. A pinned prism answers as in User Story 2 also on an
  ended level, for a drag, a key and an adjustment."
- **Resolved**: spec.md US5 AS4, FR-009; data-model.md §State transitions; research D9.

### F8 — Selection by key and VoiceOver activate have no stated answer

- **Where**: spec.md:368-374 (FR-007), spec.md:375-384 (FR-008), contracts/interaction.md:258-264.
- **What is wrong**: only a tap "selects and announces" (FR-004). No text says that Tab, F or L announces what it
  selected; without it a player cannot use the keys by ear. The activate action is not mentioned. That an adjustment
  selects its prism stands only in research D9.
- **Replacement**: FR-007, new last bullet: "A command that selects announces the reading of the selected object, as a
  tap does."
  FR-008, new bullet: "Activate selects the object and announces its reading. An adjustment selects its prism first."
- **Resolved**: spec.md FR-007, FR-008; research D9; contract, `command` and `accessibility`.

### F9 — The pinnedPrism refusal has no level it can happen on

- **Where**: research.md:207; spec.md:458-460, 695-696.
- **What is wrong**: D8 plays the refusals "on po-001 and on the impossible fixture". po-001 has no pinned prism. The
  impossible fixture is not named; of the five in the R03-G17-01 tests only two hold a pinned prism.
- **Replacement**: research.md:207: "| refusal | po-001 for seven reasons (levelEnded after a solving commit); po-081
  prism 0 for pinnedPrism, as a raw rule action; `r03-g17-cx-twin`, rebuilt, for levelEnded on an impossible play | 9 |"
  spec.md:695: name the fixture `r03-g17-cx-twin`.
- **Resolved**: spec.md SC-005, §Assumptions; research D8.

### F10 — Camera, tap and interrupted gestures have no count and no fixture

- **Where**: spec.md:451-453 (SC-003), research.md:195-207.
- **What is wrong**: SC-003 says "camera transcripts" without levels or number. The fixture kinds hold no camera, tap,
  second-finger, cancel or opposite-view transcript. The plan's pre-mortem row 6 relies on "a transcript from the
  opposite side" that no table lists. SC-006 pins a digest "over all transcripts", so the set must be fixed.
- **Replacement**: SC-003: "Six of six camera transcripts on po-001 and po-081 (orbit past both pitch limits, pinch past
  both distance limits, double tap on empty space) keep yaw, pitch and distance within the limits for every event; …"
  research.md, table of D8, new rows: "| camera | po-001 and po-081: orbit, pinch, double tap | 6 |"; "| interrupted |
  po-001 0: second finger, system cancel, a command (F1) | 3 |"; "| opposite | po-001 0: +1 after an orbit by π | 1 |".
  Taps stay in the picking tests of SC-002; say so under the table.
- **Resolved**: spec.md SC-001, SC-003, SC-006; research D8 (38 transcripts); quickstart.md.

### F11 — SC-002 names no window

- **Where**: spec.md:446-450.
- **What is wrong**: the lattice depends on the window, the camera and the reach. SC-001 names 390 × 844; SC-002 does
  not. The expected split 26 / 38 / 0 of research D2 holds only there.
- **Replacement**: "Depth picking on po-001, po-061 and po-081 at their starts, in the authored view on a 390 × 844 view
  with the default touch radius: …"
- **Resolved**: spec.md SC-002; research D2.

### F12 — A fallback that starts after an orbit gets no camera

- **Where**: plan.md:167-178.
- **What is wrong**: the table passes the camera only at `fallback?.update(snapshot)` (line 392). The flat drawing is
  made in `unlitDrawing()` (line 407), which runs when the lit path fails. Made after an orbit, it shows the authored
  view while the picker uses the moved camera. A camera change alone does not run line 392 either.
- **Replacement**: new row: "| 407 | `unlitDrawing()` makes the flat drawing from the snapshot | it also gets the
  camera; the `camera` setter passes every change to `fallback` |"
- **Resolved**: spec.md FR-005; plan.md §Where the drawing changes; research D3; contract.

### F13 — "Reset view" is not an element

- **Where**: spec.md:375-376, data-model.md:73-76.
- **What is wrong**: the shared `SceneInputHost` offers "Reset view" as a custom action of the container. The data model
  lists it as element 4, a button, which would make 19 and not 18.
- **Replacement**: spec.md:375-376: "Accessibility MUST expose one element per prism, fruit and lantern: at most 8 + 6 +
  4 = 18 by the rules. The container carries the shared action "Reset view" when the camera has moved."
  data-model.md:73: remove the row; add below: "The container carries "Reset view" while the orbit is moved."
- **Resolved**: spec.md FR-008; data-model.md §Elements.

### F14 — Objects outside the view

- **Where**: spec.md:319-320, spec.md:381-382.
- **What is wrong**: FR-008 promises one element per object and an edge case says VoiceOver "still reach[es]
  everything". After a zoom an object can leave the view; the shared code then hides its element.
- **Replacement**: FR-008, frames bullet, add: "An object outside the view has no element until the camera brings it
  back; "Reset view" and the keyboard commands still reach it."
- **Resolved**: spec.md FR-008, SC-004; data-model.md §Elements.

### F15 — 35 or 36 pickables

- **Where**: plan.md:43 and 222; contracts/interaction.md:143 and 155; spec.md:544-545.
- **What is wrong**: the spec says 35 with the ground, the plan and contract 36. The blocker only replaces pieces: it
  exists when at least two fruits, two lanterns or two leaves lost theirs. So 34 without and 35 with the ground is the
  bound.
- **Replacement**: plan.md:43 and 222 and contract line 155: "at most 35"; contract line 143: "Range: at most 34 (8 +
  6 + 4 + 16; a blocker replaces at least two pieces)."
- **Resolved**: plan.md §Technical Context, §Memory budget; research D2; contract.

### F16 — The quickstart leaves out the L4 tests

- **Where**: quickstart.md:11 against plan.md:277.
- **Replacement**: `--filter 'PickableSlicesTests|TwistInputSettingsTests|MeshMergedOrFirstTests'`
- **Resolved**: quickstart.md §Host.

### F17 — Several arriving hues

- **Where**: spec.md:523, 528.
- **What is wrong**: parts are joined by ", ", and "arriving <hue names>" gives no joiner. `PhotonOrchardField.describe`
  joins hues with " and "; a hue name holds a comma itself, so the joiner matters.
- **Replacement**: spec.md:528: "… or "arriving <hue names joined by " and ">", in lantern order".
- **Resolved**: spec.md §Readings; data-model.md §Readings.

### F18 — The dead centre during a sweep

- **Where**: spec.md:346-347.
- **What is wrong**: "within 8 points of its centre … screen +x travel applies" can be read for every move. The shared
  ring decides at touch-down; a later move inside the 8 points adds no travel.
- **Replacement**: "The ring is used when its extent on screen is at least 8 points and the finger goes down at least 8
  points from its centre; otherwise screen +x travel applies for the whole gesture. During a ring sweep, a move that
  ends within 8 points of the centre adds nothing."
- **Resolved**: spec.md FR-003, §Edge Cases; research D1; contract; quickstart.md.

### F19 — Camera limits without numbers

- **Where**: spec.md:354-355.
- **Replacement**: "… MUST change the distance within the limits of `SphereFraming`: yaw 0.6 ± π, pitch −1.2 … 1.2,
  distance 1.2 … 4 bounding radii (for a portrait view the far limit grows with the authored distance)."
- **Resolved**: spec.md FR-005.

### F20 — Bit-identity needs the camera in its condition

- **Where**: spec.md:366.
- **What is wrong**: after an orbit the picture differs although nothing is selected.
- **Replacement**: "A frame with no selection, nothing pending and the authored camera (or none set) is bit-identical to
  the R03-G17-05 picture."
- **Resolved**: spec.md FR-006, SC-007.

### Areas without a finding

- Refusal table and rule facts: the 8 reasons, 3 cues, costs, wrap and limits agree with `PhotonOrchardPlay` and
  `PhotonOrchardLevel`.
- Curriculum figures: 180 turnable and 155 pinned prisms, at most 14 elements and 17 pickables, longest solution 9
  turns, largest budget 11, and the fixture prisms of SC-001 are as stated.
- Lit stills: `PhotonOrchardLitStillTests` compares its digests with the committed `SHA256SUMS`, so `sim-27-lit` proves
  the unchanged picture.
- Licensing, paid content, privacy, no ads, and device order.
