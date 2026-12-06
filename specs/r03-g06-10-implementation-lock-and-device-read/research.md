# Research: R03-G06-10 — Gradient Locksmith packaging

All items resolved 2026-12-06 from the repository (read-only inspection and a read-only comparison, by two parallel
agents, of the five earlier presenters, entry points, scenario-move files, schema examples and presenter, fault and
scenario tests); no open NEEDS CLARIFICATION. R03-G05-10's research is the model; where a decision is the same it is
restated briefly.

## R1 Candidate registration, not integration

- **Decision:** link Gradient Locksmith's three products into the app target and list it in
  `ExperienceRegistry.candidates`; X-R03-G06's follow-through moves it to `all` and flips `available`.
- **Rationale:** `verify_experiences.py` opens experiences through their registration and scenario manifest; the five
  earlier games took the same path. `candidates` is empty today (Color Alchemy Spires is integrated).
- **Alternatives:** link only at X (no candidate to verify); integrate now (premium experience available before its
  gate). Rejected.

## R2 Shared presenter pieces (Clarifications Q1)

A read-only comparison (2026-12-06, two agents) of the Helix (HH), Ripple (RC), Prism (PS), Archipelago (HA) and
Spires (CAS) presenters, entry points, scenario-move files, schema examples and presenter, fault and scenario tests
found, after R03-G04-10's L1 … L11 and R03-G05-10's P1 … P8, the blocks below still copied in two to five games.
The entry points (about 30 lines of `ExperienceShell(id:presenter:)` each) hold nothing to lift.

Presenter side (VisualCoreExperience, VisualCoreExperienceHost, VisualCoreUI):

| Lift | New shared piece | Replaces | Adopters |
|---|---|---|---|
| Q1 | `PuzzleTutorialText` (the three static tutorial texts every game's tutorial enum already has) and `GuideTutorialState<T>` (step, dismissed cards; `follow`, `instruction`, `card`, `acknowledge`, `advance`) | `acknowledge`, `advanceTutorial`, the first lines of `showGuide` and `describe`, ~35 | HH, RC, PS, HA, CAS |
| Q2 | `LevelSceneCacheSlot<Cache>` (`borrow(levelID:make:_:)` with the `defer` restore, `drop()`) | `compiled` and the cache pair of `shedCaches`, ~10 | RC, PS, HA, CAS |
| Q3 | `PuzzleInputHosting` and `SingleViewHost.installInput(_:deliver:)` | the input-view swap, ~11 | PS, HA, CAS |
| Q4 | `PuzzleMessenger.sendMoves(_:port:control:send:refused:)` | the move loop of `deliver`, ~8 | HH, RC, PS, HA, CAS |
| Q5 | `PuzzleCoreParts.refusedCopy(_:core:codePrefix:refuse:)` | `rejection`, ~9 | RC, PS, HA, CAS |
| Q6 | `PuzzleCoreParts.index(_:limit:)` (the truncating 1e6 index) and `presenterRefusal(…)` | `index` and `refusalText`, ~25 | HA, CAS |
| Q7 | `LevelListView.follow(_:listed:)` | `follow(core)`'s list part, ~9 | RC, PS, HA, CAS |
| Q8 | `PuzzleGuideWiring.wire(guide:levels:acknowledge:hint:open:refused:)` | the guide and level-list wiring of `init`, 9 | HH, RC, PS, HA, CAS |

Scenario and test side (VisualCoreExperience, VisualCoreExperienceHost test-support files):

| Lift | New shared piece | Replaces | Adopters |
|---|---|---|---|
| S1 | `ScenarioScript.playWitness(_:firstSteps:gap:solvedCode:)` | the witness win loop, ~12 | HH, RC, PS, HA, CAS |
| S2 | `ScenarioScript.sendAlternating(_:_:count:firstSteps:)`, `spendAndFail(_:_:count:failedCode:)` | fail and sweep, ~8 each | PS, HA, CAS |
| S3 | `ScenarioScript.failByPatterns(control:prefix:patterns:budget:failedCode:)` | the trial-pattern fail, ~16 | HH, RC |
| S4 | `SchemaOneExampling` with default `schemaOneRestoredDigest`, `schemaOneExample`, `schemaOneMigrationExample` | the three forwarders of each SchemaExample file, ~22 | HH, RC, PS, HA, CAS |
| S5 | `ExperienceShellKit.win(_:level:witness:solvedCode:)` and `curriculumEntry(_:_:)` | `entry` and `win` of each PresenterTests file, ~13 | HH, RC, PS, HA, CAS |
| S6 | `PresenterChecks.forcedLitFallback(…)` (closure style of `FaultChecks.shaderFallbackAndRetry`) | the forced-fallback presenter test, ~30 | HA, CAS |
| S7 | `FaultChecks.keyboardHandoff(…)` (shares the tail of `accessibilityTurn`) | F024's prologue and epilogue, ~20 | HH, RC, PS, HA, CAS |

Cleanups in the same adoption: CAS adopts R03-G05-10's own P4 and P5 it re-declared (`ArchivedScenarioMoving`,
`moves`, `refuseShared` for its tail rows, which match the blocks exactly; its scenario tests on
`ArchivedScenarioChecks`, every test name kept).

- **Decision:** lift Q1 … Q8 and S1 … S7 with the CAS cleanup; Gradient Locksmith is written on all of them.
  Deferred, with reasons: the lit-frame scaffolding of `draw` (HA and CAS share ~20 lines, but the game's uniform
  calls sit between the steps and the orbit would need a type in the slot); Q3 for HH and RC (they pass the closure
  at `init` and never clear `onOutput`, so adoption would change behaviour); Q6 for RC and PS (`Int(value)` on any
  finite value differs from the truncating index for values past 1e6, so their refusal words could change; the
  latent trap beyond `Int`'s range is recorded for their own follow-up); the per-game key tables of F024. The
  presenter state class stays per game (R03-G05-10's deferral stands).
- **Guards (byte-identical):** every test method name stays (test ids and results unchanged); every scenario entry,
  step count and expectation stays (each game's `scenario-manifest.json` regenerated, `git diff --exit-code`); every
  word, identifier and probe stays (each adopting game's presenter and fault suites on both runtimes with the same
  probes); HH keeps its own hint key, `HelixComfort` and its summary; making `exampleExperienceID` public (S4) is an
  addition recorded in the API baseline.
- **Alternatives:** a sixth copy (owner reuse ruling); one generic presenter now (deferred). Rejected.

## R3 Scenario set and level reach

- **Decision:** 141 scenarios on the shared `ArchivedScenarioBuilder`: rows S001 … S080 keep their archived
  condition and title and run on gl-00((r − 1) mod 5 + 1); cases F001 … F050 likewise, with the case's tick count
  spent before the injection entry. Every seed opens gl-001 (R03-G06-08) and the shared level rules open a level only
  after the one before it is solved (or its band's opening count), and the checked restore refuses a locked level, so
  only levels reachable in at most four certified wins are scripted. The 80 archived seeds are copied from round3.md
  §R03-G06 rows S001 … S080 (lines 7352 … 7431); the fault cases from lines 7436 … 7485.

### R3a Locksmith's analogs (Clarifications Q2 and the clarify answer on the budget)

w0 = the level's first free wheel (not fixed, not geared); w = the level's certified witness turns
(`GradientLocksmithReplay.actions(for:)` as `lock.turn [wheel, direction]` at steps 0, 1, 2, …), then
`play.commit`.

| Condition | Analog |
|---|---|
| Load/reset | `lock.turn [w0, 1]`, `play.restart`: the digest right after `level.open` |
| Win | w, `play.commit`: `level-solved` |
| Failure | `lock.turn [w0, 1]` and `[w0, −1]` until the budget is spent, `play.commit`: `level-failed` |
| Undo/redo | `lock.turn [w0, 1]`, `play.undo`, `play.redo`, `lock.turn [w0, −1]`, `play.redo` refused |
| Replay | w, `play.commit`, `watch.start [L]`, `watch.step` × the kept count, one more refused, `watch.stop` |
| Gesture | w's turns 0 steps apart, `play.commit`: `level-solved` |
| Accessibility | `settings.clues [1]`, `hint.next`, then w and `play.commit` |
| Graphics | w, `play.commit`; the backdrop probes |
| Performance | `lock.turn [w0, ±1]` alternately while the budget allows, then 30 idle steps |
| Privacy | `settings.tutorial` 0 and 1, `settings.clues` 0, 1, 2: play part unchanged |
| Backgrounding | `lock.turn [w0, 1]`, idle steps: digest unchanged |
| iOS compatibility | w's turns stably sorted by wheel, `play.commit` (the turns commute: same setting, same count); |
| | a level where that fails the scenario test keeps w's own order (fixed in the manifest) |

Injections: wheel beyond range `lock.turn [6, 1]`; not-whole payload `lock.turn [w0, 0.5]` (`r03-g06.not-whole`);
negative parameter `lock.turn [−1, 1]`; direction beyond range `lock.turn [w0, 2]`; excess object count
`lock.turn [n, 1]` with n the level's wheel count (≤ 5, inside the declared range, refused by the play). The
rejection scenario: values outside the declared ranges, a fractional value, wrong value counts, a turn of a fixed
wheel (`fixedWheel`), of a geared wheel (`gearedWheel`), direction 0 (`badDirection`), nothing to undo or redo, a
locked `level.open`, watching without a kept solution (`no-solution`); never an undeclared control. Every GL-side
fault kind is "turn, idle steps" in the manifest and a named test in `GradientLocksmithFaultTests`. A rejection whose
level offers no such wheel (no geared wheel on gl-001 … 005, say) uses the first level of the reachable five that has
one, or is left out with the reason recorded in the scenario test; never invented.

## R4 Schema-1 example (Clarifications Q4)

- **Decision:** `GradientLocksmithExperienceCore.schemaOneMigrationExample()` in
  `GradientLocksmithSchemaExample.swift` on the shared `SchemaOneExample.migrationExample`: the R03-G06-07 progress
  value of the fresh opening as a schema-1 payload (the shape `GradientLocksmithSave.migrateOneToTwo` accepts),
  returned as a `MigrationExample` that restores through the chain to a valid core.
- **Rationale:** the app's X follow-through test restores one example per older schema (lesson of X-A17).

## R5 Package manifest

- **Decision:** one row in `EXPERIENCES` of `scripts/check_package_manifest.py` (package
  `Packages/ExperiencesRound03/GradientLocksmith`, scenario manifest, curriculum
  `Core/Resources/GradientLocksmithCurriculum.json`, pins `pinnedShaderDigests` of
  `ExperienceTests/GradientLocksmithGoldenFrameTests.swift`, shader names vertex, backdrop-vertex, fragment-0 …
  fragment-11, output `docs/apps/gradient-locksmith/package-manifest.json`). The five other rows are unchanged;
  their outputs change only in the hashes of files the lifts edit.
- **Alternatives:** a second script (copy); hashing built binaries (toolchain-dependent). Rejected.

## R6 Device rows (Clarifications Q5)

- **Decision:** GL-D1 … GL-D8 as in the Clarifications, devices D1, D2, D3 (GL-D3 on D3 only); device scenarios:
  the nine standard ones, `full-playthrough`, `hero`.
- **Rationale:** `check_device_rows.py` finds the manifest, the earlier spec directories and their open device tasks
  from the experience id; no code change.

## R7 Presenter

- **Decision:** `GradientLocksmithPresenter` on the shared pieces of R03-G04-10, R03-G05-10 and R2: a
  `LitEffectSlot<GradientLocksmithLitDrawing>` (`requiresLitFrame` true), `WarmProgramSet` over the twelve programs
  in `GradientLocksmithShaders.programOrder`, `TierSnapshotCache` of the compiled lock scene keyed by level, offsets,
  selection, pending turn and highlight, `LevelSceneCacheSlot`, `PuzzleStatusMirror` plus its wheel and pin rows,
  `PuzzlePanelScaffold` with prefix "gl." and rows (wheel picker by buttons, Turn left, Turn right),
  `PuzzleSummaryText` with prefix "Gradient Locksmith." and readings of wheels and pins (the accessibility readings
  of `GradientLocksmithInputMap`), `GuideTutorialState<LockTutorial>`, `PuzzleGuideWiring`, `PuzzleMessenger.sendMoves`,
  `PuzzleCoreParts.refusedCopy` / `index` / `presenterRefusal`. Game parts: `GradientLocksmithInputView` (a
  `SceneInteractionView<GradientLocksmithInteraction>`) hosted by `SingleViewHost.installInput` in a `HostedUIView`,
  the `GradientLocksmithInteraction` struct, the guide and level-list views of `GradientLocksmithGuideViews.swift`,
  the play refusal words. Probes: backdrop points of class `dark` read from a drawn gl-001 frame (the lit drawing
  clears to black and draws a backdrop program; chosen at implement from the drawn frame), none on the fallback. The
  Experience target gains the `VisualCoreExperienceHost` product.

## R8 UI test

- **Decision:** launch with `-vcCandidates -uitestEntitlement premium`, open Gradient Locksmith by its accessibility
  identifier, wait for the first-frame probe, solve gl-001 with panel buttons (wheel 2 selected, turn right, Check;
  the witness of gl-001 is one turn of wheel 1 by +1 in zero-based numbering), read "Solved"; a unit test opens
  without the entitlement and expects `.refused(.notEntitled)`.
- **Rationale:** button taps, not segmented pickers or timed drags (R02-G21-09).

## R9 Fallback and resource caps (clarify answers)

- **Decision:** the lit drawing's existing `fallbackReason` path hands drawing to
  `GradientLocksmithGeometryDrawing`; a presenter simulator test forces it through the setup seam and checks the
  digest is unchanged and no probe is declared. Caps on the simulator: zero live GL objects after teardown, growth
  under 2 MiB over 12 open/close cycles, the isolated 16 MB footprint of R03-G06-09. No device number is claimed.
