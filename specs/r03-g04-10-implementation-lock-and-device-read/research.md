# Research: R03-G04-10 — Harmonic Archipelago packaging

All items resolved 2026-12-04 from the repository (read-only inspection and a read-only comparison of the three
earlier presenters, entry points and scenario-move files); no open NEEDS CLARIFICATION. R03-G03-10's research is the
model; where a decision is the same it is restated briefly.

## R1 Candidate registration, not integration

- **Decision:** link Harmonic Archipelago's three products into the app target and list it in
  `ExperienceRegistry.candidates`; X-R03-G04's follow-through moves it to `all` and flips `available`.
- **Rationale:** `verify_experiences.py` opens experiences through their registration and scenario manifest; the
  three earlier games took the same path. `candidates` is empty today (Prism Symphony is integrated).
- **Alternatives:** link only at X (no candidate to verify); integrate now (premium experience available before its
  gate). Rejected.

## R2 Shared presenter pieces (Clarifications Q1)

A read-only comparison of the Helix (HH), Ripple (RC) and Prism (PS) presenters, entry points, scenario-move files,
frame probes, schema examples and the per-game script tests (2026-12-04) found these near-identical blocks. RC and PS
(and Archipelago, HA) run on `PuzzleSession<Game>`; HH predates it and keeps its own types, so a lift generic over
the puzzle session reaches HH only where its shape fits (column "HH").

| Lift | New shared piece (module) | Game supplies | Today (lines per game) | HH |
|---|---|---|---|---|
| L1 | `SchemaOneExample.migrationExample<Core>(experienceID:payload:seed:)` (VisualCoreExperience) | id, schema-1 payload, seed | schema-example files, ~45 | yes |
| L2 | default members on `ArchivedScenarioGame`: `scenarios()`, `manifest(for:)`, `open`, `reach`, `watch`, `ScenarioScript.refuse`; new requirements `levelID(number:)` and `keptActionCount(level:)` (VisualCoreExperience) | level id format, kept count | forwarders and identical moves, ~70 | yes |
| L3 | `BackdropFrameProbes` (corner pair → `probes`, `frameProbes`) (VisualCoreExperience) | the corner pair | `*FrameProbes`, ~15 | yes |
| L4 | `TierSnapshotCache<Key, Value>` (`value(key:tier:make:)`, `keepOnly(tier:)`, `compileCount`) (VisualCoreExperience) | key, compile closure | per-tier caches, ~20 | where it fits |
| L5 | `PuzzleCoreParts` helpers: `outcomeText`, `probeValues`, `statusText`, `cluesIndex`, the non-play `refusalText`, `PuzzleInputSource`, `PuzzleHintKey`, `GuideComfort(settings:reduceMotion:reduceFlashing:system:)` (VisualCoreExperience) | nothing | ~60 | no |
| L6 | `PuzzleSummaryText.compose(prefix:levelID:watch:readings:moves:budget:outcome:sentence:tutorial:hint:message:)` (VisualCoreExperience) | prefix, readings | `describe`, ~20 | no |
| L7 | `WarmProgramSet` (`warm(_:registry:) -> String?`, `release(_:)`) (VisualCoreRendering) | the program list | `setup`/`releaseWarmPrograms`, ~25 | yes |
| L8 | `LitEffectSlot<Lit: LitFallbackReporting>` and protocol `LitFallbackReporting { fallbackReason; releaseGPU() }`: the effect, drawn key/tier/orbit, `litFrameDrawn`, setup/resize/teardown/shed and the probes gate with flag `requiresLitFrame` (VisualCoreRendering) | make and apply closures | ~55 | where it fits |
| L9 | `PuzzleStatusMirror` (`@Observable`, by composition) (VisualCoreUI) | its own rows | ~25 | no |
| L10 | `PuzzlePanelScaffold<Rows: View>` (header, Undo/Redo/Restart/Check, Hint/levels, Watch, Tutorial/Clues rows, the three hosted views; options `identifier`, `hasHint`, `tagsHostedViews`) (VisualCoreUI) | object rows | controls view, ~85 | yes |
| L11 | `RoundThreePackagingChecks` mixin of `scripts/test_scripts.py` (package-manifest and device-row test bodies keyed by `GAME`) | `GAME`, folder, counts | per-game classes, ~150 and ~130 | yes |

- **Decision:** lift L1 … L11; each earlier game adopts every lift it fits (HH: L1, L2, L3, L7, L10, L11 and L4/L8
  where the types fit); Archipelago is written on all of them. The entry point stays per game (about eight lines
  would go; the registry names `XExperience.make`). A fully generic presenter over the four interaction APIs
  (`handle` vs `command`, `select`) is deferred: too much risk for the earlier games' probes and words.
- **Guards (byte-identical):** L2 keeps every entry, step count and expectation in order and L3 the probe names,
  classes and positions (each game's `scenario-manifest.json` regenerated, `git diff --exit-code`); L1 keeps the save
  digest path (JSON → migrate → sorted keys → restore → `DigestBuilder(domain: id)`; SaveTests and schema-example
  tests); L8's `requiresLitFrame` defaults to each game's current probe timing (PS true, HH and RC false); L10 keeps
  every identifier, label and button order (HH's `experience.r03-g01…` identifiers and no Hint button, "rc."/"ps.");
  L6 keeps each prefix ("Harmonic Helix, level …" is HH's own and HH does not adopt L6); L7 moves only call sites, the
  shader sources stay in each `*Shaders.swift` (pins unchanged); L11 keeps every test method name.
- **Alternatives:** a fourth copy (owner reuse ruling); one generic presenter now (deferred above). Rejected.

## R3 Scenario set and level reach

- **Decision:** 141 scenarios on the shared `ArchivedScenarioBuilder` (R03-G03-10): rows S001 … S080 keep their
  archived condition and title and run on ha-00((r − 1) mod 5 + 1); cases F001 … F050 likewise, with the case's
  tick count spent before the injection entry. Every seed opens ha-001 (R03-G04-08) and the checked restore refuses
  a locked level, so only levels reachable in at most four certified wins are scripted. The 80 archived seeds are
  copied from round3.md §R03-G04 rows S001 … S080 (lines 5222 … 5301); the fault cases from §5.4.10 (from line 5303).

### R3a Archipelago's analogs (Clarifications Q2)

a = the level's first adjustable island; w = the level's certified witness tunes
(`HarmonicArchipelagoReplay.tuneActions(for:)`: `island.tuneMode`/`island.tunePhase [i, ±1]` at steps 0, 1, 2, …),
then `play.commit`.

| Condition | Analog |
|---|---|
| Load/reset | `island.tunePhase [a, 1]`, `play.restart`: the digest right after `level.open` |
| Win | w, `play.commit`: `level-solved` |
| Failure | ±1 phase tunes of a that spend the whole budget off the witness, `play.commit`: `level-failed` |
| Undo/redo | `island.tunePhase [a, 1]`, `play.undo`, `play.redo`, `island.tunePhase [a, −1]`, `play.redo` refused |
| Replay | w, `play.commit`, `watch.start [L]`, `watch.step` × the kept count, one more refused, `watch.stop` |
| Gesture | w's tunes 0 steps apart, `play.commit`: `level-solved` |
| Accessibility | `settings.clues [1]`, `hint.next`, then w and `play.commit` |
| Graphics | w, `play.commit`; the probes of `HarmonicArchipelagoFrameProbes` |
| Performance | `island.tunePhase [a, 1]` while the budget allows, then 30 idle steps |
| Privacy | `settings.tutorial` 0 and 1, `settings.clues` 0, 1, 2: play part unchanged |
| Backgrounding | `island.tunePhase [a, 1]`, idle steps: digest unchanged |
| iOS compatibility | `island.setMode` / `island.setPhase` of every adjustable island whose target differs, `play.commit` |

Injections: zero tick `island.tunePhase [a, 0]`; NaN payload `island.tunePhase [a, 0.5]` (`r03-g04.not-whole`);
negative parameter `island.setPhase [a, −1]`; excess object count `island.setMode [8, 0]` (outside the declared
range) and `island.tunePhase [n, 1]` with n the level's island count. The rejection scenario: values outside the
declared ranges, a fractional value, wrong value counts, a tune of 0, a fixed island (`fixedIsland`), a step beyond
the island's ring (`stepOutOfRange`), nothing to undo or redo, a locked `level.open`, watching without a kept
solution; never an undeclared control. Every GL-side fault kind is "tune, idle steps" in the manifest and a named
test in `HarmonicArchipelagoFaultTests`.

## R4 Schema-1 example (Clarifications Q4)

- **Decision:** `HarmonicArchipelagoExperienceCore.schemaOneMigrationExample()` in
  `HarmonicArchipelagoSchemaExample.swift`: the R03-G04-07 progress value of the fresh opening as a schema-1 payload
  (the shape `HarmonicArchipelagoSave.migrateOneToTwo` accepts), returned as a `MigrationExample` that restores
  through the chain to a valid core.
- **Rationale:** the app's X follow-through test restores one example per older schema (lesson of X-A17).

## R5 Package manifest

- **Decision:** one row in `EXPERIENCES` of `scripts/check_package_manifest.py` (package
  `Packages/ExperiencesRound03/HarmonicArchipelago`, scenario manifest, curriculum
  `Core/Resources/HarmonicArchipelagoCurriculum.json`, pins `pinnedShaderDigests` of
  `ExperienceTests/HarmonicArchipelagoGoldenFrameTests.swift`, shader names vertex, fragment-island,
  fragment-membrane, fragment-stone, fragment-storm, output `docs/apps/harmonic-archipelago/package-manifest.json`).
  The three other rows are unchanged; their outputs change only in the hashes of files the lifts edit.
- **Alternatives:** a second script (copy); hashing built binaries (toolchain-dependent). Rejected.

## R6 Device rows (Clarifications Q5)

- **Decision:** HA-D1 … HA-D8 as in the Clarifications, devices D1, D2, D3 (HA-D3 on D3 only); device scenarios:
  the nine standard ones, `full-playthrough`, `hero`.
- **Rationale:** `check_device_rows.py` finds the manifest, the earlier spec directories and their open device tasks
  from the experience id; no code change.

## R7 Presenter

- **Decision:** `HarmonicArchipelagoPresenter` on L4 … L10: a `LitEffectSlot<HarmonicArchipelagoLitDrawing>`
  (`requiresLitFrame` true, as PS), `WarmProgramSet` over `HarmonicArchipelagoShaders.programSource(classIndex:)` in
  `classOrder`, `TierSnapshotCache` of `ArchipelagoSceneSnapshot` keyed by level, island settings and selection,
  `PuzzleStatusMirror` plus its island rows, `PuzzlePanelScaffold` with prefix "ha." and island rows (mode − / +,
  phase − / +), `PuzzleSummaryText` with prefix "Harmonic Archipelago." and readings of islands and bridges. Game
  parts: `HarmonicArchipelagoInputView` (`onOutput`) hosted by `SingleViewHost` in a `HostedUIView`, the
  `HarmonicArchipelagoInteraction` struct held as a `var`, `HarmonicArchipelagoInputMap.controls(level:state:pending:)`
  and `refusalText(_:island:level:status:)`, `HarmonicArchipelagoGuideView` and `HarmonicArchipelagoLevelListView`.
  Probes: `backdrop-top-left`, `backdrop-bottom-left` (class `dark`, via L3), none on the fallback. The Experience
  target gains the `VisualCoreExperienceHost` product.

## R8 UI test

- **Decision:** launch with `-vcCandidates -uitestEntitlement premium`, open Harmonic Archipelago by its
  accessibility identifier, wait for the first-frame probe, solve ha-001 with panel buttons (island tune buttons,
  Check), read "Solved"; a unit test opens without the entitlement and expects `.refused(.notEntitled)`.
- **Rationale:** button taps, not segmented pickers or timed drags (R02-G21-09).

## R9 Fallback and resource caps (clarify answers)

- **Decision:** the lit drawing's existing `fallbackReason` path hands drawing to `HarmonicArchipelagoGeometryDrawing`;
  a presenter simulator test forces it through the setup seam and checks the digest is unchanged and no probe is
  declared. Caps on the simulator: zero live GL objects after teardown, growth under 2 MiB over 12 open/close cycles,
  the isolated 16 MB footprint of R03-G04-09. No device number is claimed.
