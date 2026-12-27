# Requirements Quality Checklist: R03-G16-09 — Color Vaults unit, integration, simulator and shader regression

**Purpose**: unit tests for the requirements of R03-G16-09, in the form of R03-G09-09's regression.md. Covers
completeness, UX clarity, accessibility, GLSL 3 portability, pseudorandom determinism, memory and performance, licensing
and originality, paid content, privacy and no-ads, shared reuse, consistency of counts, and testing and evidence.

**Created**: 2026-12-27
**Feature**: [spec.md](../spec.md)

Ownership: drafted by a reader who did not write the documents. The lead accepted the findings
(F1 … F17), the documents were corrected, and on 2026-12-27 the lead evaluated every item against the corrected text:
40 of 40 hold. "F<n>" names the finding that an item led to.

A checked box is never evidence of a property. A property is proven by the exact command exit in its run-check record,
the independent witness replay and re-solve, the golden stills (final render screenshots), the shader text pins (source
hashes), the simulator result bundles and, after ImplementationLock-100, the signed device samples.

## Completeness

- [x] CHK001 Are the four elements of the feature contract (compile on the simulators, real game states, goldens,
  evidence) each covered by a story and a requirement? [Completeness; US1–US5; FR-001, 004, 009, 011]
- [x] CHK002 Is every kind of alteration listed with its entry, its change, the exact expected parts and the suite that
  runs it? [Completeness; FR-003; data-model.md §3; F10, F11]
- [x] CHK003 Is the golden set given as levels, tiers, setting, beat, size and keys, with what is switched off (glow,
  marks, highlight)? [Completeness; FR-004; data-model.md §4]
- [x] CHK004 Are the 12 session checkpoints named in order, each with its input, its state before and after, its save
  effect and its text? [Completeness; FR-009; data-model.md §7]
- [x] CHK005 Does the exit gate table of the spec hold every row the plan runs, the lifts' rows included?
  [Completeness; spec §Exit gates; plan §Checks; F4]
- [x] CHK006 Does the list of files name every file that the two lifts add or change, in VisualCore and in Polar
  Waveglass? [Completeness; spec §Proposed files; plan §Files; F4]
- [x] CHK007 Is a check named that proves the unchanged state of the rules, input, save and look sources, not of the
  drawing and the levels alone? [Coverage; FR-012; plan rows 20, 20b; F5]
- [x] CHK008 Does each counterexample name a real commit, class or level, and is what it says of solved frames true?
  [Clarity; spec §Counterexamples; F2]

## UX clarity and accessibility

- [x] CHK009 Is it stated that the feature adds no control, text or screen? [Clarity; spec §Replay, invalid actions]
- [x] CHK010 Is the pinned accessibility value defined by one function over a named set of elements?
  [Clarity; FR-009; data-model.md §7]
- [x] CHK011 Is the VoiceOver step given with its element, its direction and its expected step and move count?
  [Measurability; US4 scenario 2; data-model.md §7, row 5]
- [x] CHK012 Is each refusal given with its code, its sound, its text and its effect on digest and save?
  [Completeness; US4 scenario 1; spec §Replay, invalid actions]
- [x] CHK013 Is one statement made, and made alike everywhere, about which of the two check sentences is announced and
  recorded? [Consistency; spec §Edge Cases; data-model.md §7; contracts/regression.md §5; F13]
- [x] CHK014 Is it clear which guide text a fresh session on cv-001 shows, and whether guide records are sent?
  [Clarity; US4; data-model.md §7; F17]
- [x] CHK015 Are system accessibility audits left to the device campaign? [Consistency; spec §Canonical overrides]

## GLSL 3 portability

- [x] CHK016 Is it stated that no shader text changes, and are all 15 texts named with their pin names?
  [Completeness; FR-006; data-model.md §5]
- [x] CHK017 Is it required that a text which does not expand can never be pinned, also in a write run?
  [Edge case; FR-006; contracts/regression.md §3; F1]
- [x] CHK018 Are the parity bound, the grid size and the number of grids and pairs given as numbers that agree?
  [Measurability; FR-007; SC-004; data-model.md §6; F3]
- [x] CHK019 Is it defined how a missing and how a repeated pair is noticed? [Clarity; US3 scenario 2; F3]
- [x] CHK020 Is it stated on which runtime frames are byte-equal and which bound holds between runtimes?
  [Measurability; SC-003; spec §Acceptance by GL stills]

## Pseudorandom determinism

- [x] CHK021 Are clock, random source, network and device state excluded from every result?
  [Completeness; spec §Non-functional guardrails]
- [x] CHK022 Is the solver's budget a number, and is an undecided solve a named failure and never a pass?
  [Edge case; contracts/regression.md §1, §Fail-closed]
- [x] CHK023 Is the quality tier required to stay out of digest and save, with the actions that show it?
  [Measurability; FR-008; US3 scenario 3]
- [x] CHK024 Are the two digest domains, the builder's and the core's own, told apart?
  [Clarity; spec §Clarifications; data-model.md §7; F14]
- [x] CHK025 Is the half-ring case (42 gates in 36 levels) defined as right for the player and pinned as a route?
  [Edge case; spec §Edge Cases; counterexample 3]
- [x] CHK026 Is it stated in which build configuration frames and meshes are pinned and compared?
  [Clarity; spec §Edge Cases, §Non-functional guardrails]

## Memory and performance

- [x] CHK027 Is the memory bound measurable, relative to cycle 1, and limited to a process of its own?
  [Measurability; FR-010; SC-006]
- [x] CHK028 Is "nothing left behind" defined by a count that is read after each warning and each close?
  [Measurability; FR-010; data-model.md §8]
- [x] CHK029 Is "the same picture after a memory warning" given to exactly one test, new or existing?
  [Consistency; US5 scenario 2; research D7; F8]
- [x] CHK030 Are time limits given per command and kept out of assertions? [Measurability; FR-012; plan §Checks]
- [x] CHK031 Are frame time and memory on devices kept apart, after ImplementationLock-100? [Coverage; SC-008]

## Licensing and originality

- [x] CHK032 Must every golden be a frame of the code renderer, with no stored art as input? [Clarity; spec §Guardrails]
- [x] CHK033 Are the grounds for rejecting a duplicate stated, and does the plan itself keep to them?
  [Consistency; spec §Rejection as a duplicate; F8]

## Paid content, privacy and no ads

- [x] CHK034 Is it stated that the game never asks the store, and that no advertising, tracking or account exists?
  [Completeness; spec §Canonical overrides; plan §Constitution Check XII]
- [x] CHK035 Do fixtures hold synthetic values only, and does the privacy audit stay in the host run?
  [Coverage; spec §Guardrails; plan row 11]

## Shared reuse

- [x] CHK036 Are the lifted bodies, their module, their messages and both callers named in the spec as in the plan?
  [Consistency; FR-012; research D8; F4]
- [x] CHK037 Is it defined when `<base>` is taken, which edits of another gate must come first, and what happens when a
  shared file changes later? [Edge case; plan §Order of work; research D10; F6]

## Testing and evidence

- [x] CHK038 Do the totals (100 levels, 751 turns, 22 frames, 15 texts, 46 grids, 44 pairs, 12 checkpoints, 12 cycles,
  10 alterations, 19 host tests) agree in every document? [Consistency; all; F3, F11, F15]
- [x] CHK039 Is NOT RUN defined for one case only, and is a part that was not asked for described as the runner treats
  it? [Clarity; US5 scenario 4; FR-011; F9]
- [x] CHK040 Is a false pass ruled out: the test count read beside exit 0, pictures drawn again before they are
  compared, switches set for the named rows only, and no tick without a run-check record?
  [Measurability; plan §Checks; F7, F16]

## Findings

Ranked by importance. Lines are those of the documents before the correction.

- **F1. A broken shader text could be pinned.** contracts/regression.md:122, 132; spec.md:74.
  - Wrong: the fragments come from `programSource(classIndex:)`, "already expanded", with "the issue of each that does
    not expand". That call cannot fail. After a failed expansion the table holds the raw text, and an unknown class
    gives an `#error` text (`ColorVaultsShaders.swift:833–841`). A write run would pin it.
  - Correction: expand once more with the throwing `expanded(_:named:)`; the text must equal the compiled one and hold
    neither `#include` nor `#error`.
  - Resolved: spec FR-006, facts, §Edge Cases; contract §3, §Fail-closed; data-model §5; research D12; plan D12, 4b.
- **F2. The spec says wrongly what solved frames show.** spec.md:182–183, 379–381.
  - Wrong: "dark floor and red warning parts …, which no solved frame shows" and "no closed pointer". By the model the
    solved cv-081 has four dark chambers (2, 3, 5, 8) and cv-100 one, each with a closed pointer. The look suite counts
    67 dark floors and 67 closed pointers at the 100 targets (`ColorVaultsLookTests.swift:128`).
  - Correction: only warnings and dim beacons are new in `start`. Closed pointers are guarded by the class grids.
  - Resolved: spec US2 scenario 3, counterexample 2, §Acceptance by GL stills; data-model §4.
- **F3. "44 grids, each pair once" is false.** spec.md:196, 202, 289; plan.md:265; data-model.md:119;
  contracts/regression.md:167.
  - Wrong: 13 existing and 33 new grids are 46. floorLit and tube stand twice at tier 0, so the named test would fail or
    prove nothing: `ParityGrid.pairs` returns a set, and `tierCases` skips a missing base without a word.
  - Correction: 46 grids cover 44 pairs; the 33 new grids hold 33 different pairs; every name occurs once.
  - Resolved: spec US3, FR-007, SC-004, exit gates; plan summary, row 14; data-model §6; contract §4 (test renamed).
- **F4. The spec's scope and exit gates do not know the two lifts.** spec.md:30, 302–303, 454–473, 494–512; plan.md:311.
  - Wrong: 12 plan rows are missing in the spec, `game-unchanged` covers VisualCore although it changes, `api` says
    "baseline unchanged", and neither the lifted files nor Polar Waveglass are listed.
  - Correction: both lifts, both callers, all rows and files named.
  - Resolved: spec overrides, FR-012, exit gates, traceability, files, assumptions; plan §Traceability.
- **F5. No row proves that rules, input, save and look are unchanged.** plan.md:271; spec.md:464.
  - Wrong: the row covers `Experience` and `Core/Resources`. FR-012 also forbids changes in the sources of Core and
    Scene.
  - Correction: row `core-scene-unchanged`, `git diff --exit-code --stat --diff-filter=a`: new files pass, a changed or
    removed one fails.
  - Resolved: plan row 20b; spec exit gates.
- **F6. Work of other gates is only half ordered.** plan.md:215–216, 223, 262; research.md:110–112.
  - Wrong: R03-G17-06 edits `ColorVaultsInputMap.swift` too, and its lift L5, added later, changes what a command does
    during a sweep. The test counts can move. Nothing notices a shared change after the check run.
  - Correction: `<base>` follows the whole adoption; counts are relative to row 2; row `since-export` before the record.
  - Resolved: plan §Rulings, steps 0, 8, 10, rows 2, 11, 31b; research D10; spec §Edge Cases, §Assumptions.
- **F7. The still switch can spoil the full pass.** plan.md:288–289; quickstart.md:16–17.
  - Wrong: only the pin switch is required to be unset. Still, LitStill, Input, Guide and PersistenceStill read
    `VC_WRITE_STILLS` too. In `suites-27` they would write into the golden folder, and the Input suite would skip its
    digest comparison (`ColorVaultsInputTests.swift:804`).
  - Correction: the switch is set for `golden-27` and the write run only.
  - Resolved: plan §Checks; quickstart step 3, 5; research D11; spec §Edge Cases, exit gates.
- **F8. The second memory test repeats an existing one.** research.md:65–68; plan.md:83, 153, 268, 343–344;
  contracts/regression.md:233, 238–240.
  - Wrong: `testLifecycleRedrawsTheFirstFrame` (`ColorVaultsLitStillTests.swift:960`) already compares the frame after
    the memory warning byte for byte. The spec rejects repeats (spec.md:85–86, 441).
  - Correction: the test is dropped; the existing one is the evidence of US5 scenario 2 through `suites-27`.
  - Resolved: research D7; plan D7, §Files, row 17, hand-overs; contract §6; data-model §9; spec coverage table, US5.
- **F9. NOT RUN is promised where the runner prints nothing.** spec.md:107, 251–252, 315; plan.md:101;
  data-model.md:194.
  - Wrong: a part left out by `--only` or `--skip-simulator` gets no line (`experience_regression.py:270`).
  - Correction: NOT RUN only for a part that was asked for; the runner stays as it is.
  - Resolved: spec O4, US5 scenario 4, input schema; plan VI; data-model §9; contract §Fail-closed.
- **F10. FR-003 forbids what the shared body does.** spec.md:277–278; data-model.md:60–62.
  - Wrong: "MUST NOT repeat the cases of the save suite", but `flippedByteProblems` always flips three positions that
    the save suite has.
  - Correction: each save alteration adds a case the suite lacks; the repeats are accepted.
  - Resolved: spec FR-003; data-model §3.
- **F11. Nine or ten alterations.** spec.md:275, 335, 454; research.md:23, 26.
  - Wrong: the lead ruled that the tenth, a changed contrast, proves D2; the spec still says nine.
  - Correction: ten everywhere. Resolved: spec FR-003, SC-002, exit gates; research D2, D3.
- **F12. The digest scenario describes another change.** spec.md:161–162.
  - Wrong: "a catalog with one changed byte"; the shared body flips a digit of the expected digest (data-model.md:38).
  - Correction: the scenario follows the test. Resolved: spec US1 scenario 4.
- **F13. Two statements about the check sentence.** spec.md:259–260; data-model.md:167; contracts/regression.md:216–217.
  - Wrong: "The transcript records both paths"; the contract says that nobody calls the input model's sentence.
  - Correction: the panel's sentence only. Resolved: spec §Edge Cases; data-model §7; contract §5.
- **F14. Two digest domains without a word.** spec.md:56; data-model.md:142–143.
  - Wrong: `r03-g16.color-vaults.v2` and `r03-g16.color-vaults` look like a contradiction.
  - Correction: the first is written by the core, the second starts the builder. Resolved: data-model §7.
- **F15. The coverage table is not exact.** spec.md:127, 129–130.
  - Wrong: "12 grids" are 13 (12 cases, the tube at two beats); the pinned lit stills of the Input suite and the
    lifecycle test are missing. Correction and Resolved: spec §Coverage today.
- **F16. `SHA256SUMS: ok` can come from one folder only.** plan.md:266.
  - Wrong: the freshly drawn folder has no such file. Correction and Resolved: plan row 15.
- **F17. The session has no "first card".** spec.md:209.
  - Wrong: cv-001 is not a card level; the first is cv-021 (`ColorVaultsProgress.swift`, `cardIDs`). It was also open
    whether the session sends guide records.
  - Correction: "first instruction"; no guide record is sent. Resolved: spec US4; data-model §7; contract §5.
