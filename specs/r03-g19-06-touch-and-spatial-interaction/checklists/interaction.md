# Requirements Quality Checklist: R03-G19-06 — Pendulum Timeglass touch and spatial interaction

**Purpose**: unit tests for English for the requirements of R03-G19-06, modelled on R03-G18-06's interaction.md. It
covers completeness, UX clarity, accessibility, depth picking, GLSL ES 3.00 portability, determinism, memory and
performance, the pacer and its flash limits, shared reuse, licensing and originality, paid content, privacy and no ads,
edge cases, testing and evidence.

**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

Drafted by an independent reader who did not write the documents. The lead accepted the findings (F1 … F20), the
documents were corrected, and on 2026-12-27 the lead evaluated every item against the corrected text: 40 of 40 hold.

A checked box is never evidence of a property. Each property is proven by its run-check of plan.md (evidence types:
exact command exit, independent replay proof, final render still with SHA-256, source hash, simulator result bundle,
and signed device samples only after ImplementationLock-100).

## Completeness

- [x] CHK001 Is one outcome stated for a tap, a drag and a press held over 0.3 s on each kind of target (slot sector,
  badge, pendulum, echo, mark, bed of echoes, empty space)? [Completeness, Spec §FR-003, §Edge Cases; F8]
- [x] CHK002 Is it stated what a key, strip button or accessibility command does to a scrub or press in progress,
  through which shared call, and that the later release changes nothing? [Gap, Spec §Edge Cases, §FR-005; contract
  §Rules; F1]
- [x] CHK003 Are all ends of a scrub listed (release after steps, release at 0 steps, second finger, cancel, command,
  another level), each with its tick and announcement? [Completeness, Spec §FR-005; data-model.md §State changes; F3]
- [x] CHK004 Is it specified what the drawing and the input view hold between the choice of a new level and its first
  picture, and who makes the change? [Gap, Spec §Edge Cases "The next level"; contract §Another level; F6]
- [x] CHK005 Does the refusal table hold every reason of the rules, with `levelEnded` split into solved and impossible?
  [Completeness, Spec §Replay "Refusal table"]
- [x] CHK006 Are the texts after an accepted toggle, undo, redo, restart and check given for each judgement, and is a
  shared text that does not fit the rules named? [Completeness, Spec §Replay, §Assumptions; F16]
- [x] CHK007 Are the six settings given with type, range, default, order of checking and the refusal code
  `r3-g19.input`? [Completeness, Spec §Input schema; data-model.md §Settings]
- [x] CHK008 Is every piece that another gate must deliver first (L3, L4, L5, `DrawnStatePacer`) named with the step
  that waits for it? [Dependency, plan §Summary, §Order of work, R2; F1]

## Clarity

- [x] CHK009 Is it unambiguous which touch a command ends, without a state that the recognizers do not have?
  [Ambiguity, Spec §Edge Cases; contract §Rules; F2]
- [x] CHK010 Is "scrub" defined by one direction, one travel per tick, one clamp and one rounding rule? [Clarity, Spec
  §FR-005, Q2; contracts/shared.md §2]
- [x] CHK011 Are "the slot that acts next" and "reached by slot" defined by formulas that hold at tick 0 and at tick H?
  [Clarity, Spec §Edge Cases; plan §Numeric stability; research D12]
- [x] CHK012 Is the answer for a locked pendulum on an ended play decided once, in the rules' own order? [Conflict, Spec
  §FR-004; contract §Rules; F7]
- [x] CHK013 Is it clear when the orbit is reframed after a resize with a finger down? [Ambiguity, Spec §Edge Cases; F9]
- [x] CHK014 Do data model and spec agree on the number of actions and on the ticks of the fixture example?
  [Conflict, data-model.md §Fixture; Spec §FR-004; F5]

## Accessibility

- [x] CHK015 Is parity of keyboard and assistive technology with touch stated with a substitute for each gesture that
  has no key? [Measurability, Spec SC-005; F10]
- [x] CHK016 Is a size and an overlap rule stated for slot buttons and tick buttons alike, with the test that measures
  each? [Measurability, Spec SC-003; plan §Run-checks; F13]
- [x] CHK017 Are number, label, value, adjustment, activation and named actions given for every accessibility element?
  [Completeness, Spec §FR-010; contract §Rules "Accessibility actions"]
- [x] CHK018 Is it stated how an object outside the view is reached, and that "Reset view" is an action and no element?
  [Edge Case, Spec §FR-010; contract §Rules]
- [x] CHK019 Can the difference that Increase Contrast requires be reached below the highlight cap for every selected
  part? [Conflict, Spec SC-007, §Input schema; research D11; F20]
- [x] CHK020 Is colour excluded as the only carrier of held, next, chosen and selected? [Completeness, Spec §FR-003,
  §FR-004, §FR-008]
- [x] CHK021 Is the behaviour under Reduce Motion specified for each kind of change and for a switch during a step?
  [Coverage, Spec §FR-006; contracts/shared.md §Reduce Motion]

## Depth picking

- [x] CHK022 Does every pickable piece have an id, a shape and a rule for the near miss, with bed, beam, rails and
  verdict excluded? [Completeness, Spec §FR-002; data-model.md §Pick ids]
- [x] CHK023 Is it stated on which snapshot, present and camera a touch-down picks, also during a step, and where the
  tick of a tap on the bed is kept? [Gap, Spec §Edge Cases; contract §Rules; F17]
- [x] CHK024 Does SC-002 name window, camera, state, lattice and the independent oracle of its 64 points per level?
  [Measurability, Spec SC-002]
- [x] CHK025 Do all documents give the same largest number of pickables, 77 in the curriculum and 529 under the rules?
  [Consistency, Spec §Non-functional guardrails; data-model.md §Pick ids; plan §Technical Context]

## Highlight and GLSL ES 3.00 portability

- [x] CHK026 Is the highlight limited to GLSL ES 3.00 without extensions, with a limit of 32 uniform vectors and a
  planned count per variant (22 and 19)? [Measurability, Spec §Non-functional guardrails; contract §Shader surface]
- [x] CHK027 Is the byte-equal picture conditioned on camera and size as well as on "nothing selected", and does a named
  row compare the bytes? [Clarity, Spec §FR-008, SC-007; plan §Run-checks `sim-27-base`; F14]
- [x] CHK028 Is the same camera required for the flat fallback, and is the loss of highlight and steps there stated?
  [Completeness, Spec §Edge Cases; contract §PendulumTimeglassExperience]

## Pacer, flash limits, determinism, memory and performance

- [x] CHK029 Is the first state defined: drawn at once, and the start of the count? [Completeness, Spec §FR-006;
  contracts/shared.md §State table; F12]
- [x] CHK030 Do all documents agree on a repeated and on a falling frame index, at rest and during a step?
  [Consistency, Spec §Edge Cases; contracts/shared.md P6, P7; research D5]
- [x] CHK031 Is "the newest wanted state wins" bounded by a largest number of frames until it is at rest?
  [Measurability, Spec §FR-006; contracts/shared.md P5]
- [x] CHK032 Is every kind of change that FR-006 paces (tick, edit, selection, gain, level) covered by a criterion, and
  is the evidence for each named as proof, search or test? [Coverage, Spec SC-006; research D3, D4; F11]
- [x] CHK033 Is the flash limit given by region size, window, swing and count, and tied to a rate of at most 60 frame
  numbers a second with an owner for that duty? [Measurability, Spec SC-006, §Assumptions; plan §Risks]
- [x] CHK034 Are clock, random source and device state excluded, and are memory and work per event bounded by numbers,
  with latency left to devices? [Completeness, Spec §Non-functional guardrails; data-model.md §Memory]

## Shared reuse, originality, paid content, privacy

- [x] CHK035 Is each new shared piece named with its second caller and that caller's duty to adopt it? [Consistency,
  Spec §Lift candidates; plan §Copy check, R5]
- [x] CHK036 Are the conditions for rejection as a duplicate, own code only, untouched entitlement, no advertising and
  no recorded input stated? [Completeness, Spec §Rejection as a duplicate, §Non-functional guardrails]

## Testing and evidence

- [x] CHK037 Do the scripted scrubs move the tick on every level they name, given where each level starts? [Coverage,
  Spec SC-001; F4]
- [x] CHK038 Is a run-check that selects tests required to show a test count above 0, so that an empty filter cannot
  pass? [Gap, plan §Run-checks; F18]
- [x] CHK039 Is each success criterion tied to at least one run-check, and does each figure of the research name its
  source as model or log? [Traceability, plan §Run-checks; research D0 … D3; F19]
- [x] CHK040 Is a shared resource that another gate also claims (the free CI group) taken by rule and not by a fixed
  letter? [Conflict, plan §CI groups; F15]

## Findings

Ranked roughly by importance. Line numbers are those of the committed documents of 2026-12-27, before the correction.
"Resolved" names where the proposed documents carry the correction. [M] is a model figure, a prediction.

### F1 — A command during a scrub is written by hand; the shared `endForCommand()` is not adopted

- **Where**: contracts/interaction.md:194-198, 211-220; research.md:184-192; plan.md:18-19, 62-63, 297, 351.
- **What is wrong**: R03-G17-06 lifts exactly this step as L5, but this gate names only L3 and L4 and repeats the two
  calls. L5 discards the count only while the session is twisting, and only `session.pend(_:steps:)` sets that. The
  contract does not say that the `.pending` arm calls it.
- **Correction**: commands call `session.endForCommand()` first, then restore the scrub's start. The `.pending` arm
  calls `session.pend`. A private flag stays for a press on empty space, which L5 leaves alone by design.
- **Resolved**: contracts/interaction.md §Needed, §Rules; research D13; plan.md §Summary, §Copy check, §Order of work,
  R2; spec.md §Edge Cases; quickstart.md.

### F2 — A tap "still waiting for its double tap" does not exist

- **Where**: spec.md:344-346; contracts/interaction.md:211-212.
- **What is wrong**: the shared tap recognizer reports a tap at its lift, also while a double tap is possible. The rule
  asks for a state that no code can test.
- **Correction**: only a touch with a finger down is ended. A second tap after a command can at most reset the view.
- **Resolved**: spec.md §Edge Cases; contracts/interaction.md §Rules; research D13.

### F3 — A scrub let go at 0 steps never ends

- **Where**: contracts/interaction.md:205-207; data-model.md:14, 58; spec.md:406-409.
- **What is wrong**: at a release with 0 steps the flow gives `.pending(c, 0)` and no `.commit`
  (`TwistControlGesture.processDrag`). Only `.commit` and `.discardPending` end the scrub in the contract, so an old
  scrub would stay, and a later command would jump back to its start.
- **Correction**: when no pointer is down after an input, the scrub ends and its tick stays, silently at 0 steps.
- **Resolved**: spec.md FR-005, §Edge Cases; contracts/interaction.md §Rules; data-model.md.

### F4 — The scrub transcripts move nothing

- **Where**: spec.md:496-497.
- **What is wrong**: "scrub to the last tick and back" starts at `focusTick`. On pt-001, 021, 041 and 081 that is the
  last tick already (10, 5, 10, 5), as at the start of 55 of the 100 levels [M]. Four transcripts, and a discarded scrub
  to the right, would pass without a single step.
- **Correction**: scrub to tick 0 and back; the discarded scrub goes at least 2 ticks to the left.
- **Resolved**: spec.md SC-001.

### F5 — The fixture example breaks the rules

- **Where**: data-model.md:86-88.
- **What is wrong**: strip press and Return both toggle, but one action is listed. The ticks 0, 0, 2, 2 cannot occur,
  because pt-001 starts at tick 10, its last.
- **Correction**: two toggles, drag −48, ticks 10, 10, 8, 8.
- **Resolved**: data-model.md §Fixture.

### F6 — Nobody owns the change of level in the drawing

- **Where**: contracts/interaction.md:277-284; data-model.md:76-80; spec.md:358-359.
- **What is wrong**: the pacer treats a new level as a cut, but `PendulumTimeglassLitDrawing` has one level and draws in
  its `init`. No document says when the new drawing is made, what `show` does with another level's picture, or on what a
  touch picks meanwhile. A drawing made too early breaks the 10 frames.
- **Correction**: the caller makes it on the frame of the pacer's cut and hands everything over in that frame. `show`
  ignores another level. Handed to R03-G19-10.
- **Resolved**: spec.md §Edge Cases; contracts/interaction.md; data-model.md §Life of one frame; plan.md §Fail-closed
  paths, §Risks.

### F7 — A locked pendulum on an ended play has two answers

- **Where**: spec.md:400-401; contracts/interaction.md:236-239.
- **What is wrong**: the local refusal says "locked"; the next line sends every toggle after the end, and the rules
  check the end first and say `levelEnded`.
- **Correction**: the local refusal holds only while play is open.
- **Resolved**: spec.md FR-004; contracts/interaction.md §Rules; data-model.md; plan.md §Fail-closed paths.

### F8 — A long press on the bed is called a tap

- **Where**: spec.md:348-349.
- **What is wrong**: a press held over 0.3 s fails the tap recognizer and does nothing.
- **Correction**: the time limit and the outcome are stated.
- **Resolved**: spec.md §Edge Cases.

### F9 — A resize during a gesture does not reframe the orbit at once

- **Where**: spec.md:362.
- **What is wrong**: the shared view and session reframe only while no pointer is down.
- **Correction**: "when no finger is down, at the latest at the next touch-down".
- **Resolved**: spec.md §Edge Cases.

### F10 — Parity "20 of 20" counts gestures that have no key

- **Where**: spec.md:514-515.
- **What is wrong**: four of the 20 transcripts orbit the camera, for which no key exists. "Escape" clears the
  selection, which a second finger does not.
- **Correction**: orbit is "Reset view"; the discarded scrub is the same number of tick moves and back.
- **Resolved**: spec.md SC-005.

### F11 — Selection, gain and level are paced, but no criterion tests them

- **Where**: spec.md:410-411, 534-536; research.md:64-81; plan.md:251.
- **What is wrong**: all series change ticks and edits only, and the flash model knew no highlight. A selection change
  alone moves one region by up to 0.164 (pt-013) [M], above the swing of 0.1, so it counts.
- **Correction**: the host series cover them. A second model run (10 levels, 120 random sequences each, rest 6, with and
  without Reduce Motion) gives at most 3 flashes [M]. For cuts alone the bound is proof; for a mix with steps it is a
  search only.
- **Resolved**: spec.md SC-006; research D3. The lead decided against a sixth simulator case: plan.md, last section.

### F12 — The spec is silent on the first state and on the camera

- **Where**: spec.md:410-419.
- **What is wrong**: only contracts/shared.md says that the first state is drawn at once, and only research D4 that
  camera moves are not paced. "Every change of the picture" reads as if they were.
- **Correction**: both are stated.
- **Resolved**: spec.md FR-006.

### F13 — No test measures "Earlier" and "Later"

- **Where**: spec.md:508-510; plan.md:108, 258, 260.
- **What is wrong**: `sim-27-strip` measures the shared slots; the two tick buttons live in the game's wrapper.
- **Correction**: `PendulumTimeglassInputTests` hosts the wrapper at 366 points for L 2 … 8; `sim-27` proves that part.
- **Resolved**: spec.md SC-003; plan.md §Files, §Run-checks.

### F14 — Byte equality lacks its condition and its run-check

- **Where**: spec.md:427, 546-549; plan.md:199, 214, 257.
- **What is wrong**: an authored camera from the controller differs from the stills' camera (near plane, portrait
  distance), so "nothing selected" is not enough. `sim-27-lit` is said to prove the picture unchanged, but its tests
  compare with the CPU twin and never with a stored picture.
- **Correction**: camera nil and 256 × 256 are part of the condition. A new row `sim-27-base` runs the parity class,
  which compares the bytes, first.
- **Resolved**: spec.md FR-008, SC-007; plan.md §Pre-mortem, §Simulator route, §Run-checks; quickstart.md.

### F15 — CI group i is claimed twice

- **Where**: plan.md:115, 287; R03-G25-04 plan.md:279.
- **What is wrong**: both gates plan to open group i.
- **Correction**: the next free letter at the time of the move.
- **Resolved**: plan.md §Files, §CI groups.

### F16 — The shared solved text offers what the rules refuse

- **Where**: spec.md:591, 601.
- **What is wrong**: `SceneAnnouncements.solved` says "undo or restart to keep playing"; after the end these rules
  refuse every action.
- **Correction**: the game uses `SceneAnnouncements.finished`, "Solved — this level is finished" (R03-G18-06, L3).
- **Resolved**: spec.md §Assumptions; plan.md §Risks.

### F17 — A refused cut could still move the highlight; the tick of a tap on the bed has no home

- **Where**: contracts/interaction.md:202, 209, 277.
- **What is wrong**: `show` calls `update` and `setHighlight` without an order. `.select(.time)` carries no point, and
  the contract does not say where the tick is kept until the lift.
- **Correction**: no highlight change after a refused `update`; the tick is computed at the touch-down and kept.
- **Resolved**: contracts/interaction.md §Rules and `show`.

### F18 — An empty filter would pass

- **Where**: plan.md:221-277.
- **What is wrong**: a filter that matches no test exits 0, and most rows name suites that do not exist yet.
- **Correction**: a row passes only with a test count above 0 in its log; suites are named like their files.
- **Resolved**: plan.md §Run-checks; quickstart.md.

### F19 — One swing count is wrong

- **Where**: research.md:43.
- **What is wrong**: pt-013 at 18 frames without a rest has 7 swings [M], not 6. The flashes stay 3.
- **Correction**: 7.
- **Resolved**: research D1.

### F20 — Increase Contrast adds nothing at a gain of 0.5

- **Where**: spec.md:467-468, 546-549; research.md:171-172; contracts/interaction.md:44; data-model.md:26;
  quickstart.md:57; plan.md:204.
- **What is wrong**: SC-007 asks for more luminance under Increase Contrast. With the cap of 0.40 the bob reaches 0.661
  at 0.5 and 0.662 at 0.8 on pt-001, and loses 0.002 on pt-081; tag and badge behave alike [M]. The criterion would fail
  as soon as it is measured on those parts. Research D11 foresaw it and named the answer: a lower `highlightGain`.
- **Correction**: `highlightGain` 0.2. Every part then gains at least 0.055 on the three still levels, and more at 0.8
  [M]. The CPU twin confirms it before any GL run.
- **Resolved**: spec.md §Input schema, SC-007; research D11; contracts/interaction.md; data-model.md; plan.md;
  quickstart.md.

### Areas without a finding

- Rule facts: refusal reasons, order and cues, budgets, fixtures and the impossible case agree with
  `PendulumTimeglassPlay` and the stored curriculum.
- Sizes and counts of the spec's table, strip widths 352, 366 and 394, and the pick counts 77 and 529.
- The pacer's rules on first state, newest wins, repeated and falling frame index agree between contracts/shared.md and
  L1 of R03-G18-06.
- Research D3's table of 3,494 series was reproduced exactly.
- Licensing, paid content, privacy, no ads, and device order.
