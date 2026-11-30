# Requirements Quality Checklist: R02-G25-09 simulator integration and full app lock

**Purpose**: Unit tests for the requirements of feature 549 (player impact, identifiers, interface journeys, schema
examples, release configuration, candidate availability, determinism, empty and error states, source licence and
code-only feasibility, iPad and iPhone layout, simulator proof, future D1/D2/D3 evidence)
**Created**: 2026-11-30
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement's quality sufficient; it says nothing about the code.
Evaluated by the lead under the owner's standing delegation on 2026-11-30, following feature 539's checklist, after the
items were generated in this skill invocation; every item but CHK003, CHK004, CHK017 and CHK018 passed at first
reading; they were fixed in the spec, plan, research and contract the same day. Facts were read against the installed
code (`StarlightSurveyorsControls.identifierNames` with 56 names, 49 `port.identifier(` calls in the panel of which 45
literal and 4 interpolated templates, `Text(mirror.targetLabel)` the one panel text without an identifier,
`StarlightSurveyorsGolden` in `RELEASE_FORBIDDEN`, `scripts/starlight_surveyors_regression.py`, the registration
comment "Snapshot schema 1", `"g4"` the last of `UI_CHUNKS` and `SERIAL_CHUNKS`, level 1's witness actions).

## Player impact

- [x] CHK001 Is the player impact stated (the game only matters inside the shipped app; a release build that does not
  compile or a level that is not solvable blocks integration; an old save must still open)? [Coverage, Spec §User
  Scenarios, Why this priority]

## Identifiers

- [x] CHK002 Is every panel control the tests use named with its exact identifier and the shared prefix, and is the
  full list pinned and checked unique and present (literal names once, the two exclusive `failure` uses, the 12 gimbal
  names through four templates expanded over x, y and z)? [Completeness, Spec §FR-R02G2509-001; Clarifications Q1]
- [x] CHK003 Are the counts tied to the new `target` identifier consistent across spec, plan, research, data model and
  contract (57 names, 44 literal once, `failure` twice, 12 from 4 templates, 50 `port.identifier(` calls)?
  [Consistency, Spec §Clarifications Q1; Plan §Summary; Research R6; Contract] (fixed 2026-11-30: the spec, the plan's
  counted bounds and the data model said 57 names and 44 literal, but the plan's summary and the contract still said
  43 literal names once, and research R6 said "57 names: the 56 of features 543 … 547", 43 literal names and 49 calls
  (43 + 2 + 4); the summary and the contract now say 44 literal with `target`, and R6 extends the list with `target`,
  counts 44 literal and 50 calls (44 + 2 + 4) and keeps the 2026-11-30 reading as the state before `target`)
- [x] CHK004 Is the one panel change (`.accessibilityIdentifier(port.identifier("target"))` on the level description
  and `target` in `identifierNames`) placed in the plan's file list and research, so no file is edited unplanned?
  [Completeness, Plan §Project Structure; Research R6] (fixed 2026-11-30: the project structure listed no edit of
  `Experience/StarlightSurveyorsControls.swift`, research R6 said "keep" the list and rejected an alternative because
  the feature "changes no panel code", and the post-design re-check named only Core examples and a test; the file
  list now holds the Controls edit (lead), R6 says "extend" and the panel changes only by `target`, and the re-check
  names the identifier)
- [x] CHK005 Is it stated that no panel text or control is exempt from an identifier, so FR-001's scope is exact?
  [Clarity, Spec §FR-R02G2509-001; Clarifications Q1]
- [x] CHK006 Are names a level does not show (the Turn Y row on level 1) accepted by the identifier check and never
  sought by the interface tests? [Edge Case, Spec §Edge Cases]

## Interface journeys

- [x] CHK007 Is the end-to-end journey stated step by step (open with the four launch arguments, dismiss the tutorial,
  Turn X +, Turn Z −, Zoom −, the Lock value, Lock, Commit, "Won", "Best: 3 of 3 stars", level 2 open) with the texts
  and values the tests read? [Clarity, Spec §Clarifications Q2; User Story 1]
- [x] CHK008 Are lost taps and refused presses handled measurably (a press counts only when its value or the actions
  count moves, at most three tries, never a second turn or zoom once one moved, no Zoom + at the last setting, Lock and
  Commit confirmed by Unlock's value and the status)? [Edge Case, Spec §Edge Cases; FR-R02G2509-002]
- [x] CHK009 Is the save point before a relaunch addressed (background before terminate) and the replay's end stated
  ("Step 5 of 5", won, Stop back to the campaign)? [Coverage, Spec §Edge Cases; User Story 1]
- [x] CHK010 Is each interface test bounded in time (90 s plus about 30 s setup per launch, inside 180 s) and placed in
  a named serial chunk whose key is unique (`h4`, pinned by a script test), with `xcodegen generate` after the new
  folder and the namespace `STS` checked free? [Measurability, Spec §SC-R02G2509-001; Clarifications Q2]
- [x] CHK011 Is level 1's certified plan pinned once in `STS` and checked against the Core, with the certified length
  (3, turns and zooms) kept apart from `solution.moves.count` (4)? [Consistency, Spec §FR-R02G2509-008; Plan
  §Technical Context]

## Schema examples and determinism

- [x] CHK012 Are both earlier schemas (1 and 2) covered with their exact contents (one accepted `turn (x, −1)`
  outside the certified plan; level 1 solved with 4 actions and 2 stars, no trace) and the expected restore into
  schema 3 (tutorial at `aim`, unverified, no replay, sound off)? [Completeness, Spec §Clarifications Q3; Edge Cases]
- [x] CHK013 Are the examples deterministic (envelope seed 3 549 checked unused, step 0, no clock or random source,
  digests pinned as built) and the registration's comment correction stated? [Measurability, Spec §Assumptions;
  Clarifications Q3; Research R3]

## Release, availability and empty or error states

- [x] CHK014 Is release exclusion of test-only code stated with the symbols (`StarlightSurveyorsGolden`,
  `acceptanceScenarios`) and the checks that prove it? [Completeness, Spec §Clarifications Q4; FR-R02G2509-004]
- [x] CHK015 Are both sides of candidate availability defined (not listed, not in `all`, not openable without the
  testing argument; openable with it), as the empty state of the catalog? [Coverage, Spec §Clarifications Q5; Edge
  Cases]
- [x] CHK016 Is all-level solvability tied to a named regression with a measurable result (100 of 100) and the
  archived "content count 82" explained? [Measurability, Spec §SC-R02G2509-004; Canonical overrides]

## Prerequisites, scope and evidence

- [x] CHK017 Is the prerequisite state current and the same in spec and plan (R02-G25-01 … 07 recorded; feature 548's
  golden type and regression present in code and `StarlightSurveyorsGolden` already in `RELEASE_FORBIDDEN`)?
  [Consistency, Spec §Clarifications facts; Plan §Prerequisites; Research R5] (fixed 2026-11-30: the spec's facts
  said feature 548 "plans" the golden type, "to be listed" in `RELEASE_FORBIDDEN`, and "neither exists yet", while the
  plan and R5 say both are in code and the type is listed, as `scripts/release_check.py` and the regression script
  show; the spec's facts now say feature 548 built both, 548 ready and not yet recorded)
- [x] CHK018 Is the excluded scope consistent with the one panel change this feature makes (the `target` identifier
  on an existing text, no new control)? [Consistency, Spec §Excluded Scope; Clarifications Q1] (fixed 2026-11-30: the
  excluded scope allowed only "identifiers the tests need", while `target` is added because no text may be exempt, not
  because a test reads it; it now excludes new controls and any panel change beyond the identifiers, naming `target`)
- [x] CHK019 Is it stated that this feature adds no visuals, sounds or third-party material, so code-only graphics,
  their feasibility and licensing stay those of features 543 and 546 (originality)? [Consistency, Spec §Assumptions;
  Plan §Constitution Check X, XIII]
- [x] CHK020 Is the layout stated for iPad and iPhone (the panel of features 543 … 547 unchanged on both simulators,
  interface tests on the iOS 27 iPhone simulator)? [Coverage, Spec §Assumptions]
- [x] CHK021 Are the simulator proofs named with their commands (host, `sim-27.2`, `app-unit-ios27`,
  `app-ui-ios27-h4`, release build and symbols, regression, reference regression in two chunks) and called simulator
  evidence only? [Measurability, Plan §Evidence checks; Spec §SC-R02G2509-003, 005]
- [x] CHK022 Are device-only journeys separated as {device} on D1/D2/D3 after ImplementationLock-100, with their later
  feature (550, R02-G25-10) and no device touched here? [Scope, Spec §SC-R02G2509-007; Excluded Scope]

## Notes

- `/speckit-implement` reads this checklist's state and does not change its markers.
- CHK003 and CHK004 aligned the plan, research and contract with the clarified `target` identifier (44 literal names,
  50 calls, the Controls edit in the file list); CHK017 brought the spec's facts on feature 548 up to date; CHK018
  named `target` in the excluded scope. Every other item passed at first reading.
