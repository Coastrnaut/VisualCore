# Research: R03-G08-10 — Phase Prism packaging

All items resolved 2026-12-11 from the repository: read-only inspection, the bundled curriculum, and a read-only
comparison of the seven earlier round-three games' presenters, entry points, scenario-move files, schema examples and
presenter, fault, shell and scenario tests. No NEEDS CLARIFICATION remains. R03-G07-10's research is the model; where
a decision is the same it is restated briefly. Line numbers are of the tree at commit `db63f8dda`.

## R1 Candidate registration, not integration

- **Decision:** link Phase Prism's three products into the app target and list it in
  `ExperienceRegistry.candidates` (empty today, `Apps/VisualCore/App/ExperienceRegistry.swift:217`; Bessel Fountain
  is integrated, X-R03-G07 pass); X-R03-G08's follow-through moves it to `all` and flips `available`.
- **Finding:** `Apps/VisualCore/Tests/Unit/AppModelTests.swift:138` uses `r03-g08.phase-prism` as the synthetic,
  unregistered debug candidate. Once Phase Prism is registered that test would collide with the real registration;
  the synthetic id moves to the next unregistered catalog row, `r03-g09.polar-waveglass` (`Catalog/experiences.json`
  line 2161), with its comment, exactly as R03-G07-10 moved it from `r03-g07` to `r03-g08` (commit `ca77350e7`).
- **Rationale:** `verify_experiences.py` opens experiences through their registration and scenario manifest; the
  seven earlier games took the same path.
- **Alternatives:** link only at X (nothing to verify); integrate now (a premium experience available before its
  gate). Rejected.

## R2 Read-only copy check (Clarifications Q1; owner reuse ruling 2026-12-03)

### Method

For each of the seven games (HH Harmonic Helix, RC Ripple Clockwork, PS Prism Symphony, HA Harmonic Archipelago,
CAS Color Alchemy Spires, GL Gradient Locksmith, BF Bessel Fountain) eight roles were compared under
`Packages/ExperiencesRound03/<Game>/`: `Experience/<Game>Presenter.swift`, `Experience/<Game>Experience.swift`,
`Scene/<Game>Scenarios.swift`, `Scene/<Game>SchemaExample.swift`, `ExperienceTests/<Game>PresenterTests.swift`,
`<Game>FaultTests.swift`, `<Game>ShellTest.swift` (GL and BF only) and `SceneTests/<Game>ScenarioTests.swift`.
Comments and blank lines were dropped, whitespace collapsed, and every game name, type prefix (`Helix`, `Clock`,
`Prism`, `Archipelago`, `Spire`, `Lock`, `Fountain` …), level prefix and id (`bf-`, `r03-g07` …) replaced by one
placeholder. Two passes: (a) every window of 8 consecutive normalized lines present in two or more games of the same
role; (b) every function body of 5 or more normalized lines identical in two or more games. A shared window is only a
candidate: each was read in full to tell game-independent logic from game-typed glue over existing shared pieces.

### Measures (normalized code lines; lines inside windows shared with at least one other game)

| Role | HH | RC | PS | HA | CAS | GL | BF |
|---|---|---|---|---|---|---|---|
| Presenter | 91/500 | 172/566 | 247/530 | 308/586 | 319/677 | 377/577 | 384/616 |
| Entry point | 20/20 | 20/20 | 20/20 | 20/20 | 14/20 | 14/20 | 20/20 |
| Scenario moves | 21/187 | 64/198 | 52/214 | 41/242 | 44/282 | 56/227 | 44/303 |
| Schema example | 9/9 | 9/9 | 9/9 | 9/9 | 0/9 | 0/9 | 9/9 |
| Presenter tests | 49/105 | 61/149 | 66/138 | 78/170 | 82/192 | 83/143 | 83/156 |
| Fault tests | 69/176 | 69/168 | 99/170 | 92/189 | 102/219 | 120/184 | 127/197 |
| Shell test | — | — | — | — | — | 39/72 | 39/83 |
| Scenario tests | 30/74 | 53/68 | 59/69 | 63/71 | 41/80 | 65/100 | 79/136 |

Most shared windows are stored-property declarations, imports, the `ExperienceShellKit` construction and single
calls into the shared kits (`PresenterChecks`, `FaultChecks`, `ArchivedScenarioChecks`, `PuzzleGuideWiring`,
`PuzzleHintSearch`, `PuzzleSummaryText`, `PuzzleGuideText`) whose arguments are the game's own typed members. Five
pieces are game-independent logic that Phase Prism would otherwise copy:

### Lifts

| Lift | New shared piece | Module | Replaces (file: lines, count) | Adopters |
|---|---|---|---|---|
| C1 | `ArchivedScenarioChecks.compatibilityRows` | VisualCoreTestSupport | GL ScenarioTests 109–135 (27) | GL, BF, PP |
| | | | BF ScenarioTests 152–185 (34) | |
| C2 | `ArchivedScenarioChecks.rejectionCarries` | VisualCoreTestSupport | BF ScenarioTests 130–147 (18) | BF, PP |
| C3 | `PresenterChecks.witnessWin` | VisualCoreExperienceHost | GL PresenterTests 203–216 (14); | GL, BF, PP |
| | | | BF PresenterTests 218–233 (16) | |
| C4 | `ScenarioScript.stablySorted(_:by:)` | VisualCoreExperience | GL Scenarios 312–322 (11); | GL, BF, PP |
| | | | BF Scenarios 379–393 (15) | |
| C5 | `ScenarioScript.firstUnsolvedPair` | VisualCoreExperience | the pair pick of B2 (4 lines) | B2, PP |
| | | | | (B2: GL, CAS, BF) |

C4 replaces GL's `wheelOrderTurns` and BF's `slotDialOrderSteps`; C5 is the pick inside B2's
`failOnFirstUnsolvedPair` (`ScenarioScript+Pairs.swift`), which Gradient Locksmith, Color Alchemy Spires and Bessel
Fountain (`BesselFountainScenarios.swift:561`) reach through B2.

- **C1** The iOS compatibility rows check: for the six rows whose archived condition is "iOS compatibility", the
  scenario exists, ends `level-solved`, has at least one move entry and every move entry is accepted; BF also
  requires the last action to be an accepted `play.commit`. GL and BF differ only in the move control (`lock.turn`,
  `fountain.step`), the noun in the issue text ("turn", "step") and BF's commit tail, which become parameters, so
  every issue text stays word for word. Phase Prism has two move controls (`prism.phase`, `prism.harmonic`), hence a
  set of controls. The `#expect(rows == 6, …)` line stays in each game's test.
- **C2** The rejection-coverage check: every required refusal result is carried by the `rejection` scenario, every
  left-out code is absent and has a non-empty reason, and no action is accepted. BF alone holds it; Phase Prism needs
  it with its own required and left-out lists (R3a), so a second copy is avoided. BF's `#require` on the scenario's
  presence becomes the problem "rejection missing" (only a failure message changes).
- **C3** The level-one witness win: open a shell and an offscreen host, read the witness of level 1, require it ends
  with `play.commit` and has at least two controls, win level 1 through the game's `win`, read the core's `probeValues`
  (`level` is the opening id, `solved` is "true"), require a non-blank still, close. GL and BF differ only in the issue
  noun ("turns at least one wheel", "steps at least one dial"); BF's extra check of its first witness control stays in
  BF's test on the returned controls. The probe values come in as a closure (the games pass
  `<Game>Presenter.probeValues`), so C3 has no core constraint and its tests reuse `KitPresenter` and the sample core of
  VisualCoreExperienceHostTests (analysis A2); the witness is read before the shell opens. Recorded through
  `kit.expect`, as the R03-G07-10 converge lift `PresenterChecks.moveAndBack` did; test names stay.
- **C4** A stable sort by an integer key list: moves tagged with their index, sorted by the key lexicographically,
  ties by index. GL keys by `[wheel]`, BF by `[slot, mode 0 / level 1]`; Phase Prism by
  `[kind (harmonic 0, phase 1), index]` (Clarifications Q2). The output is the same list for the same key by
  construction; a unit test compares it with both games' closures on lists with ties.
- **C5** The pair pick of B2 (`pairs.first(where: { solvesAfter($0.move) == false })`): Phase Prism's open-ended
  Failure analog needs the same pick without `spendAndFail` (no `level-failed`, Clarifications Q2). Lifted as a pure
  static so the analog does not copy shared code; `failOnFirstUnsolvedPair` calls it (its entries, steps and
  `require` calls unchanged, so GL's, CAS's and BF's manifests regenerate byte-identical). The open-ended analog itself
  stays Phase Prism game code (only one user; Clarifications Q1).

### Guards (byte-identical)

- Every test method name stays; GL's and BF's test files keep their suites and expectation counts.
- C4, C5: GL's, BF's and CAS's `scenario-manifest.json` regenerated with `UPDATE_SCENARIO_MANIFEST=1` and checked with
  `git diff --exit-code` (every entry, step count and expectation stays); the other four games' manifests too.
- C3: GL's and BF's presenter and fault suites pass on sim-27.2 and sim-26.5 with the same probes.
- Package manifests of GL and BF (and CAS only if a CAS file changes; C5 does not touch one) are renewed with
  `--write` for the edited files only; curriculum digest, shader pins and scenario-manifest hash unchanged.
- Saves and pins: no Core, Save, shader or golden-frame file is touched by any lift.

### Not lifted, with reasons

| Piece (normalized lines × games: places) | Reason |
|---|---|
| `describe` 22 × 2: GL Presenter 599–620, BF 660–681 | glue: one `PuzzleSummaryText.compose` call and the mirror |
| `showGuide` 10 × 2: GL 624–633, BF 685–694 | one `PuzzleGuideText.show` call over the presenter's members |
| `requestHint` 15 × 3: CAS 977–991, GL 856–870, BF 943–957 | one `PuzzleHintSearch.requestNext` call, typed closures |
| `present` 11 × 2: GL 777–787, BF 855–865 | loop over the game's feedback enum and comfort mapping |
| `acknowledge` 9 × 4: PS 758–766, HA 808–816, GL 844–852, BF 929–937 | `GuideTutorialState.acknowledge` plus the |
| | game's sentence and `showGuide` |
| `pointer` 9 × 4: HA 645–653, CAS 751–759, GL 666–674, BF 729–737 | the game's interaction, snapshot and `deliver` |
| `init` 12 × 3: RC 245–257, PS 248–259, HA 265–277; 9 × 2: GL 278–286, BF 303–311 | one `PuzzleGuideWiring.wire` call |
| `follow` 6 × 5, `shedCaches` 5 × 5, `cancelPointers` 5 × 5, `teardown` 5 × 3, `programSources` 6 × 3, | under 8 |
| `reading` 6 × 3, the watch pair of `describe` 3 × 6, the refusal-code parse 4 (GL, BF; CAS: no prefix test) | lines |
| scenario files: `catalogEntry` 5 × 5, the opening 5 × 3, `playInput` 7 game-independent of 15 (GL, BF), | under 8 or |
| the `moves` table (one conditional conformance per game, R03-G07-10 R2) | per game |
| entry points 20 × 7 (ids, names, factory types); schema examples 9 × 7 (already on `SchemaOneExampling`) | per game |
| fault tests: helper blocks of GL, CAS, BF (`inputView(for:)` 9, `pureActions` 6, `twist`, `step`) | typed or <8 |
| shell tests GL/BF 39 shared lines: kit construction, probe constants, witness struct init | game types |

The presenter glue rows share one cause: each body is calls into shared pieces whose every argument is a stored
member of a game type (mirror, guide view, canvas interaction, input view, tutorial, hint search, comfort mapping).
Lifting them needs a presenter protocol with associated types for the core, interaction, input view, feedback, look
and drawing, and adoption by all seven presenters; R03-G05-10 deferred it and R03-G07-10 R2 kept the deferral for the
`deliver` tail. Nothing in Phase Prism changes that, so the deferral stands. A lift with only Phase Prism as user (the
open-ended Failure analog, its injections, its first-witness lookup by `moves`) stays game code (Clarifications Q1).
The specify-time note "shell test, all differing" is refined: 39 of BF's 83 shell-test code lines match GL's after
renaming, all of them declarations of game-typed constants and the witness struct's initialiser; no lift follows.

- **Alternatives:** an eighth copy of C1 … C5 (owner reuse ruling); a generic presenter now (seven presenters and
  their suites re-proved for no behaviour; deferred). Rejected.

## R3 Scenario set and level reach

- **Decision:** 141 scenarios on the shared `ArchivedScenarioBuilder` over `PhasePrismScenarios:
  ArchivedScenarioMoving`, with `ArchivedScenarioPlan(gameCode: "R03-G08", levelPrefix: "pp", seeds:)` and the 80
  archived seeds verbatim (round3.md lines 9482 … 9561), cases F001 … F050 (lines 9566 … 9615). Row r runs on level
  (r − 1) mod 5 + 1, case f on (f − 1) mod 5 + 1 after 9 · f ticks. Every seed opens pp-001 (R03-G08-08) and the
  checked restore refuses a locked level, so only pp-001 … pp-005 are reached (`reachableLevels` 5).
- **Curriculum facts (checked 2026-12-11 from `Core/Resources/PhasePrismCurriculum.json`, 100 entries):** pp-001 1
  chamber (adjustable), 1 packet allowed [1], 0 traps, budget 5, witness `chamber.0 +1`; pp-002 2 adjustable chambers,
  budget 6, witness `chamber.0 +1`, `chamber.1 −1`; pp-003, pp-004, pp-005 1 adjustable chamber, budget 5, witness
  `chamber.0 −1`; each one solving setting; first fixed chamber pp-022; first packet with more than one allowed
  harmonic pp-041; the largest level 9 chambers, 3 packets, 6 traps; the longest witness 10 moves; the largest budget
  12.

### R3a Phase Prism's analogs (Clarifications Q2)

f = the level's first witness move as a command (`prism.phase [c, d]` for `.chamber(c)`, `prism.harmonic [p, d]` for
`.harmonic(packet: p)`); f⁻¹ the same dial with −d; w = the witness moves at steps 0, 1, 2, …, then `play.commit`.

| Condition | Analog |
|---|---|
| Load/reset | f, `play.restart`: the digest right after `level.open` |
| Win | w (S1 `playWitness`): `level-solved` |
| Failure | pairs (f, f⁻¹), (f⁻¹, f); C5 picks the first whose move leaves the crystal unsolved; S2 `sendAlternating` |
| | over the whole remaining budget; `play.commit` accepted (`failedCommit`, open, no outcome); the pair's move |
| | once more, refused `r03-g08.budgetExhausted`. Never `level-failed`. |
| Undo/redo | f, `play.undo`, `play.redo`, f⁻¹, `play.redo` refused `r03-g08.nothingToRedo` |
| Replay | w, `watch.start [L]`, `watch.step` × the kept count, one more refused `r03-g08.watch-end`, `watch.stop` |
| Gesture | w's moves 0 steps apart, `play.commit`: `level-solved` |
| Accessibility | `settings.clues [1]`, `hint.next`, then w |
| Graphics | w; the backdrop probes |
| Performance | f and f⁻¹ alternately while the budget allows (B2 `sweepFirstPair`), then 30 idle steps |
| Privacy | `settings.tutorial` 0 and 1, `settings.clues` 0, 1, 2: play part unchanged |
| Backgrounding | f, idle steps: digest unchanged |
| iOS compatibility | w's moves through C4 by (kind, index), B3 `orderedIfLegal` (else w's own order), `play.commit` |

On pp-001 f = `prism.phase [0, 1]` solves (the whole witness), so the Failure pair is (f⁻¹, f): `prism.phase [0, −1]`
leaves phase 0, unsolved; five alternations, the commit (open), then `prism.phase [0, −1]` refused. On pp-002 f's
own pair qualifies (one turn of two). Every timing is in engine steps.

Injections: zero tick `prism.phase [c, 2]` (direction outside −1 … 1, out of range); NaN payload
`prism.phase [c, 0.5]` (JSON has no NaN; refused `r03-g08.not-whole`); negative parameter `prism.phase [−1, 1]`;
excess object index `prism.phase [24, 1]`, `prism.phase [n, 1]` and `prism.harmonic [m, 1]` (n the level's chamber
count, m its packet count; `r03-g08.unknownControl`, out of range when m = 3); c is f's chamber.

Rejection scenario on pp-001 (pins refusals only): out-of-range values, `r03-g08.not-whole`, wrong value counts,
`prism.harmonic [0, 1]` (`harmonicLocked`), direction 0 (`badDirection`), `prism.phase [1, 1]` and
`prism.harmonic [1, 1]` (`unknownControl`), `nothingToUndo`, `nothingToRedo`, a locked `level.open` (`locked`),
`watch.start` without a kept solution (`no-solution`). Left out with reasons (C2's `leftOut`): `fixedChamber` (no
fixed chamber on pp-001 … pp-005, first at pp-022), `budgetExhausted` (pinned by the Failure analog), `levelEnded`
(needs a solved level), `staleTick` (the engine stamps the step index).

- **Rejected:** `failOnFirstUnsolvedPair` or `spendAndFail` (both require `level-failed`); marking a level impossible
  (changes the sealed curriculum).

## R4 Schema-1 example (Clarifications Q3)

- **Decision:** `PhasePrismExperienceCore: SchemaOneExampling` in `Scene/PhasePrismSchemaExample.swift`: id
  `r03-g08.phase-prism`, seed 0, payload `PrismProgress.fresh.encoded()` (the R03-G08-07 progress object
  `PhasePrismSave.migrateOneToTwo` accepts); restores to pp-001 at its start, so its digest equals a fresh
  preparation's.
- **Rationale:** the app's X follow-through restores one example per older schema (lesson of X-A17).

## R5 Package manifest

- **Decision:** one row `r03-g08.phase-prism` in `EXPERIENCES` of `scripts/check_package_manifest.py`: package
  `Packages/ExperiencesRound03/PhasePrism`, scenario manifest `PhasePrism/scenario-manifest.json`, curriculum
  `PhasePrism/Core/Resources/PhasePrismCurriculum.json` (top-level `digest`
  `eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279`), `shader_source`
  `PhasePrism/ExperienceTests/PhasePrismGoldenFrameTests.swift`, `shader_table` `pins`, `shader_names` `vertex`,
  `backdrop-vertex` and 18 `phase-prism-<part>.frag` (parts `frame`, `cages`, `chambers`, `sources`, `rings`, `lights`,
  `backdrop`, `cages-highlight`, `chambers-highlight`, `sources-highlight`, `rings-highlight`, `cages-clue`,
  `sources-clue`, `rings-clue`, `lights-clue`, `cages-clue-highlight`, `sources-clue-highlight`,
  `rings-clue-highlight`), output `docs/apps/phase-prism/package-manifest.json`.
- **Checked:** `PIN_TABLE` (`\b{name}\s*:\s*\[\s*String\s*:\s*String\s*\]\s*=\s*\[`) with name `pins` matches the
  table at `PhasePrismGoldenFrameTests.swift:67` and not the local `let pins … = GoldenManifest.alterationPins(…)` at
  line 271 (no `[` after `=`); `PIN_ENTRY` already accepts `.` (R03-G07-10). So the row is an addition only; no regex
  change. A script test plants the `pins` table name and the local `let pins` decoy.
- **Alternatives:** renaming the sealed R03-G08-09 table to `pinnedShaderDigests` (edits a sealed test). Rejected.

## R6 Device rows (Clarifications Q4)

- **Decision:** PP-D1 … PP-D8 as in the Clarifications on D1, D2, D3 (PP-D3 on D3 only, D3 stays on iPadOS 26.5);
  scenarios: the nine standard ones, `full-playthrough`, `hero`. `check_device_rows.py` finds the manifest, the spec
  directories and the six open tasks (T-R03G0804-016, T-R03G0805-020, T-R03G0806-031, T-R03G0807-024,
  T-R03G0808-023, T-R03G0809-040) from the experience id; no script change.

## R7 Presenter

- **Decision:** `PhasePrismPresenter` in Bessel Fountain's shape on the shared pieces: `LitEffectSlot<
  PhasePrismLitDrawing>` with B1's five frame steps, `WarmProgramSet` over the 18 programs of
  `PhasePrismShaders.programOrder`, `TierSnapshotCache` of the compiled scene keyed by level, setting, selection,
  pending step, highlight, celebration and tier, `LevelSceneCacheSlot`, `PuzzleStatusMirror` with chamber, packet,
  ring and trap rows, `PuzzlePanelScaffold` (prefix "pp.", rows: chamber picker and packet picker by buttons, Phase −,
  Phase +, Harmonic −, Harmonic +), `PuzzleSummaryText` (prefix "Phase Prism.", readings from
  `PhasePrismInputMap`), `GuideTutorialState<PrismTutorial>` (tutorial levels pp-001, pp-002), `PuzzleGuideWiring`,
  `PuzzleMessenger.sendMoves`, `PuzzleCoreParts.refusedCopy` / `index` / `presenterRefusal`, `CueLog`,
  `GuideCelebrationClock`, `PuzzleHintSearch`. Game parts: `PhasePrismInputView` (already a `SceneInteractionView`,
  hence `PuzzleInputHosting`) in a `HostedUIView` through `SingleViewHost.installInput`, `PhasePrismGuideView`,
  `PhasePrismLevelListView`, the refusal words of `PhasePrismInputMap.refusalText`. `PhasePrismLitDrawing` already
  conforms to `LitFallbackReporting` (`PhasePrismLitDrawing.swift:627`); no drawing file changes.
- **Finding (package dependency):** `PhasePrismExperience` and `PhasePrismExperienceTests` do not depend on
  `VisualCoreExperienceHost` today (`Packages/ExperiencesRound03/Package.swift:117-160`); as for Bessel Fountain
  (commit `6fadcf2be`), both gain `.product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
  condition: .when(platforms: [.iOS]))`. The spec's "no `Package.swift` change" is scoped to the two conformances
  (Clarifications Q5), which stays true; this edge is the presenter's, recorded for analyze.

## R8 UI test

- **Decision:** launch with `-vcCandidates -uitestEntitlement premium`, open Phase Prism by its accessibility
  identifier, wait for the first-frame probe, solve pp-001 with panel buttons (Chamber 1 chosen, Phase +, Check; the
  witness is `prism.phase [0, 1]`), read "Solved". A unit test opens without the entitlement
  (`.refused(.notEntitled)`) and finds it absent without `-vcCandidates`. UI chunk key `n8` (unused:
  `scripts/release_check.py` ends at `n7`), added to `SERIAL_CHUNKS`.
- **Rationale:** button taps, never segmented pickers or timed drags (R02-G21-09).

## R9 Fallback and resource caps

- **Decision:** the lit drawing's `fallbackReason` path hands drawing to `PhasePrismGeometryDrawing`; a presenter test
  forces it through `PresenterChecks.forcedLitFallback` (`failAfterBuildsForTesting = partBuilds`) and checks the
  digest is unchanged and no probe is declared. Simulator caps: zero live GL objects after teardown, growth under
  2 MiB over 12 open/close cycles, the isolated 16 MB footprint of R03-G08-09. No device number is claimed.

## R10 Opt-in conformances (Clarifications Q5)

- **Checked:** `PhasePrismExperienceCore` lives in `PhasePrism/Scene/PhasePrismExperienceCore.swift` (Scene target),
  holds `public private(set) var qualityTier` (line 74) and `qualityTiers` 4 (line 108); the Scene target depends on
  `VisualCoreExperience` (`Package.swift:92`), where `QualityTierReading` is declared
  (`PuzzleCoreParts+Presenter.swift:199`). `PrismTutorial` (`Core/PhasePrismTutorial.swift:24`) declares
  `restore(step:)` (98), `instruction(progress:levelID:enabled:)` (106) and `ideaCard(levelID:progress:enabled:)` (116)
  with `PrismProgress`; the Core target depends on `VisualCoreExperience` (`Package.swift:67`, R03-G08-09).
- **Decision:** `Scene/PhasePrismExperienceCore+QualityTier.swift` and `Core/PhasePrismTutorial+Text.swift`, one
  empty extension each; no member, digest or text change.

## R11 Clarify findings carried into the plan

- The Failure analog is Phase Prism game code and never expects `level-failed`: no curriculum level is
  `certifiedImpossible`, and a non-solving commit is `failedCommit` with the play open (R3a).
- `fixedChamber` is not reachable on pp-001 … pp-005 (R3, curriculum check): left out of the manifest with its reason;
  the core tests of R03-G08-01 and 08 prove it.
- The pin table is `pins` (R5), read by the existing `PIN_TABLE` with the row's `shader_table`.
- The conformances need no `Package.swift` edge (R10); the presenter's host edge does (R7).
