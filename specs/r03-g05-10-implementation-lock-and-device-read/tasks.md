# Tasks: R03-G05-10 — Color Alchemy Spires: Implementation lock and device-ready production packaging

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-10 --name <check> -- <command>`
  (relative paths, an argument list, no shell wrapper).
- **Commits:** commit after each task with explicit paths and no trailers; push once per gate or every 30 minutes,
  each push after `python3 scripts/prepush_scan.py`.
- **Order:** tests before the code they prove; agents draft both against contracts/api.md in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `Packages/VisualCore*/Package.swift`, `project.yml`,
    `Apps/VisualCore/App/ExperienceRegistry.swift`, `Apps/VisualCore/Tests/Unit/AppModelTests.swift`,
    `Catalog/registrations.json`, `Catalog/experiences.json`, the generated `scenario-manifest.json` and
    `package-manifest.json` files, `scripts/check_package_manifest.py`, `scripts/release_check.py`,
    `scripts/color_alchemy_spires_regression.py`, `scripts/test_scripts.py`, `docs/api/*`, the documents, every run
    and every commit.
  - Agent A (P1, P2, P3): `VisualCoreExperienceHost/ExperienceShellKit.swift`, `PresenterChecks.swift`,
    `FaultChecks.swift` (with `ExperiencePortForwarder`) under `Packages/VisualCoreRendering/Sources/`, their tests.
  - Agent B (P4): `Packages/VisualCore/Sources/VisualCoreTestSupport/ArchivedScenarioChecks.swift`, its tests.
  - Agent C (P5, P6 core defaults, P7 tutorial and hint, P8):
    `VisualCoreExperience/ArchivedScenarioBuilder+Puzzle.swift`, the defaults in
    `VisualCoreExperience/PuzzleCoreParts+Presenter.swift`, `GuideTutorialSteps.swift`,
    `CueLog.swift`, their tests, and `VisualCoreExperienceHost/PuzzleHintSearch+Request.swift` (P7's
    `requestNext`, which takes an `ExperienceActionPort` and so lives in the host module; analysis A2).
  - Agent D (P6 mirror fill, P7 guide text): `PuzzleStatusMirror+Fill.swift` and `PuzzleGuideText.swift` under
    `Packages/VisualCoreRendering/Sources/VisualCoreUI/`, their tests.
  - Agent E: `ColorAlchemySpires/Scene/ColorAlchemySpiresScenarios.swift`,
    `ColorAlchemySpires/Scene/ColorAlchemySpiresSchemaExample.swift`.
  - Agent F: `ColorAlchemySpires/SceneTests/ColorAlchemySpiresScenarioTests.swift`.
  - Agent G: `ColorAlchemySpires/Experience/ColorAlchemySpiresPresenter.swift`,
    `ColorAlchemySpires/Experience/ColorAlchemySpiresExperience.swift`.
  - Agent H: `ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresPresenterTests.swift`.
  - Agent I: `ColorAlchemySpires/ExperienceTests/ColorAlchemySpiresFaultTests.swift`.
  - Agent J: `docs/apps/color-alchemy-spires/device-rows.json`, `docs/apps/color-alchemy-spires/device-campaign.md`.
  - Agent K: `Apps/VisualCore/Tests/Unit/ColorAlchemySpiresCandidateTests.swift`,
    `Apps/VisualCore/Tests/UI/ColorAlchemySpires/ColorAlchemySpiresUITests.swift`.
  - Agents L, M, N, O: the Harmonic Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago adoptions (each
    game's Presenter, Scenarios, SchemaExample and its presenter, fault and scenario test files only).
  - Agents draft in `scratchpad/g0510/<letter>/` only: no build, no commit, no edit of the repository tree.
- **Seeds and fixtures:** seed 0 for every scenario and test (cas-001 opening, R03-G05-08); the certified witnesses
  of cas-001 … cas-005 (`ColorAlchemySpiresReplay.actions(for:)`); the 80 archived seeds of rows R03-G05-S001 … S080
  (round3.md lines 6287 … 6366) and the fault cases F001 … F050 (lines 6371 … 6420) verbatim; no clock, no random
  source. No placeholder level, no open-ended generation run.
- **Tags:** [device] tasks wait for ImplementationLock-100; [owner] items are recorded as BLOCKED_OWNER_ACTION by the
  device campaign, never done here.
- **Paths:** `HarmonicHelix/…`, `RippleClockwork/…`, `PrismSymphony/…`, `HarmonicArchipelago/…`,
  `ColorAlchemySpires/…` are under `Packages/ExperiencesRound03/`; `VisualCoreExperience/…` is under
  `Packages/VisualCore/Sources/`.

## Phase 1: Setup

- [X] T-R03G0510-001 Check the duplicate rule (no Color Alchemy Spires registration, presenter, scenario manifest,
  package manifest or device rows exist) and baseline: `swift build --package-path Packages/ExperiencesRound03` passes;
  run-check `baseline` (spec "Rejecting this feature as a duplicate"). — Verified 2026-12-05: Verified 2026-12-05:
  baseline exit=0 (.autonomy/migration/checks/R03-G05-10.baseline.json); no Spires registration, presenter, scenario
  manifest, package manifest or device rows

## Phase 2: Foundational — lifts P1 … P8 and the four adoptions (blocks US1 and US2)

- [X] T-R03G0510-002 [P] Agent A drafts tests first, then P1 `ExperienceShellKit<P: ExperiencePresenter>` (id, make,
  open, core, digest, bare digest, send, refusal, hosts, still, non-blank, probe mismatches and classes, close; no
  `Testing` import), P2 `PresenterChecks` (opening, tiers, deactivation, memory warning and the 12-cycle memory bodies,
  issues through a `record` closure) and P3 `FaultChecks` (the twelve shared fault bodies F001, 002, 007, 008, 009, 012,
  014, 018, 021, 022, 023, 025) with `ExperiencePortForwarder<Action>(map:)`, per contracts/api.md (FR-R03G0510-012).
  Acceptance: T-006 `shared-rendering`. — Verified 2026-12-05: Verified 2026-12-05: shared-rendering exit 0 on sim-27.2
  (ExperienceShellKitTests 7; PresenterChecks and FaultChecks over 14 shared fault ids, F004 and F010 added, implement
  amendment I1)
- [X] T-R03G0510-003 [P] Agent B drafts tests first, then P4 `ArchivedScenarioChecks<Game: ArchivedScenarioGame>`
  (count, names, titles, seeds, declared controls, replay twice, size < 4 MiB, regeneration under
  `UPDATE_SCENARIO_MANIFEST=1`, schema example) proved on a test-only counter game, seed 0 (FR-R03G0510-012).
  Acceptance: T-006 `shared-host`. — Verified 2026-12-05: Verified 2026-12-05: shared-host exit 0
  (ArchivedScenarioChecksTests, 11 tests, one planted defect per check)
- [X] T-R03G0510-004 [P] Agent C drafts tests first, then P5 the `ArchivedScenarioGame where Core: PuzzleExperienceCore`
  defaults (`keptActionCount` from the kept solution, the `[settings.clues 1, hint.next]` prelude, the builder
  constants, the six move forwarders) and `ScenarioScript.refuseShared`, P6 the presenter defaults on
  `PuzzleExperienceCore` (`levelNumber`, `drawTier(lookCount:)`, `isSolved`), P7
  `GuideTutorialSteps.advance(step:control:moveControls:solved:levelID:first:second:)` and
  `PuzzleHintSearch.requestNext(port:core:search:shown:)`, P8 `CueLog(limit:)` with `append(_:)` (FR-R03G0510-012).
  Acceptance: T-006 `shared-host`. — Verified 2026-12-05: Verified 2026-12-05: shared-host exit 0
  (ArchivedScenarioPuzzleDefaultsTests, PuzzleCorePresenterDefaultsTests, GuideTutorialStepsTests, CueLogTests);
  requestNext in shared-rendering (PuzzleHintSearchRequestTests)
- [X] T-R03G0510-005 [P] Agent D drafts tests first, then P6 `PuzzleStatusMirror.fill(core:levelCount:sentence:
  message:)` and P7 `PuzzleGuideText.show(on:tutorial:card:status:message:hint:watch:note:)`; the four earlier games'
  status fields and guide words reproducible (FR-R03G0510-012). Acceptance: T-006 `shared-rendering`. — Verified
  2026-12-05: Verified 2026-12-05: shared-rendering exit 0 (PuzzleStatusMirrorFillTests 8, PuzzleGuideTextTests 6: each
  game's block reproduced)
- [X] T-R03G0510-006 Lead installs T-002 … T-005 (adding `VisualCoreTestSupport` dependencies in the package manifests
  where the checks are used); `swift test --package-path Packages/VisualCore` (`shared-host`); the VisualCoreRendering
  tests on sim-27.2 (`shared-rendering`); `check_public_api.py --update` then check (`api-baseline`);
  `check_documented_api.py` on each touched module (`api-documented`, `api-documented-host`, `api-documented-ui`). —
  Verified 2026-12-05: Verified 2026-12-05: shared-host, shared-rendering, api-baseline (5,815 declarations),
  api-documented, api-documented-host, api-documented-ui all exit 0
- [X] T-R03G0510-007 [P] Agents L, M, N, O draft the Helix (P1 … P4, P8 and the P6/P7 parts its types fit), Ripple,
  Prism and Archipelago (all lifts) adoptions with the cleanups of research R2 (HA's schema example on L1;
  `FootprintCycles.isolatedKey(game:)` in RC, PS, HA; PS's 12 mirror forwarders replaced by `mirror.status`); every
  public name and test method name kept (FR-R03G0510-012; SC-R03G0510-006). Acceptance: T-008. — Verified 2026-12-05:
  Verified 2026-12-05: agents L, M, N, O drafts installed one at a time; every public name used elsewhere and every test
  method name kept; Helix adopts P1-P5, P7, P8 (not a PuzzleExperienceCore), the other three all lifts; Prism's mirror
  forwarders and Archipelago's inline schema migration removed
- [X] T-R03G0510-008 Lead installs each adoption alone: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path
  Packages/ExperiencesRound03 --filter <Game>Scenario`, `git diff --exit-code` on its `scenario-manifest.json`
  (`manifests-identical-<game>`), the game's presenter and fault suites on sim-27.2 and sim-26.5 through its regression
  script (`adoption-<game>-sim27`, `-sim26`), its package manifest `--write` then `--since <base> --allow <adopted
  files>` (`<game>-package-delta`). — Verified 2026-12-05: Verified 2026-12-05: Helix, Ripple, Prism, Archipelago:
  manifests-identical-<game> exit 0, adoption-<game>-sim27/-sim26 exit 0, <game>-package-delta exit 0

## Phase 3: User Story 1 — Color Alchemy Spires opens inside the one app (P1) 🎯 MVP

**Independent test**: a debug build with `-vcCandidates -uitestEntitlement premium` opens Color Alchemy Spires to a
rendered first frame and solves cas-001; without the entitlement it is refused; without `-vcCandidates` it is absent.

- [X] T-R03G0510-009 [P] [US1] Agent E drafts `ColorAlchemySpiresSchemaExample.swift`:
  `ColorAlchemySpiresExperienceCore.schemaOneMigrationExample() -> MigrationExample?` through L1, version 1, the fresh
  opening's R03-G05-07 progress payload in the shape `ColorAlchemySpiresSave.migrateOneToTwo` accepts; it restores to a
  core whose digest equals a fresh preparation's (FR-R03G0510-003; research R4). Acceptance: T-020. — Verified
  2026-12-05: Verified 2026-12-05: ColorAlchemySpiresSchemaExample through L1; restores to the fresh digest
  (theSchemaOneExampleRestoresToAFreshOpening, host-scenarios-pre exit 0)
- [X] T-R03G0510-010 [P] [US1] Agent H drafts `ColorAlchemySpiresPresenterTests.swift` on P1/P2 (simulator, written
  first): prepare seed 0, activate, draw one frame non-blank with probes `backdrop-top-left` and `backdrop-bottom-left`
  "dark"; panel controls place and lift a disc (digest changes as the core's); the summary names level 1, its plinths
  and beams; tiers 0 … 3 keep the digest; the forced fallback keeps the digest and declares no probe; teardown and a
  memory warning leave zero live GL objects; 12 open/close cycles grow memory under 2 MiB (SC-R03G0510-003; research
  R9). Acceptance: T-013. — Verified 2026-12-05: Verified 2026-12-05: ColorAlchemySpiresPresenterTests (7) on P1/P2 and
  ColorAlchemySpiresPresenterMemoryTests: sim27-presenter, sim26-presenter exit 0 (memory suite in the regression's
  memory part)
- [X] T-R03G0510-011 [P] [US1] Agent I drafts `ColorAlchemySpiresFaultTests.swift` on P3: the twelve shared bodies plus
  one test per remaining GL-side fault kind of research R3a, named by case ids F001 … F050, seed 0, digest unchanged and
  the drawing recovered or a typed failure (FR-R03G0510-005). Acceptance: T-013. — Verified 2026-12-05: Verified
  2026-12-05: ColorAlchemySpiresFaultTests, 19 tests (14 on FaultChecks, F011, F013, F015, F019, F024 local):
  sim27-presenter, sim26-presenter exit 0; F022 nudged by hint.next (implement amendment I5)
- [X] T-R03G0510-012 [P] [US1] Agent G drafts `ColorAlchemySpiresPresenter.swift` per research R7 (L4 … L10 and P5 … P8;
  `LitEffectSlot` with `requiresLitFrame` true, `WarmProgramSet` over the nine programs of
  `ColorAlchemySpiresShaders.programOrder`, `TierSnapshotCache` of `SpireSceneSnapshot`, prefix "cas.", summary prefix
  "Color Alchemy Spires.") and `ColorAlchemySpiresExperience.swift` (`id` `r03-g05.color-alchemy-spires`, public
  `make(id:storage:reduceMotion:reduceFlashing:) -> any Experience`, internal test `make` returning
  `ExperienceShell<ColorAlchemySpiresPresenter>`); `ColorAlchemySpiresLitDrawing` gains `LitFallbackReporting`
  conformance (FR-R03G0510-002, 004). Acceptance: T-013. — Verified 2026-12-05: Verified 2026-12-05:
  ColorAlchemySpiresPresenter on L4-L10 and P6-P8, ColorAlchemySpiresExperience, LitFallbackReporting and
  QualityTierReading conformances; compiled first time on sim-27.2
- [X] T-R03G0510-013 [US1] Lead adds `VisualCoreExperienceHost` to the `ColorAlchemySpiresExperience` and
  `ColorAlchemySpiresExperienceTests` targets in `Packages/ExperiencesRound03/Package.swift` (`package-deps`), installs
  T-010 … T-012 and runs the presenter and fault tests on sim-27.2 and sim-26.5; run-checks `sim27-presenter`,
  `sim26-presenter`. — Verified 2026-12-05: Verified 2026-12-05: Package.swift VisualCoreExperience and
  VisualCoreExperienceHost on the Experience target, the host on its tests (package-deps exit 0); sim27-presenter and
  sim26-presenter exit 0 (26 tests)
- [X] T-R03G0510-014 [US1] Lead links and registers the candidate: `project.yml` (products ColorAlchemySpiresCore,
  ColorAlchemySpiresScene, ColorAlchemySpiresExperience), `xcodegen generate`, `ExperienceRegistry.swift` (imports,
  `fileprivate static var colorAlchemySpires`, `candidates = [colorAlchemySpires]` with the schema-1 example, opening
  seed 0 and the scenario manifest under DEBUG or VISUALCORE_AUTOMATION), `AppModelTests.swift` (the synthetic candidate
  id moves from `r03-g05.color-alchemy-spires` to the next catalog id, `r03-g06.gradient-locksmith`) (FR-R03G0510-001,
  003); run-check `app-build-for-testing`. — Verified 2026-12-05: 2026-12-05: ExperienceRegistry.candidates =
  [colorAlchemySpires] with the schema-1 example, seed 0 and the manifest; project.yml products; AppModelTests synthetic
  id r03-g06.gradient-locksmith; run-check app-build-for-testing exit 0
- [X] T-R03G0510-015 [US1] Lead adds the `Catalog/registrations.json` entry (capabilities, `level-0` … `level-3`, a
  palette from `SpireLook`, content {curriculum digest, 100}, manifest path, permissions [], summary "≤ 300
  characters"), runs `python3 scripts/build_catalog.py` then `--check` and `CatalogSearchTests`; `available` stays false
  (FR-R03G0510-006); run-check `real-catalog`. — Verified 2026-12-05: 2026-12-05: registration entry (available false,
  summary 217 chars); build_catalog --check PASS; RealCatalogTests lists Spires; run-check real-catalog-r2 exit 0
  (real-catalog exit 1 before the pin)
- [X] T-R03G0510-016 [P] [US1] Agent K drafts `ColorAlchemySpiresCandidateTests.swift` (not in `all`; in `candidates`
  with a manifest and the schema-1 example; refused `.notEntitled` without the entitlement; available count unchanged
  without `-vcCandidates`) and `ColorAlchemySpiresUITests.swift` (launch `-vcCandidates -uitestEntitlement premium`,
  open Color Alchemy Spires, first frame, solve cas-001 with panel buttons (plinth, kind, Place, Check), read the solved
  text, attach a screenshot) (FR-R03G0510-011; research R8). — Verified 2026-12-05: 2026-12-05: agent K drafts
  installed; retested in T-017
- [X] T-R03G0510-017 [US1] Lead installs T-016, adds the UI chunk `"n5": ["ColorAlchemySpiresUITests"]` (key checked
  unused) to `release_check.py` and `SERIAL_CHUNKS`, builds the app for testing on sim-27.2 and runs the chunks
  `ColorAlchemySpiresCandidateTests`, `AppModelTests`, `CatalogSearchTests`, `ColorAlchemySpiresUITests`; run-checks
  `app-unit`, `app-ui` (SC-R03G0510-001). — Verified 2026-12-05: 2026-12-05: UI chunk n5 (serial); app-unit 161/161 and
  app-ui 2/2 (cas-001 solved) on iOS 27.2; run-checks app-unit, app-ui exit 0

## Phase 4: User Story 2 — The verification runner can run the scenarios (P1)

**Independent test**: `verify_experiences.py --only r03-g05.color-alchemy-spires --dry-run` plans the scenarios with
no content shortfall.

- [X] T-R03G0510-018 [P] [US2] Agent F drafts `ColorAlchemySpiresScenarioTests.swift` on P4 (first): 141 scenarios with
  unique names in order, counts 80 and 50, titles from `ColorAlchemySpiresScenarios.plan`, every entry's control among
  the 13 declared, every scenario replayed twice to its expected digests and outcome, `completion` and
  `full-playthrough` `level-solved`, `rejection` all refused, manifest < 4 MiB, the committed file equal to a
  regeneration and rewritten only with `UPDATE_SCENARIO_MANIFEST=1`; the schema-1 example of T-009; any rejection row
  left out for want of a cell recorded with its reason (SC-R03G0510-002). Acceptance: T-020. — Verified 2026-12-05:
  2026-12-05: ColorAlchemySpiresScenarioTests (10 tests) installed; host-scenarios exit 0
- [X] T-R03G0510-019 [P] [US2] Agent E drafts `ColorAlchemySpiresScenarios.swift` per contracts/api.md and research
  R3/R3a: `plan` (R03-G05, "cas-", the 80 archived seeds), the backdrop probes through L3, the moves on
  `ScenarioScript<ColorAlchemySpiresExperienceCore>` (witness through `ColorAlchemySpiresReplay.actions(for:)`, the
  target build in cell order within the budget else the witness's order, the rejection set with `rock`, `fixedSpire`,
  `trayEmpty`, `stackFull`, `stackEmpty`, the injections `spire.place [c, 6]`, `[c, 0.5]`, `spire.lift [-1]`,
  `spire.place [36, 0]`, `spire.lift [n]`), the rest from the L2 and P5 defaults (FR-R03G0510-005). Acceptance: T-020. —
  Verified 2026-12-05: 2026-12-05: ColorAlchemySpiresScenarios (141 scenarios; rejection rows rock, fixedSpire,
  trayEmpty left out for want of a cell on cas-001) installed; host-scenarios exit 0
- [X] T-R03G0510-020 [US2] Lead installs T-009, T-018 and T-019 after T-008, generates
  `ColorAlchemySpires/scenario-manifest.json` with `UPDATE_SCENARIO_MANIFEST=1`, reruns without the switch
  (`host-scenarios`), then the runner's dry run and content audit for the id (`runner-plan`, `content-audit`) (US2;
  SC-R03G0510-002). — Verified 2026-12-05: 2026-12-05: scenario-manifest.json regenerated and stable; run-checks
  host-scenarios, runner-plan, content-audit exit 0

## Phase 5: User Story 3 — The package is accounted for by hash (P2)

**Independent test**: the check passes on the tree and fails a changed, a missing and an unlisted file by path.

- [X] T-R03G0510-021 [US3] Lead adds the Spires row of research R5 to `scripts/check_package_manifest.py` (shader names
  vertex, backdrop-vertex, fragment-0 … fragment-8; pins `pinnedShaderDigests` of
  `ColorAlchemySpiresGoldenFrameTests.swift`) and its docstring (FR-R03G0510-007, 008); run-check
  `package-manifest-row`. — Verified 2026-12-05: 2026-12-05: Spires row (11 shader pins); run-check package-manifest-row
  exit 0
- [X] T-R03G0510-022 [US3] Lead writes `docs/apps/color-alchemy-spires/package-manifest.json` with `--write` after the
  last source change, adds release-check step `package-manifest-r03-g05` and the regression part `package`, adds the
  `ColorAlchemySpiresPackageManifestCheckTests` class on L11; run-check `package-manifest` (SC-R03G0510-004). — Verified
  2026-12-05: 2026-12-05: package-manifest.json written (82 files) after the last source change; step
  package-manifest-r03-g05; ColorAlchemySpiresPackageManifestCheckTests; run-check package-manifest exit 0

## Phase 6: User Story 4 — The device campaign knows what to run (P2)

**Independent test**: `check_device_rows.py --experience r03-g05.color-alchemy-spires` passes with 8 rows.

- [X] T-R03G0510-023 [P] [US4] Agent J drafts `docs/apps/color-alchemy-spires/device-rows.json` (CAS-D1 … CAS-D8 of the
  Clarifications, devices DEV1/2/3-R03-G05, 11 device scenarios, status "pending device campaign", the 30-minute stress
  on D3 only, D3 never updated from iPadOS 26.5, covering T-R03G0504-020, T-R03G0505-026, T-R03G0506-032,
  T-R03G0507-022, T-R03G0508-025, T-R03G0509-031) and `device-campaign.md` (FR-R03G0510-009, 010). — Verified
  2026-12-05: 2026-12-05: device-rows.json CAS-D1…CAS-D8 and device-campaign.md installed
- [X] T-R03G0510-024 [US4] Lead installs T-023, adds release-check step `device-rows-r03-g05`, adds the
  `ColorAlchemySpiresDeviceRowsCheckTests` class on L11; run-check `device-rows` (SC-R03G0510-005). — Verified
  2026-12-05: 2026-12-05: step device-rows-r03-g05; ColorAlchemySpiresDeviceRowsCheckTests; run-check device-rows exit 0
  (8 rows, 11 scenarios)

## Phase 7: User Story 5 — No device success is claimed (P3)

- [X] T-R03G0510-025 [US5] Lead confirms DEV1/2/3-R03-G05 pending and no file under `docs/apps/color-alchemy-spires/` or
  the README states a device result (pattern `"result"|measured|passed on (D1|D2|D3|device)`); run-check
  `no-device-claims` (SC-R03G0510-008). — Verified 2026-12-05: 2026-12-05: DEV1/2/3-R03-G05 pending; no device result
  stated; run-check no-device-claims exit 0
- [ ] T-R03G0510-026 [device] After ImplementationLock-100: run CAS-D1 … CAS-D8 on D1, D2, D3 in order (the stress
  session on D3 only); every device handling step is [owner] and recorded as BLOCKED_OWNER_ACTION when not done;
  evidence ids DEV1-R03-G05, DEV2-R03-G05, DEV3-R03-G05.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0510-027 Lead runs `scripts/test_scripts.py` alone and the five regression commands (memory parts alone);
  run-checks `script-tests`, `spires-regression`, `archipelago-regression`, `prism-regression`, `ripple-regression`,
  `helix-regression`. — Verified 2026-12-05: 2026-12-05: script-tests 1206 OK (alone); spires-, archipelago-, prism-,
  ripple-, helix-regression exit 0 (memory parts alone in each)
- [X] T-R03G0510-028 Lead runs the CI local mirror in two halves (`ci-local-a`, `ci-local-b`, SC-R03G0510-007), the
  VisualCore host suite (`vc-host`) and the reference regression in two chunks (`reference-1`, `reference-2`). —
  Verified 2026-12-05: 2026-12-05: ci-local-a (Spires) and ci-local-b (the four earlier games), vc-host, reference-1 and
  reference-2 exit 0
- [X] T-R03G0510-029 Lead updates `README.md` (R03-G05 row, date), `Packages/VisualCore/README.md` and
  `Packages/VisualCoreRendering/README.md` rows for P1 … P8, `docs/automatedtesting.md` (the shared test kits lesson);
  runs `validate_autocreator.py`; run-checks `docs`, `autocreator` (FR-R03G0510-012). — Verified 2026-12-05: 2026-12-05:
  README.md R03-G05 row carries the R03-G05-10 pass text (date 2026-12-05); package READMEs list P1–P8 and the
  convergence bodies; testing doc lessons (shared kits, pins past nine, Release guard); docs, docs-r2 and autocreator
  exit 0
- [X] T-R03G0510-030 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check`
  (`catalog`) as the last step before seal and record. — Verified 2026-12-05: 2026-12-05: converged in two rounds (round
  2 appended nothing); catalog exit 0 as the last check

## Dependencies

Phase 1 → Phase 2 (T-006 needs T-002 … T-005; T-008 needs T-006 and T-007) → US1 (T-013 needs T-010 … T-012; T-014
needs T-012 and T-020's manifest; T-017 needs T-014 … T-016) and US2 (T-020 needs T-008, T-009, T-018, T-019) → US3
(T-022 after the last source change) and US4 (independent of US1) → US5 → Polish → T-030. T-026 waits for
ImplementationLock-100.

## Parallel execution

- Wave 1: agents A, B, C, D (lifts), E, F (Spires scenarios and their tests against contracts/api.md), J (device
  rows): seven file sets, no overlap.
- Wave 2 after T-006: agents L, M, N, O (adoptions) and G (presenter); the lead installs each adoption alone.
- Wave 3 after T-013's install of G: agents H, I, K.
- On the lead: T-006 first (shared pieces), then T-008 per game, T-020 while presenter tests run, T-021 and T-024
  while app tests run.

## Implementation strategy

The shared pieces and the four earlier games' unchanged output come first, so Spires builds on proven shared code.
MVP is US1 (candidate opens in the app); US2 follows from the same registration; US3 and US4 close the packaging;
US5 and polish seal the gate. The package manifests are written last, after every source of the gate is final.

## Analysis amendment log (2026-12-05)

- A1 (medium, wrong name): `ColorAlchemySpiresLook` is a file, not a type; the palette type is `SpireLook`
  (`ColorAlchemySpires/Scene/ColorAlchemySpiresLook.swift`). T-015 and data-model.md now name `SpireLook`.
- A2 (medium, module boundary): `PuzzleHintSearch` lives in VisualCoreExperience, but `requestNext` takes an
  `ExperienceActionPort`, which lives in VisualCoreExperienceHost; P7's `requestNext` is therefore an extension in
  `VisualCoreExperienceHost/PuzzleHintSearch+Request.swift` (agent C's file; agent A writes no file of that name).
  contracts/api.md amended (an instance method, as the presenters call it on their own search).
- A3 (low, underspecified): T-014's "next catalog id" for the synthetic candidate is `r03-g06.gradient-locksmith`
  (docs/catalog/experience-catalog.json); data-model.md's solved code is `PuzzleCoreParts.solvedCode`
  ("level-solved"), which the P5 defaults supply.
- A4 (checked, no change): every other name the tasks use exists: `ColorAlchemySpiresSave.migrateOneToTwo`,
  `ColorAlchemySpiresReplay.actions(for:)`, `ColorAlchemySpiresShaders.programOrder`, `SpireSceneSnapshot`,
  `ColorAlchemySpiresInputMap.cellReading` and `beamReading`, `ColorAlchemySpiresInteraction` and `refusalText`,
  `ColorAlchemySpiresLitDrawing.fallbackReason` and `releaseGPU()`, `ColorAlchemySpiresGeometryDrawing`, the
  refusals `rock`, `fixedSpire`, `trayEmpty`, `stackFull`, `stackEmpty`, `pinnedShaderDigests` in
  `ColorAlchemySpiresGoldenFrameTests.swift`, `LitFallbackReporting` (VisualCoreRendering, not yet adopted by
  Spires: T-012), `FootprintCycles` (VisualCoreTestSupport), `VisualCoreTestSupport` already depending on
  VisualCoreExperience (so P4 imports no `XCTest` or `Testing` and reports through a record closure), the UI chunk
  key `n5` unused in `release_check.py`, the Spires test targets already depending on `VisualCoreTestSupport`.
- A5 (low, ordering): T-018 (US2) uses T-009's schema example (US1), and agents E and F draft against P4/P5 before
  T-006 installs them; all are drafts, installed only after T-006 and T-008 (Dependencies).
- Coverage: FR-001 T-014; FR-002 T-012; FR-003 T-009, T-014; FR-004 T-010, T-012; FR-005 T-011, T-018, T-019;
  FR-006 T-015; FR-007, 008 T-021, T-022; FR-009, 010 T-023, T-024; FR-011 T-016, T-017; FR-012 T-002 … T-008,
  T-029; SC-001 … 008 by T-017, T-020, T-013, T-022, T-024, T-008/T-027, T-028, T-025. 12/12 FR, 8/8 SC; device
  work only in T-026 [device]; no constitution conflict (one app, no ads, visuals as code, no device claim); no
  critical finding.

## Implement amendment log (2026-12-05)

- I1 (contract, P1–P3): `ExperienceShellKit` keeps the games' helper shape (open, core, digest, bare digest, send,
  refusal, hosts, stills, probes, close) and holds `record`; `make` is each game's typed factory; the nudge is a
  closure that reads the shell. `FaultChecks` holds fourteen shared bodies: F001, 002, 004, 007, 008, 009, 010, 012,
  014, 018, 021, 022, 023, 025 (F004 and F010 differ only in controls or the nudge). `ExperiencePortForwarder` holds
  a port (`ExperienceActionPort` is final). The kit's own test expects the rotation and surface-loss checks to name
  a changed digest on the sample core, which ticks on every drawn frame.
- I2 (contract, P4): `ArchivedScenarioChecks.problems` is `async` and also takes the schema-1 example, the id of
  another experience and the environment; the game code is derived from the id.
- I3 (contract, P5–P8): `keptActionCount` and `accessibilityPrelude` keep the protocol's signatures;
  `refuseShared` takes one shared block at a time (`tailFractions`, `emptyHistory`, `tailRanges(negativeSettings:)`,
  `adapter(lastLevel:)`, `tailValueCounts(hint:)`), since the shared rows sit between game rows; `drawTier` lives on
  `QualityTierReading`, which each adopting core declares; `requestNext` also takes the presenter's `send`, so
  the messenger's tutorial step and refusal words still run; `GuideTutorialSteps.advance` may move two steps in one
  call, as the four presenters did.
- I4 (contract, P6 and P7 UI): `PuzzleStatusMirror.fill` also takes the level budget, and `sentence` and `message` are
  optional; `PuzzleGuideText.show` takes the hint level, and the note is a separate overload so games without a
  note are unchanged; Harmonic Helix uses `show` only (it is not a `PuzzleExperienceCore`).
- I5 (tests, T-011): the shared F022 check sends its nudge twice; a second place on cas-001's plinth c is refused
  (`stackFull`), so Spires passes `hint.next` (accepted twice, kept in the snapshot). F015's pure controller keeps the
  opening state and proposes a second action after the carry, which the core refuses; the test expects exactly one
  accepted action and at least as many proposed. The presenter keeps carry, selection and armed kind out of the
  snapshot cache key (they compile nothing) and keeps its own chosen plinth and kind (agent G's R7 deviations).

## Phase 9: Convergence

- [X] T-R03G0510-031 Lift the shader-variant fallback-and-retry body of F013/F038 (identical in Ripple Clockwork, Prism
  Symphony, Harmonic Archipelago and Color Alchemy Spires, 19 lines each: refused setup, typed reason, no lit part,
  non-blank unlit still, host keeps drawing, retry on a recreated context, lit parts back, close leaves no lit part and
  no leaked GL object) into `FaultChecks.shaderFallbackAndRetry` in VisualCoreExperienceHost over the drawing's
  `failSetupForTesting`, `fallbackReason` and `gpuParts`, with its own test, `///` docs and the API baseline; the four
  games keep their test method names and only build their drawing per plan research R2 (maximal reuse, owner 2026-12-03)
  and FR-R03G0510-012 (partial) — Verified 2026-12-05: 2026-12-05: FaultChecks.shaderFallbackAndRetry
  (FaultChecks+ShaderAndRelease.swift) adopted by RC, PS, HA, CAS with test names unchanged; conv1-faults-sim27 and
  -sim26 exit 0
- [X] T-R03G0510-032 Lift the two-finger release tail of F019/F044 (Ripple Clockwork, Prism Symphony, Harmonic
  Archipelago, Color Alchemy Spires: a one-pointer gesture plus a resting second pointer ending on the same timestamp,
  accepted equal to the pure count and at most 1, repeated ends add nothing and keep the digest, close) into
  `FaultChecks.twoFingerRelease` over the gesture's events, the second location and the game's pure-count and pointer
  closures; Harmonic Helix adopts it where its spiral drag can be given as events, otherwise its reason is recorded, per
  plan research R2 and FR-R03G0510-012 (partial) — Verified 2026-12-05: 2026-12-05: FaultChecks.twoFingerRelease and
  twoFingerEvents adopted by all five round-three games (HH builds its spiral drag as events); conv1-faults-sim27 and
  -sim26 exit 0 (5 suites, 19 tests each)
- [X] T-R03G0510-033 Prove T-031 and T-032: the VisualCoreRendering host-suite tests of the new bodies, every adopting
  game's FaultTests on sim-27.2 and sim-26.5 with unchanged test ids, `check_public_api.py`, the documented-API check
  per touched module, `check_package_manifest.py --write` for each adopting game with a package delta limited to its
  FaultTests file, the package README row, and the reference regression in two chunks per SC-R03G0510-006 and
  constitution XIII (partial) — Verified 2026-12-05: 2026-12-05: conv1-host-rendering-r2 exit 0
  (FaultChecksShaderAndReleaseTests 5; the first run failed to build on a missing import), conv1-api-baseline,
  conv1-api-documented, five conv1-delta checks (FaultTests only), README row, conv1-reference-1/2 and
  conv1-script-tests exit 0
