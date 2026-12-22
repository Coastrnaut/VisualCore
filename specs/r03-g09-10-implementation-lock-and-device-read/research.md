# Research: R03-G09-10 — Polar Waveglass packaging

All items resolved 2026-12-22 from the repository: read-only inspection, the bundled curriculum, and a read-only
comparison of the eight earlier round-three games' presenters, entry points, scenario-move files, schema examples,
presenter, fault, shell and scenario tests and app candidate and UI tests. No NEEDS CLARIFICATION remains.
R03-G08-10's research is the model; where a decision is the same it is restated briefly. Line numbers are of the tree
at commit `d0649bd17`. Everything not yet built is a proposal.

## R1 Candidate registration, not integration

- **Decision:** link Polar Waveglass's three products into the app target and list it in
  `ExperienceRegistry.candidates` (empty today, `Apps/VisualCore/App/ExperienceRegistry.swift:219`; Phase Prism is
  integrated, `phasePrism` at lines 223–240); X-R03-G09's follow-through moves it to `all` and flips `available`.
- **Finding:** `Apps/VisualCore/Tests/Unit/AppModelTests.swift:139` uses `r03-g09.polar-waveglass` as the synthetic,
  unregistered debug candidate (comment lines 136–138). Once Polar Waveglass is registered that test would collide;
  the synthetic id and its comment move to the next unregistered catalog row, `r03-g10.standing-wave-garden`
  (`Catalog/experiences.json`: premium, puzzle, order 60, `available` false; named by neither
  `Catalog/registrations.json`, `project.yml` nor the registry), as R03-G08-10 moved it (commit `c8e420fd7`).
- **Rationale:** `verify_experiences.py` opens experiences through their registration and scenario manifest; the
  eight earlier games took the same path.
- **Alternatives:** link only at X (nothing to verify); integrate now (a premium experience available before its
  gate). Rejected.

## R2 Read-only copy check (Clarifications Q1; owner reuse ruling 2026-12-03)

### Method

Polar Waveglass's packaging files do not exist yet; the files it would be modelled on are Phase Prism's (PP), so the
check compares PP's files with the seven games before it (HH Harmonic Helix, RC Ripple Clockwork, PS Prism Symphony,
HA Harmonic Archipelago, CAS Color Alchemy Spires, GL Gradient Locksmith, BF Bessel Fountain) role by role, and reads
every PP body Polar would otherwise copy. Roles under `Packages/ExperiencesRound03/<Game>/`:
`Experience/<Game>Presenter.swift`, `Experience/<Game>Experience.swift`, `Scene/<Game>Scenarios.swift`,
`Scene/<Game>SchemaExample.swift`, `ExperienceTests/<Game>PresenterTests.swift`, `<Game>FaultTests.swift`,
`<Game>ShellTest.swift` and `SceneTests/<Game>ScenarioTests.swift`; plus the app's
`Apps/VisualCore/Tests/Unit/<Game>CandidateTests.swift` and `Apps/VisualCore/Tests/UI/<Game>/<Game>UITests.swift`.
Comments and blank lines dropped, whitespace collapsed, each game's names, type prefixes, level prefix and id replaced
by one placeholder; a line counts as shared when it lies in a window of 8 consecutive normalized lines found in two or
more games of the same role. A shared window is only a candidate: each was read to tell game-independent logic from
game-typed glue over existing shared pieces. (The rename lists differ slightly from R03-G08-10's, so a few counts of
the older games differ from its table by up to 19 lines; the conclusions do not depend on them.)

### Measures (normalized code lines inside shared windows / all normalized lines)

| Role | HH | RC | PS | HA | CAS | GL | BF | PP |
|---|---|---|---|---|---|---|---|---|
| Presenter | 91/500 | 153/566 | 180/530 | 278/586 | 317/677 | 388/577 | 440/616 | 406/675 |
| Entry point | 20/20 | 20/20 | 20/20 | 20/20 | 20/20 | 20/20 | 20/20 | 20/20 |
| Scenario moves | 21/187 | 42/198 | 30/214 | 36/242 | 42/282 | 50/219 | 47/293 | 51/249 |
| Schema example | 9/9 | 9/9 | 0/9 | 9/9 | 0/9 | 9/9 | 9/9 | 9/9 |
| Presenter tests | 44/105 | 52/149 | 43/138 | 77/170 | 82/192 | 72/135 | 73/148 | 62/167 |
| Fault tests | 17/176 | 17/168 | 55/170 | 55/189 | 104/219 | 127/184 | 132/197 | 119/212 |
| Shell test | — | — | — | — | — | 44/72 | 51/83 | 52/97 |
| Scenario tests | 30/74 | 53/68 | 59/69 | 63/71 | 51/80 | 63/80 | 66/97 | 59/252 |
| App candidate tests | 142/146 | 152/153 | 152/153 | 153/154 | 153/154 | 153/154 | 153/154 | 152/157 |
| App UI test | 112/188 | 148/201 | 148/196 | 138/206 | 155/212 | 154/209 | 156/220 | 149/236 |

### What Polar would copy, read in full

- **PP scenario moves (`PhasePrismScenarios.swift`, 533 lines):** the shared windows are imports, the
  `ArchivedScenarioMoves` forwarding, the `inputGap` reads and the B3 `reached` closure (all over shared pieces). The
  one game-independent body Polar needs and no shared piece holds is the open-ended Failure analog `fail()` (lines
  477–505): at start and unsolved there, C5 `firstUnsolvedPair`, S2 `sendAlternating` over the moves left,
  `play.commit` accepted with no outcome and the game's open-commit state, then the pair's move refused with the
  budget code. Its only game parts are the pairs, the judge, the command, the remaining count, the "left open" test
  (`PrismPlayState.outcome` is `.failedCommit`) and the code. Polar's play has the same shape: a non-solving commit
  is `.failedCommit(PolarJudgement)` and play stays open (`Core/PolarWaveglassPlay.swift:181`, `hasEnded` false).
- **PP scenario tests (`PhasePrismScenarioTests.swift`, 356 lines; 252 normalized, of which 59 shared):** two
  bodies exist in PP only and Polar would copy them whole: `theFailureRowsEndOpenWithTheBudgetSpent` (lines 213–262:
  the seven Failure rows, no outcome, no `level-failed`, at least one accepted commit, the last action a move control
  refused with the budget code right after a commit; only the pp-001 end move is game data) and
  `theInjectionsAreRefusedWithTheirCodes` (lines 265–328: the four injecting fault kinds, the last 1 or n action
  entries of each case, a shape and an expected code per entry, no outcome; the shapes and codes are game data).
- **App candidate tests (`PhasePrismCandidateTests.swift`, 217 lines):** 152 of 157 normalized lines shared, the
  eight files differing only in the id, the core type, the opening level, the scenario count and the candidate or
  integrated state (registration, scenario manifest validity, catalog with and without `-vcCandidates`, the
  entitlement refusal, the purchase opening). Game-independent.
- **App UI tests (`PhasePrismUITests.swift`, 372 lines):** the helper block after line 188 (`control`, `reading`,
  `summary`, `statusText`, `messageText`, `guideText`, `solvedShown`, `wait`, `open`, `waitForFirstFrame`,
  `controlsList`, `reveal`, `button`, `commit`, `attachScreenshot`) is repeated in every game under its panel prefix;
  the press plan (`plan(_:)`, `chooseChamber`, `stepButton`, …) is game data.
- **PP presenter (1,131 lines):** the windows shared with BF (lines 141–195 key types, 387–413 compile path,
  445–496 draw path, 844–866 `deliver` tail, 900–939 `present`/`send`) are calls into `TierSnapshotCache`,
  `LevelSceneCacheSlot`, `LitEffectSlot` B1, `PuzzleMessenger`, `PuzzleCoreParts.presenterRefusal`, every argument a
  game-typed member (snapshot key, interaction, input view, feedback enum, comfort mapping, look table). Glue.
- **Entry point (46 lines):** 20 of 20 normalized lines equal after renaming in all eight; the registry names each
  game's `make` and the shell is generic over the presenter type; per game by the spec (Clarifications Q1).
- **Fault and shell tests:** one-line calls into `FaultChecks` and the shell kit with game-typed fixtures. Glue.

### Lifts (proposals)

| Lift | New shared piece | Module | Replaces | Users |
|---|---|---|---|---|
| D1 | `ScenarioScript.failOpenOnFirstUnsolvedPair` | VisualCoreExperience | PP Scenarios 485–505 | PP, PW |
| D2 | `ArchivedScenarioChecks.openFailureRows` | VisualCoreTestSupport | PP ScenarioTests 213–262 | PP, PW |
| D3 | `ArchivedScenarioChecks.injectionResults` | VisualCoreTestSupport | PP ScenarioTests 265–328 | PP, PW |
| D4 | `CandidateRegistrationChecks` | app unit tests | ≈ 150 lines in each of 8 files | 8 games, PW |
| D5 | `PuzzlePanelUI` | app UI tests | ≈ 120 lines in each of 8 files | 8 games, PW |

Files (proposals): D1 `Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Open.swift`; D2, D3
`Packages/VisualCore/Sources/VisualCoreTestSupport/ArchivedScenarioChecks+Open.swift`; D4
`Apps/VisualCore/Tests/Unit/CandidateRegistrationChecks.swift`; D5 `Apps/VisualCore/Tests/UI/PuzzlePanelUI.swift`.

- **D1, the Failure-analog lift (named by the spec "the open-ended Failure analog"):** a mutating `ScenarioScript`
  member with B2's argument shape plus `leftOpen: (Core) -> Bool` and `exhaustedCode`. It sends exactly what PP's
  `fail()` sends today, in the same order and steps: `sendAlternating(command(move), command(back), count:
  remaining, firstSteps: 1)`, `send("play.commit", expect: .accepted)` (1 step), then `send(move, expect:
  .refused)` (1 step), with `require` on `atStart`, `!startSolved`, `core.outcome == nil`, `leftOpen(core)` and the
  refusal code. Adopters: Phase Prism (its `fail()` becomes one call; `PhasePrismScenarios.budgetExhaustedCode` and
  the pair choice stay game code) and Polar Waveglass. The other seven games do not adopt it: their Failure analog
  ends `level-failed` (B2 `failOnFirstUnsolvedPair`, S2 `spendAndFail`, S3 `failByPatterns`), which their types
  require. **Proof:** Phase Prism's `scenario-manifest.json` regenerated with `UPDATE_SCENARIO_MANIFEST=1` is
  byte-identical (`git diff --exit-code`), every PP scenario test passes with the same names, and a unit test plays
  the lift next to a verbatim copy of PP's former body on a test counter core and compares entries, steps, cores and
  digests. Rejected: keeping it as game code in a second game (two users make it a lift; owner ruling); folding it
  into B2 with a flag (changes a shared signature three games call).
- **D2:** returns `(rows: Int, problems: [String])` for the rows whose archived condition is "Failure"; issue texts
  are PP's word for word ("<name> missing", "<name> outcome <o>, expected none", "<name> expects level-failed",
  "<name> commit refused: <r>", "<name> has no commit", "<name> has no action", "<name> ends on <c>, not a dial
  move", "<name> last move <r>, expected <code>", "<name> refused move follows <c>, not play.commit"). The pp-001
  end-move check (12 lines) and `#expect(rows == 7, …)` stay in each game's test. Adopters PP, PW.
- **D3:** the game passes, per fault kind, the number of trailing injected entries and a judge
  `(kind, index, action) -> (shape: Bool, expected: String)`; D3 walks the 50 cases, finds each scenario, takes the
  trailing entries and records PP's texts ("<name> missing", "<name> has <n> actions, expected at least <k>",
  "<name> injection <i>: <control> <values>", "<name> injection <i> <result>, expected <code>", "<name> declares an
  outcome after its injections"). Returns `(cases: Int, problems: [String])`; `#expect(cases == 8, …)` stays in the
  game test. Adopters PP (counts 1, 1, 1, 3), PW (1, 1, 1, 2).
- **D4:** an app unit-test helper (the app test target is the only place code using `@testable import VisualCoreApp`
  can be shared; it is not a package, so it is no API-baseline item): given the id, the core type's action ids and
  schema, the opening id, the scenario count and the state (`.candidate` or `.integrated`), it runs the registration,
  manifest, catalog (with and without `-vcCandidates`), entitlement-refusal and purchase-opening checks the eight
  files hold, through `XCTAssert…` with the same messages. Every test method stays in its file with its name; each
  body becomes one call. Adopters: the eight earlier games (`.integrated`) and Polar Waveglass (`.candidate`).
- **D5:** a UI-test helper parameterized by the panel prefix (`pp.`, `pw.`, …) and the experience's tile id, holding
  the helper block listed above; each game keeps its press plan and its button identifiers. Adopters: the eight
  earlier games and Polar Waveglass; each UI test keeps its one test method and name.

### Guards (byte-identical or unchanged)

- D1: Phase Prism's manifest byte-identical; the seven other manifests are not touched by D1 (they do not call it)
  and are regenerated and diffed anyway (eight-game filter).
- D2, D3: PP's scenario tests keep their names, counts and issue texts (a failure message may move into the helper,
  its text unchanged).
- D4, D5: each app test class keeps its methods and names; the app-unit and UI chunk enumeration (`xcodebuild_app.py`
  test listing) shows the same tests before and after; the eight UI chunks `k4`, `l4`, `m4`, `n4` … `n8` pass on
  sim-27.2.
- Package manifests: Phase Prism's is renewed with `--write` for `Scene/PhasePrismScenarios.swift` and
  `SceneTests/PhasePrismScenarioTests.swift` only (curriculum digest, shader pins and scenario-manifest hash
  unchanged); no other game's package file changes (D4, D5 are app files outside every package manifest).
- Saves and pins: no Core, Save, shader or golden-frame file is touched by any lift.

### Not lifted, with reasons

Each item: the piece, then the reason.

- Presenter glue (`describe`, `showGuide`, `requestHint`, `present`, `acknowledge`, `pointer`, `init`, the draw
  path): one call into a shared piece, every argument a game-typed member.
- A generic presenter (associated core, interaction, input view, feedback, look and drawing): deferred since
  R03-G05-10, kept by R03-G07-10 and R03-G08-10 R2; nine presenters and their suites re-proved for no behaviour.
- Entry point (20 × 8): per game by the spec; the registry names each `make` and the shell is already generic.
- Schema example (9 × 8): already the S4 `SchemaOneExampling` defaults; the three statics are data.
- Scenario-move tables (`command`, `inverse`, `nudge`, the injections, `moves`): game-typed, one conditional
  conformance per game.
- Fault and shell tests: calls into `FaultChecks` and the shell kit with game fixtures.
- Registry entry, registrations row, package-manifest row, device rows, regression settings, script-test classes:
  data rows on shared tables (`ExperienceRegistration`, `EXPERIENCES`, `Settings.for_game`,
  `RoundThreePackageManifestChecks`, `RoundThreeDeviceRowsChecks`, `GameRegressionScriptCase`).

- **Alternatives:** a ninth copy of D1 … D5 (owner reuse ruling); lifting D4 and D5 into a package (they need the
  app module and XCUITest). Rejected.

## R3 Scenario set and level reach

- **Decision:** 141 scenarios on the shared `ArchivedScenarioBuilder` over `PolarWaveglassScenarios:
  ArchivedScenarioMoving`, with `ArchivedScenarioPlan(gameCode: "R03-G09", levelPrefix: "pw", seeds:)` and the 80
  archived seeds verbatim (round3.md lines 10547 … 10626), cases F001 … F050 (lines 10631 … 10680). Row r on level
  (r − 1) mod 5 + 1, case f on (f − 1) mod 5 + 1 after 9 · f ticks. Every seed opens pw-001 (R03-G09-08) and the
  checked restore refuses a locked level, so only pw-001 … pw-005 are reached (`reachableLevels` 5).
- **Curriculum facts (checked 2026-12-22, `Core/Resources/PolarWaveglassCurriculum.json`, schema 1, 100 entries,
  digest `c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b`, no `certifiedImpossible` level):**

| Level | Lens 0 (petals allowed / amplitude allowed / twist) | Gates | Budget | Witness | Palette |
|---|---|---|---|---|---|
| pw-001 | [1] / [2] / 2, adjustable | 1 (spoke 0, 78 … 82) | 6 | `lens0.twist −1` × 2 | moonglass |
| pw-002 | [1] / [1, 2, 3, 4] at 1 / 5, fixed | 1 | 6 | `lens0.amplitude +1` × 2 | tidepool |
| pw-003 | [1] / [1 … 4] at 3 / 7, fixed | 1 | 5 | `lens0.amplitude +1` | aurora |
| pw-004 | [5] / [1 … 4] at 4 / 4, fixed | 5 | 5 | `lens0.amplitude +1` (4 → 1, cyclic) | ember |
| pw-005 | [3] / [2] / 14, adjustable | 3 | 5 | `lens0.twist +1` | tidepool |

  Largest: 4 lenses, 12 witness moves, budget 14; palettes moonglass 23, tidepool 25, aurora 20, ember 17, nacre 15.

### R3a Polar Waveglass's analogs (Clarifications Q2)

f = the level's first witness move as a command (`polar.<dial> [i, d]` for `lens<i>.<dial>` with direction d);
f⁻¹ the same dial with −d; w = the witness moves at steps 0, 1, 2, …, then `play.commit`.

| Condition | Analog |
|---|---|
| Load/reset | f, `play.restart`: the digest right after `level.open` |
| Win | w (S1 `playWitness`): `level-solved` |
| Failure | D1 over (f, f⁻¹), (f⁻¹, f): C5 picks the first whose move leaves the rim unsolved; S2 over the whole |
| | budget; `play.commit` accepted (`failedCommit`, open, no outcome); the pair's move refused |
| | `r03-g09.budgetExhausted`. Never `level-failed`. |
| Undo/redo | f, `play.undo`, `play.redo`, f⁻¹, `play.redo` refused `r03-g09.nothingToRedo` |
| Replay | w, `watch.start [L]`, `watch.step` × the kept count, one more refused `r03-g09.watch-end`, `watch.stop` |
| Gesture | w's moves 1 step apart (`max(gap, 1)`: the play refuses a tick at or below its last, `staleTick`) |
| Accessibility | `settings.clues [1]`, `hint.next`, then w |
| Graphics | w; the probes of `PolarWaveglassFrameProbes` |
| Performance | f and f⁻¹ alternately while the budget allows (B2 `sweepFirstPair`), then 30 idle steps |
| Privacy | `settings.tutorial` 0 and 1, `settings.clues` 0, 1, 2: play part unchanged |
| Backgrounding | f, idle steps: digest unchanged |
| iOS compatibility | w through C4 by (lens, dial: petals 0, amplitude 1, twist 2), B3 `orderedIfLegal`, `play.commit` |

Failure per level (computed from the table above; the builder's `require` proves each while building): pw-001 f
(twist 2 → 1) unsolved, pair (f, f⁻¹), six alternations end on twist 2; pw-002 f (amplitude 1 → 2, target 3)
unsolved, pair (f, f⁻¹), six end on amplitude 1; pw-003 … pw-005 f solves, so the pair is (f⁻¹, f) and five
alternations end on f⁻¹'s setting (amplitude 2, amplitude 3, twist 13). Every end setting is a non-target setting of
a level with one solving setting, so the commit never solves.

Injections (l = f's lens, 0 on pw-001 … pw-005): zero tick `polar.<f's dial> [l, 2]` (`action.out-of-range`); NaN
payload `polar.<f's dial> [l, 0.5]` (`r03-g09.not-whole`); negative parameter `polar.<f's dial> [−1, 1]`
(`action.out-of-range`); excess object index `polar.<f's dial> [4, 1]` (`action.out-of-range`, lenses 0 … 3) and
`polar.<f's dial> [n, 1]` with n the level's lens count (`r03-g09.unknownControl`; n = 1 on every reachable level).

Rejection scenario on pw-001 (pins refusals only): out-of-range values of the three dial controls (lens 4, lens −1,
direction ±2), fractional values (`r03-g09.not-whole`), wrong value counts, `polar.petals [0, 1]` and
`polar.amplitude [0, 1]` (`fixedDial`: allowed lists of one entry), `polar.twist [0, 0]` (`badDirection`),
`polar.twist [1, 1]` (`unknownControl`), `nothingToUndo`, `nothingToRedo`, a locked `level.open`
(`r03-g09.locked`), `watch.start` without a kept solution (`r03-g09.no-solution`). Left out with reasons (C2
`leftOut`): `budgetExhausted` (pinned by the Failure analog), `levelEnded` (needs a solved level), `staleTick` (the
engine stamps the step index). Unlike Phase Prism (`lastTick` 0 at its opening, hence its one idle step before the
play refusals), Polar's opening tick is `nil` (`PolarWaveglassPlay.tick: Int?`, line 222; R03-G09-08 save step
"tick null") and every scripted action is sent after at least one step, so no idle step is copied.

- **Rejected:** `failOnFirstUnsolvedPair` or `spendAndFail` (both require `level-failed`); marking a level
  impossible (changes the sealed curriculum); scenarios on archived level numbers (locked).

## R4 Schema-1 example (Clarifications Q3)

- **Decision:** `PolarWaveglassExperienceCore: SchemaOneExampling` in `Scene/PolarWaveglassSchemaExample.swift`: id
  `r03-g09.polar-waveglass`, seed 0, payload `PolarProgress.fresh.encoded()` (`PolarProgress` is
  `LevelProgress<PolarLevelRules>`, `Core/PolarWaveglassProgress.swift:40`), the object
  `PolarWaveglassSave.migrateOneToTwo` accepts; restores to pw-001 at its start, digest equal to a fresh
  preparation's. Registered with `schemaOneMigrationExample()` as Phase Prism's entry does.
- **Rationale:** the app's X follow-through restores one example per older schema (lesson of X-A17).

## R5 Package manifest

- **Decision:** one row `r03-g09.polar-waveglass` in `EXPERIENCES` of `scripts/check_package_manifest.py` (after
  `r03-g08.phase-prism`, line 181): package `Packages/ExperiencesRound03/PolarWaveglass`, scenario manifest
  `PolarWaveglass/scenario-manifest.json`, curriculum `PolarWaveglass/Core/Resources/PolarWaveglassCurriculum.json`
  (digest above), `shader_source` `PolarWaveglass/ExperienceTests/PolarWaveglassGoldenFrameTests.swift`,
  `shader_table` `pins`, `shader_names` `vertex`, `backdrop-vertex` and 17 `polar-waveglass-<part>.frag` (parts
  `frame`, `shards`, `disk`, `lenses`, `gates`, `rim`, `backdrop`, `lenses-highlight`, `gates-highlight`,
  `shards-highlight`, `rim-highlight`, `shards-clue`, `gates-clue`, `rim-clue`, `shards-clue-highlight`,
  `gates-clue-highlight`, `rim-clue-highlight`), output `docs/apps/polar-waveglass/package-manifest.json`.
- **Checked:** `PIN_TABLE` (line 198) with name `pins` matches the table at `PolarWaveglassGoldenFrameTests.swift:68`
  and neither the tuple label at line 190 (`(pins: [String: String]?, …`: `?` after `]`) nor the local
  `let pins: [String: String] = GoldenManifest.alterationPins(…)` at line 268 (no `[` after `=`); `PIN_ENTRY` accepts
  `.` and `-`. So the row is an addition only. The script tests gain `PolarWaveglassPackageManifestCheckTests`
  (`RoundThreePackageManifestChecks`) with the 19 names in `ROUND_THREE_SHADER_NAMES` (line 10427), a foreign pin name
  (`phase-prism-frame.frag`) refused and the local decoy not read. Tracked files today: 74; 84 after this feature
  (10 new: 3 Scene, 2 Experience, 1 SceneTests, 3 ExperienceTests, the scenario manifest).
- **Alternatives:** renaming the sealed R03-G09-09 table (edits a sealed test). Rejected.

## R6 Device rows (Clarifications Q4)

- **Decision:** PW-D1 … PW-D8 as in the Clarifications on D1, D2, D3 (PW-D3 on D3 only, D3 stays on iPadOS 26.5);
  scenarios: the nine standard ones, `full-playthrough`, `hero`. `check_device_rows.py` derives the manifest, the
  spec directories and the six open tasks (T-R03G0904-020, T-R03G0905-020, T-R03G0906-029, T-R03G0907-024,
  T-R03G0908-023, T-R03G0909-043) from the experience id; no script change (the spec's checked failure today is
  "missing definition docs/apps/polar-waveglass/device-rows.json"). Script tests gain
  `PolarWaveglassDeviceRowsCheckTests` (`RoundThreeDeviceRowsChecks`, row prefix `PW`, step `device-rows-r03-g09`).

## R7 Presenter

- **Decision:** `PolarWaveglassPresenter` in Phase Prism's shape on the shared pieces (Clarifications Q1):
  `LitEffectSlot<…, PolarWaveglassLitDrawing, …>` with B1's five frame steps, `WarmProgramSet` over the 17 programs
  of `PolarWaveglassShaders.programOrder` (line 208), `TierSnapshotCache` of `PolarSceneSnapshot` keyed by level and
  setting (slot key adds selection, pending step, highlight and tier), `LevelSceneCacheSlot` of `PolarSceneCache`,
  `PuzzleStatusMirror` with lens, gate, shard and crest rows, `PuzzlePanelScaffold` (prefix "pw."; rows: lens
  pickers `pw.choose-lens.<i>`, dial pickers `pw.choose-dial.<dial>`, `pw.picked`, step `pw.step-minus` and
  `pw.step-plus`, by buttons; contracts/api.md), `PuzzleSummaryText` (prefix "Polar Waveglass."),
  `GuideTutorialState<PolarTutorial>` (tutorial levels pw-001, pw-002, `PolarTutorial.tutorialLevels`),
  `PuzzleGuideWiring`, `PuzzleMessenger.sendMoves`, `PuzzleCoreParts.refusedCopy` / `index` / `presenterRefusal`,
  `CueLog`, `GuideCelebrationClock`, `PuzzleHintSearch`. Game parts: `PolarWaveglassInputView`
  (`SceneInteractionView<PolarWaveglassInteraction>`, Experience line 77) in a `HostedUIView` through
  `SingleViewHost.installInput`, `PolarWaveglassGuideView` (= `GuidePanelView`), `PolarWaveglassLevelListView`
  (= `LevelListView<PolarLevelRules>`), `PolarWaveglassInputMap.refusalText`, `PolarComfortMapping` (`cue`, `beat`,
  `notice`), `PolarInputSettings.standard.highlightGain` (0.5), the palette `WaveglassPalette` of the level's
  curriculum entry. `PolarWaveglassLitDrawing: LitFallbackReporting` exists (line 693); the seams
  `failSetupForTesting` and `failAfterBuildsForTesting` exist; no drawing file changes.
- **Finding (package dependency):** `PolarWaveglassExperience` (`Package.swift` 119–139) and
  `PolarWaveglassExperienceTests` (140–163) do not depend on `VisualCoreExperienceHost`; both gain
  `.product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering", condition: .when(platforms: [.iOS]))`,
  as Phase Prism's targets did (line 240). The conformances need no edge (R10).
- **Tick rule:** the presenter tests' kit uses C6 `actionGap: 1` (Polar refuses a tick at or below its last, as
  Phase Prism does; `PhasePrismShellTest.swift:43`).

## R8 UI test

- **Decision:** launch with `-vcCandidates -uitestEntitlement premium`, open Polar Waveglass by its tile id, wait for
  the first-frame probe, solve pw-001 with panel buttons (`pw.choose-lens.0` "Choose Lens 1",
  `pw.choose-dial.twist`, `pw.step-minus` twice, `pw.commit`; the witness is `polar.twist [0, −1]` twice), read
  "Solved", on the D5 helper. A unit test (D4, `.candidate`) opens without the entitlement (`.refused(.notEntitled)`)
  and finds it absent without `-vcCandidates`. UI chunk key `n9`: unused (`scripts/release_check.py` `UI_CHUNKS` lines
  333–401 end at `n8`; no `n9` in `scripts/`), added to `UI_CHUNKS` and `SERIAL_CHUNKS` (line 405).
- **Rationale:** button taps, never segmented pickers or timed drags (R02-G21-09).

## R9 Fallback and resource caps

- **Decision:** the lit drawing's `fallbackReason` path hands drawing to `PolarWaveglassGeometryDrawing`; a presenter
  test forces it through `PresenterChecks.forcedLitFallback` (`failAfterBuildsForTesting`) and checks the digest is
  unchanged and no probe is declared. Simulator caps: zero live GL objects after teardown, growth under 2 MiB over 12
  open/close cycles (`PolarWaveglassPresenterMemoryTests`), the isolated 16 MB footprint of R03-G09-09
  (12 cycles measured at +49,152 bytes there). No device number is claimed.

## R10 Opt-in conformance (Clarifications Q5)

- **Checked:** `PolarWaveglassExperienceCore` lives in `PolarWaveglass/Scene/PolarWaveglassExperienceCore.swift`
  (Scene target), holds `public private(set) var qualityTier` and `qualityTiers` 4; the Scene target depends on
  `VisualCoreExperience` (`Package.swift` line 95), where `QualityTierReading` is declared
  (`PuzzleCoreParts+Presenter.swift:199`). `PolarTutorial: PuzzleTutorialText` already exists
  (`Core/PolarWaveglassTutorial+Text.swift`, R03-G09-07).
- **Decision:** `Scene/PolarWaveglassExperienceCore+QualityTier.swift`, one empty extension; no member, digest or
  text change; no tutorial file.

## R11 Clarify findings carried into the plan

- The Failure analog is the shared D1 for Phase Prism and Polar Waveglass and never expects `level-failed`.
- `fixedDial` is reachable on pw-001 (fixed petals and amplitude) and is pinned by the rejection scenario.
- The pin table is `pins` (R5), read by the existing `PIN_TABLE`.
- CI: Polar Waveglass is already in host-test half c (`.github/workflows/ci.yml:299`, `PhasePrism|PolarWaveglass`);
  no CI filter change.
- The eight earlier games' candidate and UI tests adopt D4 and D5; this is the widest part of the gate and is
  proved by the app-unit chunk and the eight existing UI chunks on sim-27.2 with unchanged test lists.
