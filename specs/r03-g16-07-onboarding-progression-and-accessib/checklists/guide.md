# Requirements-quality checklist: Color Vaults guide, progression and accessibility (R03-G16-07)

**Purpose**: Judge whether the written requirements are complete, clear, consistent and measurable before tasks.
**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

**Ownership**: the reviewer sets the boxes. `[x]` means that the text answers the question. It does not mean that code
exists or works. A checked box is never evidence: a task is proved by its command's exit and log, a replay, a still with
its SHA-256 or a simulator result, and later by a device sample.

## Requirement completeness

- [x] CHK001 Are all four tutorial steps written with their trigger, exact text and level? [Completeness; Spec §FR-001,
  US1; data-model]
- [x] CHK002 Does the spec say what happens to an idea card while the tutorial setting is off, shown or recorded?
  [Completeness; Spec §FR-002]
- [x] CHK003 Are the opening rule, the list states and both refusal texts complete enough to test on every prefix?
  [Completeness; Spec §FR-003, §FR-004, §SC-002]
- [x] CHK004 Does every status kind have one sentence, one precedence and one named source state? [Completeness; Spec
  §FR-005, §SC-003]
- [x] CHK005 Are all special hint cases mapped to one sentence each, solver failure included? [Completeness; Spec
  §FR-006, §FR-007]

## UX clarity

- [x] CHK006 Is "out of moves" defined the same way in every document, also after a failed check? [Consistency; Spec
  §FR-005, US3 AC5; contracts/core.md `isOutOfMoves`]
- [x] CHK007 Is the text defined when the last allowed move lands on the answer but is not checked yet? [Edge case;
  Spec §Edge Cases]
- [x] CHK008 Is it clear how a clash is told when another failure leads, and how chamber 0 is named? [Clarity; Spec
  §FR-005; plan R4]
- [x] CHK009 Is it stated which text the panel shows after a check, when two texts exist for it? [Clarity; plan
  §Carry-forwards; Spec §FR-009]
- [x] CHK010 Is the celebration defined by start, parts, curve and clamp? [Clarity; Spec §FR-010; plan §Celebration]

## Accessibility

- [x] CHK011 Is every state that colour shows also given by shape, place, mark or words? [Coverage; Spec §Product
  meaning, §FR-008]
- [x] CHK012 Is the meaning of solid, stripes and dots written down? [Clarity; Spec §FR-008; `HueGlyphClue`]
- [x] CHK013 Does the legibility of a mark have a required number that a test can fail? [Measurability; plan §Mark size
  and contrast, R1]
- [x] CHK014 Can a sighted player who cannot pinch or orbit read a depth-3 room by a required route? [Coverage; Spec
  §FR-009, US4 AC7; plan R1]
- [x] CHK015 Are VoiceOver order, labels, values and the added room hints stated exactly? [Completeness; Spec US4 AC5,
  AC6, §FR-009]
- [x] CHK016 Do the 44-point size and the uncut largest text have a success criterion as well as a test? [Traceability;
  Spec §FR-009, §SC-008; `testLargestTextWraps`]
- [x] CHK017 Are Reduce Motion and Reduce Flashing defined for every moving or flashing part, with numbers?
  [Measurability; Spec US5, §FR-010, §SC-006]

## GLSL 3 portability

- [x] CHK018 Are the four clue classes named with define, base class, draw order and predicted uniform count?
  [Completeness; plan §The marks; contracts/experience.md]
- [x] CHK019 Is the path for a class above 44 vectors one that can work and that keeps the marks of Q2? [Consistency;
  plan §Fail-closed; Spec §Clarifications Q2]
- [x] CHK020 Is parity required where it can be measured, on grids without glow, with its tolerance? [Measurability;
  Spec §SC-005; `testMarksMatchTheTwin`]
- [x] CHK021 Do Swift and GLSL give one formula for the clue point, its sign and its half-cell shift? [Consistency;
  contracts/scene.md `cluePoint`; plan §The marks]

## Determinism

- [x] CHK022 Is it stated that marks and colours come from the same shown setting in one frame? [Clarity; Spec US4 AC3;
  plan §Architecture]
- [x] CHK023 Does "clues off changes nothing" name the frames, stills and pins it is compared with? [Measurability;
  Spec §FR-008; plan rows 14 to 16, 29]
- [x] CHK024 Is it right which row runs the interaction digest and which only compares the pin text? [Consistency;
  contracts/scene.md; plan rows 13, 16]

## Memory and performance

- [x] CHK025 Are memory, solver work and test time bounded by numbers, with device timing left to devices?
  [Measurability; Spec §Non-functional guardrails; plan §Technical Context]
- [x] CHK026 Is the restore of marks after a GPU release or a lost context required and tested? [Coverage; Spec §Edge
  Cases; `testCluesReturnAfterRelease`]

## Reuse, licensing, originality, paid content, privacy, no advertising

- [x] CHK027 Is every shared piece named, and is a private copy excluded by a check? [Traceability; Spec §Input
  (Maximal reuse), §Rejection as a duplicate; plan row 17]
- [x] CHK028 Are texts, marks and shader code stated to be own work, without third-party assets? [Completeness; Spec
  §Non-functional guardrails; constitution X]
- [x] CHK029 Is it clear that nothing reads a purchase, adds advertising or sends data? [Consistency; Spec §Input
  (ADR-0009), §FR-003; constitution XI, XII]

## Edge cases and impossible states

- [x] CHK030 Is every malformed progress case of the edge-case list also counted in SC-007 and the fixtures?
  [Consistency; Spec §Edge Cases, §SC-007; data-model]
- [x] CHK031 Does each failure lead to one safe result that changes no truth? [Coverage; plan §Fail-closed paths; Spec
  §Edge Cases]
- [x] CHK032 Is each impossible state one that a named test can detect? [Measurability; Spec §Impossible states; plan
  §Tests by name]

## Testing and evidence

- [x] CHK033 Does every success criterion have a suite, and every suite a criterion? [Traceability; Spec §SC-001 to
  §SC-008; plan §Tests by name]
- [x] CHK034 Is it stated when exit 0 of a filtered test row is not enough? [Measurability; plan §Run-checks, rows 5 to
  13, 26, 27, 30]
- [x] CHK035 Is the proof of the API delta stated for rows that cannot fail on an addition? [Measurability; plan rows
  3, 18; contracts]
- [x] CHK036 Is it stated how the unchanged-source rows are read when another gate lands a shared change? [Edge case;
  plan rows 1, 19, 20]
- [x] CHK037 Do the walk-through steps name the probe lines, and are those lines in the contract? [Traceability;
  quickstart; contracts/experience.md]
- [x] CHK038 Are the evidence types kept apart: exit code, replay, still with SHA-256, simulator, later device?
  [Clarity; Spec §Input (Evidence), §FR-012, §SC-008; plan §Carry-forwards]

## Evaluation (lead, 2026-12-26, under the owner's standing delegation)

The line numbers are those at evaluation time. Rulings: the panel shows and speaks the check sentence alone after a
check (F13); the shared out-of-moves sentence stays while an unchecked setting would solve (F2); no legend at this gate
(F12, handed to R03-G16-10); the limit 1.2 of F16 is a requirement, not yet measured on GL.

| Item | Result | Answered by |
|---|---|---|
| CHK001 | pass | `spec.md:329`, `data-model.md:14` |
| CHK002 | pass after fix F1 | `spec.md:333` |
| CHK003 | pass | `spec.md:336`, `spec.md:200` |
| CHK004 | pass | `data-model.md:37`, `spec.md:418` |
| CHK005 | pass | `data-model.md:26`, `plan.md:212` |
| CHK006 | pass after fix F2 | `spec.md:349`, `contracts/core.md:71`, `data-model.md:36` |
| CHK007 | pass after fix F2 | `spec.md:302` |
| CHK008 | pass | `spec.md:347`, `data-model.md:45` |
| CHK009 | pass after fix F13 | `plan.md:362` |
| CHK010 | pass after fix F3 | `spec.md:373`, `plan.md:163` |
| CHK011 | pass | `spec.md:107`, `spec.md:359` |
| CHK012 | pass after fix F12 | `spec.md:362` |
| CHK013 | pass after fix F16: a contrast of at least 1.2 | §SC-005, `testGuideStills` |
| CHK014 | pass after fix F17: the reading as panel text at R03-G16-10 | Spec §Assumptions, plan §Carry-forwards |
| CHK015 | pass | `spec.md:257`, `data-model.md:48` |
| CHK016 | pass after fix F10 | `spec.md:432`, `plan.md:232` |
| CHK017 | pass | `spec.md:378`, `spec.md:425` |
| CHK018 | pass | `plan.md:144`, `contracts/experience.md:33` |
| CHK019 | pass after fix F6 | `plan.md:221` |
| CHK020 | pass after fix F4 | `spec.md:422`, `plan.md:203` |
| CHK021 | pass | `contracts/scene.md:32`, `plan.md:154` |
| CHK022 | pass | `spec.md:255`, `plan.md:116` |
| CHK023 | pass | `spec.md:366`, `plan.md:275` |
| CHK024 | pass after fix F9 | `contracts/scene.md:61` |
| CHK025 | pass | `spec.md:442`, `plan.md:47` |
| CHK026 | pass after fix F11 | `spec.md:318`, `plan.md:232`, `plan.md:192` |
| CHK027 | pass | `spec.md:34`, `plan.md:263` |
| CHK028 | pass | `spec.md:446` |
| CHK029 | pass | `spec.md:33`, `spec.md:338` |
| CHK030 | pass after fix F5 | `spec.md:429`, `spec.md:320`, `data-model.md:93` |
| CHK031 | pass | `plan.md:206`, `spec.md:316` |
| CHK032 | pass | `spec.md:477`, `plan.md:230` |
| CHK033 | pass | `plan.md:223` |
| CHK034 | pass after fix F7 | `plan.md:287` |
| CHK035 | pass after fix F7 | `plan.md:298` |
| CHK036 | pass after fix F8 | `plan.md:303` |
| CHK037 | pass after fix F14 | `quickstart.md:9`, `contracts/experience.md:71` |
| CHK038 | pass | `spec.md:56`, `spec.md:387`, `plan.md:366` |
