# Research: R03-G05-10 — Color Alchemy Spires packaging

All items resolved 2026-12-05 from the repository (read-only inspection and a read-only comparison of the four
earlier presenters, entry points, scenario-move files and presenter and fault tests); no open NEEDS CLARIFICATION.
R03-G04-10's research is the model; where a decision is the same it is restated briefly.

## R1 Candidate registration, not integration

- **Decision:** link Color Alchemy Spires' three products into the app target and list it in
  `ExperienceRegistry.candidates`; X-R03-G05's follow-through moves it to `all` and flips `available`.
- **Rationale:** `verify_experiences.py` opens experiences through their registration and scenario manifest; the
  four earlier games took the same path. `candidates` is empty today (Harmonic Archipelago is integrated).
- **Alternatives:** link only at X (no candidate to verify); integrate now (premium experience available before its
  gate). Rejected.

## R2 Shared presenter pieces (Clarifications Q1)

A read-only comparison of the Helix (HH), Ripple (RC), Prism (PS) and Archipelago (HA) presenters, entry points,
scenario-move files, presenter, fault and scenario tests (2026-12-05) found, after R03-G04-10's L1 … L11, these
blocks still copied in three or four games. RC, PS and HA conform to `PuzzleExperienceCore` (since R03-G05-08); HH
is a plain `ExperienceCore`, so a lift over the puzzle core reaches HH only where its shape fits (column "HH").

| Lift | New shared piece (module) | Replaces (lines per game) | Adopters |
|---|---|---|---|
| P1 | `ExperienceShellKit<P: ExperiencePresenter>`: id, make, open, core, digest, bare digest, send, refusal, hosts, still, non-blank, probe mismatches and classes, close (VisualCoreExperienceHost, test-support file, no `Testing` import) | the `*ShellTest` helpers of each PresenterTests file, ~135 | HH, RC, PS, HA |
| P2 | `PresenterChecks`: opening, tiers, deactivation, memory warning and 12-cycle memory bodies over P1, issues through a `record` closure (VisualCoreExperienceHost) | presenter test bodies differing only by the nudge control, ~120 | HH, RC, PS, HA |
| P3 | `FaultChecks` (the twelve shared fault bodies F001, 002, 007, 008, 009, 012, 014, 018, 021, 022, 023, 025 over P1) and `ExperiencePortForwarder<Action>(map:)` (VisualCoreExperienceHost) | ~300 of ~440 lines of each FaultTests file | HH, RC, PS, HA |
| P4 | `ArchivedScenarioChecks<Game: ArchivedScenarioGame>`: count, names, titles, seeds, declared controls, replay twice, size, regeneration, schema example (VisualCoreTestSupport) | each ScenarioTests file, ~290 (45 … 82 lines differ) | HH, RC, PS, HA |
| P5 | defaults on `ArchivedScenarioGame where Core: PuzzleExperienceCore` (`keptActionCount` from the kept solution, the `[settings.clues 1, hint.next]` prelude, the builder constants and the six move forwarders) and `ScenarioScript.refuseShared(_:)` (the shared refusal rows: level, watch, settings, hint and play value counts) (VisualCoreExperience) | ~55 of protocol members; ~32 refusal rows | defaults: RC, PS, HA (HH the constants); `refuseShared`: PS, HA (RC and HH lack rows, so their manifests would change) |
| P6 | presenter defaults on `PuzzleExperienceCore` (`levelNumber`, `drawTier(lookCount:)`, `isSolved`) and `PuzzleStatusMirror.fill(core:levelCount:sentence:message:)` (VisualCoreExperience, VisualCoreUI) | ~35 forwarders and the 12-line status block | RC, PS, HA |
| P7 | `PuzzleGuideText.show(on:tutorial:card:status:message:hint:watch:note:)`, `GuideTutorialSteps.advance(step:control:moveControls:solved:levelID:first:second:)` and `PuzzleHintSearch.requestNext(port:core:search:shown:)` (VisualCoreUI, VisualCoreExperience) | `showGuide` ~17, `advanceTutorial` / `acknowledge` / `requestHint` ~45 | show and advance: HH, RC, PS, HA; requestNext: RC, PS, HA |
| P8 | `CueLog(limit:)` with `append(_:)` (VisualCoreExperience) | the cue-log part of `present` / `say`, ~10 | HH, RC, PS, HA |

Cleanups in the same adoption: HA's schema example adopts R03-G04-10's L1 (it still migrates inline,
`HarmonicArchipelagoSchemaExample.swift:39-75`); RC, PS and HA name their memory-isolation key through
`FootprintCycles.isolatedKey(game:)` (HH already does); PS drops its 12 mirror forwarders (`PrismSymphonyPresenter`
104-163) for `mirror.status`.

- **Decision:** lift P1 … P8 with the cleanups; Spires is written on all of them. Deferred, with reasons: the
  presenter state class and `init` wiring, interaction rebuild and input routing (blocks A, C, D, G: the four
  interaction types differ in `handle` vs `command` and in what they deliver, so a shared router would rename each
  game's interaction API and touch its interaction tests; R03-G04-10's deferral of a generic presenter stands); the
  lit-slot frame steps (H: each game's uniforms sit between the steps); the witness-driven script moves (M: HH and RC
  map moves first, the witness command list is per game). The entry point stays per game (the registry names each
  `make`).
- **Guards (byte-identical):** P1 … P4 are test code: every test method name stays, so test ids and the presenter,
  fault and scenario results stay; P2 and P3 keep each game's nudge, probe names and issue texts; P4 keeps each
  game's counts, prefixes and seeds; P5's defaults keep every entry, step count and expectation in order (each game's
  `scenario-manifest.json` regenerated, `git diff --exit-code`), and `refuseShared` is adopted only where its rows
  are the game's rows in the same positions; P6 … P8 keep every word, identifier and probe (each game's presenter
  suites on both runtimes with the same probes); HH keeps "Harmonic Helix, level …" and its identifiers.
- **Alternatives:** a fifth copy (owner reuse ruling); one generic presenter now (deferred above). Rejected.

## R3 Scenario set and level reach

- **Decision:** 141 scenarios on the shared `ArchivedScenarioBuilder`: rows S001 … S080 keep their archived
  condition and title and run on cas-00((r − 1) mod 5 + 1); cases F001 … F050 likewise, with the case's tick count
  spent before the injection entry. Every seed opens cas-001 (R03-G05-08) and the shared level rules open a level
  only after the one before it is solved (or its band's opening count), and the checked restore refuses a locked
  level, so only levels reachable in at most four certified wins are scripted. The 80 archived seeds are copied from
  round3.md §R03-G05 rows S001 … S080 (lines 6287 … 6366); the fault cases from lines 6371 … 6420.

### R3a Spires' analogs (Clarifications Q2 and the clarify answer on the budget)

c = the level's first open plinth (not a rock, not fixed, with room on its stack); k = the first disc kind the
level's tray holds; w = the level's certified witness moves (`ColorAlchemySpiresReplay.actions(for:)`: `spire.place
[cell, kind]` and `spire.lift [cell]` at steps 0, 1, 2, …), then `play.commit`.

| Condition | Analog |
|---|---|
| Load/reset | `spire.place [c, k]`, `play.restart`: the digest right after `level.open` |
| Win | w, `play.commit`: `level-solved` |
| Failure | place and lift on c until the budget is spent, `play.commit`: `level-failed` |
| Undo/redo | `spire.place [c, k]`, `play.undo`, `play.redo`, `spire.lift [c]`, `play.redo` refused |
| Replay | w, `play.commit`, `watch.start [L]`, `watch.step` × the kept count, one more refused, `watch.stop` |
| Gesture | w's moves 0 steps apart, `play.commit`: `level-solved` |
| Accessibility | `settings.clues [1]`, `hint.next`, then w and `play.commit` |
| Graphics | w, `play.commit`; the backdrop probes |
| Performance | place and lift on c while the budget allows, then 30 idle steps |
| Privacy | `settings.tutorial` 0 and 1, `settings.clues` 0, 1, 2: play part unchanged |
| Backgrounding | `spire.place [c, k]`, idle steps: digest unchanged |
| iOS compatibility | the target stacking built in cell order, bottom disc first, `play.commit`; where that order |
| | needs more moves than the budget, w's own order (fixed in the manifest) |

Injections: kind beyond range `spire.place [c, 6]`; not-whole payload `spire.place [c, 0.5]` (`r03-g05.not-whole`);
negative parameter `spire.lift [−1]`; excess object count `spire.place [36, 0]` (outside the declared range) and
`spire.lift [n]` with n the level's cell count. The rejection scenario: values outside the declared ranges, a
fractional value, wrong value counts, a place on a rock (`rock`), on a fixed spire (`fixedSpire`), of a kind the tray
has run out of (`trayEmpty`), on a full stack (`stackFull`), a lift of an empty plinth (`stackEmpty`), nothing to
undo or redo, a locked `level.open`, watching without a kept solution; never an undeclared control. Every GL-side
fault kind is "place, idle steps" in the manifest and a named test in `ColorAlchemySpiresFaultTests`. A rejection
whose level offers no such cell (no rock on cas-001 … 005, say) uses the first level of the reachable five that has
one, or is left out with the reason recorded in the scenario test; never invented.

## R4 Schema-1 example (Clarifications Q4)

- **Decision:** `ColorAlchemySpiresExperienceCore.schemaOneMigrationExample()` in
  `ColorAlchemySpiresSchemaExample.swift` on the shared `SchemaOneExample.migrationExample` (L1): the R03-G05-07
  progress value of the fresh opening as a schema-1 payload (the shape `ColorAlchemySpiresSave.migrateOneToTwo`
  accepts), returned as a `MigrationExample` that restores through the chain to a valid core.
- **Rationale:** the app's X follow-through test restores one example per older schema (lesson of X-A17).

## R5 Package manifest

- **Decision:** one row in `EXPERIENCES` of `scripts/check_package_manifest.py` (package
  `Packages/ExperiencesRound03/ColorAlchemySpires`, scenario manifest, curriculum
  `Core/Resources/ColorAlchemySpiresCurriculum.json`, pins `pinnedShaderDigests` of
  `ExperienceTests/ColorAlchemySpiresGoldenFrameTests.swift`, shader names vertex, backdrop-vertex, fragment-0 …
  fragment-8, output `docs/apps/color-alchemy-spires/package-manifest.json`). The four other rows are unchanged;
  their outputs change only in the hashes of files the lifts edit.
- **Alternatives:** a second script (copy); hashing built binaries (toolchain-dependent). Rejected.

## R6 Device rows (Clarifications Q5)

- **Decision:** CAS-D1 … CAS-D8 as in the Clarifications, devices D1, D2, D3 (CAS-D3 on D3 only); device scenarios:
  the nine standard ones, `full-playthrough`, `hero`.
- **Rationale:** `check_device_rows.py` finds the manifest, the earlier spec directories and their open device tasks
  from the experience id; no code change.

## R7 Presenter

- **Decision:** `ColorAlchemySpiresPresenter` on R03-G04-10's L4 … L10 and the lifts of R2: a
  `LitEffectSlot<ColorAlchemySpiresLitDrawing>` (`requiresLitFrame` true, as Archipelago), `WarmProgramSet` over
  the nine programs in `ColorAlchemySpiresShaders.programOrder`, `TierSnapshotCache` of `SpireSceneSnapshot` keyed by
  level, stacks, carry and selection, `PuzzleStatusMirror` plus its plinth and tray rows, `PuzzlePanelScaffold` with
  prefix "cas." and rows (plinth picker, kind picker by buttons, Place, Lift), `PuzzleSummaryText` with prefix "Color
  Alchemy Spires." and readings of plinths (`ColorAlchemySpiresInputMap.cellReading`) and beams (`beamReading`).
  Game parts: `ColorAlchemySpiresInputView` (`onOutput`) hosted by `SingleViewHost` in a `HostedUIView`, the
  `ColorAlchemySpiresInteraction` struct held as a `var`, `ColorAlchemySpiresInputMap.controls(level:state:…)` and
  `refusalText(_:cell:kind:…)`, the guide and level-list views of `ColorAlchemySpiresGuideViews.swift`. Probes:
  `backdrop-top-left`, `backdrop-bottom-left` (class `dark`, via L3), none on the fallback. The Experience target
  gains the `VisualCoreExperienceHost` product.

## R8 UI test

- **Decision:** launch with `-vcCandidates -uitestEntitlement premium`, open Color Alchemy Spires by its
  accessibility identifier, wait for the first-frame probe, solve cas-001 with panel buttons (plinth, kind, Place,
  Check), read "Solved"; a unit test opens without the entitlement and expects `.refused(.notEntitled)`.
- **Rationale:** button taps, not segmented pickers or timed drags (R02-G21-09).

## R9 Fallback and resource caps (clarify answers)

- **Decision:** the lit drawing's existing `fallbackReason` path hands drawing to
  `ColorAlchemySpiresGeometryDrawing`; a presenter simulator test forces it through the setup seam and checks the
  digest is unchanged and no probe is declared. Caps on the simulator: zero live GL objects after teardown, growth
  under 2 MiB over 12 open/close cycles, the isolated 16 MB footprint of R03-G05-09. No device number is claimed.
