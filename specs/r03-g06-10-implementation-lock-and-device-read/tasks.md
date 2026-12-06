# Tasks: R03-G06-10 — Gradient Locksmith: Implementation lock and device-ready production packaging

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-10 --name <check> -- <command>`
  (relative paths, an argument list, no shell wrapper).
- **Commits:** commit after each task with explicit paths and no trailers; push once per gate or every 30 minutes,
  each push after `python3 scripts/prepush_scan.py`.
- **Order:** tests before the code they prove; agents draft both against contracts/api.md in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `Packages/VisualCore*/Package.swift`, `project.yml`,
    `Apps/VisualCore/App/ExperienceRegistry.swift`, `Apps/VisualCore/Tests/Unit/AppModelTests.swift`,
    `Catalog/registrations.json`, `Catalog/experiences.json`, the generated `scenario-manifest.json` and
    `package-manifest.json` files, `scripts/check_package_manifest.py`, `scripts/release_check.py`,
    `scripts/gradient_locksmith_regression.py`, `scripts/test_scripts.py`, `docs/api/*`, the documents, every run
    and every commit.
  - Agent A (Q2, Q3, Q7, Q8): `VisualCoreRendering/LevelSceneCacheSlot.swift`, `VisualCoreUI/PuzzleInputHosting.swift`
    (with `SingleViewHost.installInput`), `VisualCoreUI/LevelListView+Follow.swift`,
    `VisualCoreUI/PuzzleGuideWiring.swift` under `Packages/VisualCoreRendering/Sources/`, their tests.
  - Agent B (Q1, Q4, Q5, Q6): `VisualCoreExperience/PuzzleTutorialText.swift`, `GuideTutorialState.swift`,
    `PuzzleCoreParts+Refusal.swift`, and `VisualCoreExperienceHost/PuzzleMessenger.swift` (it takes the final class
    `ExperienceActionPort`, which lives in the host module; analysis A2), their tests.
  - Agent C (S5, S6, S7): `VisualCoreExperienceHost/ExperienceShellKit+Win.swift`, `PresenterChecks+Fallback.swift`,
    `FaultChecks+Keyboard.swift` under `Packages/VisualCoreRendering/Sources/`, their tests.
  - Agent D (S1 … S4): `VisualCoreExperience/ScenarioScript+Witness.swift`, `SchemaOneExampling.swift`, their tests
    (each game's own `exampleExperienceID` becomes `public` in its adoption; analysis A3).
  - Agent E: `GradientLocksmith/Scene/GradientLocksmithScenarios.swift`,
    `GradientLocksmith/Scene/GradientLocksmithSchemaExample.swift`,
    `GradientLocksmith/Scene/GradientLocksmithExperienceCore+QualityTier.swift` (analysis A5).
  - Agent F: `GradientLocksmith/SceneTests/GradientLocksmithScenarioTests.swift`.
  - Agent G: `GradientLocksmith/Experience/GradientLocksmithPresenter.swift`,
    `GradientLocksmith/Experience/GradientLocksmithExperience.swift`, the `PuzzleInputHosting` conformance in
    `GradientLocksmith/Experience/GradientLocksmithInputView.swift`.
  - Agent H: `GradientLocksmith/ExperienceTests/GradientLocksmithPresenterTests.swift`.
  - Agent I: `GradientLocksmith/ExperienceTests/GradientLocksmithFaultTests.swift`.
  - Agent J: `docs/apps/gradient-locksmith/device-rows.json`, `docs/apps/gradient-locksmith/device-campaign.md`.
  - Agent K: `Apps/VisualCore/Tests/Unit/GradientLocksmithCandidateTests.swift`,
    `Apps/VisualCore/Tests/UI/GradientLocksmith/GradientLocksmithUITests.swift`.
  - Agents L, M, N, O, P: the Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color Alchemy
    Spires adoptions (each game's Presenter, input view, Scenarios, SchemaExample and its presenter, fault and scenario
    test files only).
  - Agents draft in `scratchpad/g0610/<letter>/` only: no build, no commit, no edit of the repository tree.
- **Seeds and fixtures:** seed 0 for every scenario and test (gl-001 opening, R03-G06-08); the certified witnesses of
  gl-001 … gl-005 (`GradientLocksmithReplay.actions(for:)`); the 80 archived seeds of rows R03-G06-S001 … S080
  (round3.md lines 7352 … 7431) and the fault cases F001 … F050 (lines 7436 … 7485) verbatim; no clock, no random
  source. No placeholder level, no open-ended generation run.
- **Tags:** [device] tasks wait for ImplementationLock-100; [owner] items are recorded as BLOCKED_OWNER_ACTION by the
  device campaign, never done here.
- **Paths:** `HarmonicHelix/…`, `RippleClockwork/…`, `PrismSymphony/…`, `HarmonicArchipelago/…`,
  `ColorAlchemySpires/…`, `GradientLocksmith/…` are under `Packages/ExperiencesRound03/`; `VisualCoreExperience/…` is
  under `Packages/VisualCore/Sources/`.

## Phase 1: Setup

- [X] T-R03G0610-001 Check the duplicate rule (no Gradient Locksmith registration, presenter, scenario manifest,
  package manifest or device rows exist) and baseline: `swift build --package-path Packages/ExperiencesRound03` passes;
  run-check `baseline` (spec "Rejecting this feature as a duplicate"). — Verified 2026-12-06: Verified 2026-12-06: baseline exit=0 (.autonomy/migration/checks/R03-G06-10.baseline.json); no Locksmith registration, presenter, scenario manifest, package manifest or device rows

## Phase 2: Foundational — lifts Q1 … Q8, S1 … S7 and the five adoptions (blocks US1 and US2)

- [X] T-R03G0610-002 [P] Agent A drafts tests first, then Q2 `LevelSceneCacheSlot<Cache>` (`borrow(levelID:make:_:)`
  rebuilds only on a new level and restores the slot on a throw; `drop()` empties it), Q3 `PuzzleInputHosting` and
  `SingleViewHost.installInput(_:deliver:)` (swaps the hosted view, wires `onOutput`, clears the old view's), Q7
  `LevelListView.follow(_:listed:)` and Q8 `PuzzleGuideWiring.wire(…)`; the earlier games' list and guide behaviour
  reproducible (FR-R03G0610-012). Acceptance: T-006 `shared-rendering`. — Verified 2026-12-06: Verified 2026-12-06: shared-rendering exit 0 on sim-27.2 (LevelSceneCacheSlotTests, PuzzleInputHostingTests, LevelListFollowTests, PuzzleGuideWiringTests; Q7 follows LevelProgress, Q8 generic over the owner, Q3 on SceneInteractionView: implement amendment I1)
- [X] T-R03G0610-003 [P] Agent B drafts tests first, then Q1 `PuzzleTutorialText` and `GuideTutorialState<Text>`
  (step, dismissed cards; `instruction`, `card(levelID:)`, `acknowledge`, `advance` via `GuideTutorialSteps`,
  `follow`), Q4 `PuzzleMessenger.sendMoves(…)` (each move: control hook, send, refusal hook on a refusal; no port → no
  send), Q5 `PuzzleCoreParts.refusedCopy(…)` and Q6 `index(_:limit:)` (nil for non-finite, non-whole, negative or ≥
  limit; truncation at 1e6 as HA and CAS) and `presenterRefusal(…)`; HA's and CAS's refusal words reproduced
  (FR-R03G0610-012). Acceptance: T-006 `shared-host` (and `shared-rendering` for a host-module part). — Verified 2026-12-06: Verified 2026-12-06: shared-host exit 0 (GuideTutorialStateTests, PuzzleCorePartsRefusalTests: HA and CAS refusal words reproduced); PuzzleMessengerMovesTests in shared-rendering exit 0 (implement amendment I2)
- [X] T-R03G0610-004 [P] Agent C drafts tests first, then S5 `ExperienceShellKit.win(_:level:witness:solvedCode:)` and
  `curriculumEntry(_:_:)`, S6 `PresenterChecks.forcedLitFallback(…)` (forced setup failure → typed reason, digest
  unchanged, no probes, a non-blank unlit still), S7 `FaultChecks.keyboardHandoff(…)` (sharing `accessibilityTurn`'s
  tail); issues through `record` (FR-R03G0610-012). Acceptance: T-006 `shared-rendering`. — Verified 2026-12-06: Verified 2026-12-06: shared-rendering exit 0 (ExperienceShellKitWinTests, PresenterChecksFallbackTests, FaultChecksKeyboardTests; accessibilityTurn shares forwardedTail; implement amendment I3)
- [X] T-R03G0610-005 [P] Agent D drafts tests first, then S1 `ScenarioScript.playWitness(…)`, S2 `sendAlternating`
  and `spendAndFail`, S3 `failByPatterns(…)` proved on a test-only counter game, seed 0, each producing the entries the
  five games' own loops produce; S4 `SchemaOneExampling` with the three defaults and `exampleExperienceID` public
  (FR-R03G0610-012). Acceptance: T-006 `shared-host`. — Verified 2026-12-06: Verified 2026-12-06: shared-host exit 0 (ScenarioScriptWitnessTests 11, SchemaOneExamplingTests 3; each lift equals the games' own loop; implement amendment I4)
- [X] T-R03G0610-006 Lead installs T-002 … T-005; `swift test --package-path Packages/VisualCore` (`shared-host`); the
  VisualCoreRendering tests on sim-27.2 (`shared-rendering`); `check_public_api.py --update` then check
  (`api-baseline`); `check_documented_api.py` on each touched module (`api-documented`, `api-documented-host`,
  `api-documented-ui`, `api-documented-rendering`). — Verified 2026-12-06: Verified 2026-12-06: shared-host, shared-rendering, api-baseline (6,188 declarations), api-documented, api-documented-host, api-documented-ui, api-documented-rendering all exit 0
- [X] T-R03G0610-007 [P] Agents L, M, N, O, P draft the Helix (Q1, Q4, Q8, S1, S3, S4, S5, S7), Ripple (Q1, Q2, Q4,
  Q5, Q7, Q8, S1, S3, S4, S5, S7), Prism (Q1 … Q5, Q7, Q8, S1, S2, S4, S5, S7), Archipelago and Spires (all lifts)
  adoptions, with Spires' cleanup (`ArchivedScenarioMoving`, `moves`, `refuseShared`, `ArchivedScenarioChecks` in its
  scenario tests); every public name used elsewhere, every word, identifier, probe and test method name kept
  (FR-R03G0610-012; SC-R03G0610-006). Acceptance: T-008. — Verified 2026-12-06: drafts by agents L, M, N, O, P installed and retested by the lead (T-008)
- [X] T-R03G0610-008 Lead installs each adoption alone: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path
  Packages/ExperiencesRound03 --filter <Game>Scenario`, `git diff --exit-code` on its `scenario-manifest.json`
  (`manifests-identical-<game>`), the game's presenter and fault suites on sim-27.2 and sim-26.5 through its regression
  script (`adoption-<game>-sim27`, `-sim26`), its package manifest `--write` then `--since <base> --allow <adopted
  files>` (`<game>-package-delta`). — Verified 2026-12-06: manifests-identical-{helix,ripple,prism,archipelago,spires} exit 0; adoption-<game>-sim27 and -sim26 exit 0 for all five (Ripple sim27 on the rerun -2 after a 180 s load timeout in the unchanged RippleClockworkGoldenTests); <game>-package-delta exit 0 (Helix on -3 after I6)

## Phase 3: User Story 1 — Gradient Locksmith opens inside the one app (P1) 🎯 MVP

**Independent test**: a debug build with `-vcCandidates -uitestEntitlement premium` opens Gradient Locksmith to a
rendered first frame and solves gl-001; without the entitlement it is refused; without `-vcCandidates` it is absent.

- [X] T-R03G0610-009 [P] [US1] Agent E drafts `GradientLocksmithSchemaExample.swift`:
  `GradientLocksmithExperienceCore: SchemaOneExampling` (S4), version 1, the fresh opening's R03-G06-07 progress
  payload in the shape `GradientLocksmithSave.migrateOneToTwo` accepts; it restores to a core whose digest equals a
  fresh preparation's (FR-R03G0610-003; research R4). Acceptance: T-020. — Verified 2026-12-06: host-scenarios exit 0 (theSchemaOneExampleRestoresToAFreshOpening in GradientLocksmithScenarioTests); app-unit exit 0 (GradientLocksmithCandidateTests registers the example)
- [X] T-R03G0610-010 [P] [US1] Agent H drafts `GradientLocksmithPresenterTests.swift` on the kits (simulator, written
  first): prepare seed 0, activate, draw one frame non-blank with the two backdrop probes "dark"; panel controls
  select wheel 1 and turn it right (digest changes as the core's); the summary names level 1, its wheels and its
  pins; tiers 0 … 3 keep the digest; the forced fallback (S6) keeps the digest and declares no probe; teardown and a
  memory warning leave zero live GL objects; 12 open/close cycles grow memory under 2 MiB; gl-001 won through S5
  (SC-R03G0610-003; research R9). Acceptance: T-013. — Verified 2026-12-06: sim27-presenter-3 and sim26-presenter exit 0 (GradientLocksmithPresenterTests with the fault suite, 27 tests); shared helper merged into GradientLocksmithShellTest.swift
- [X] T-R03G0610-011 [P] [US1] Agent I drafts `GradientLocksmithFaultTests.swift` on `FaultChecks`: the fourteen
  shared bodies, `shaderFallbackAndRetry`, `twoFingerRelease`, `keyboardHandoff` (S7), plus one test per remaining
  GL-side fault kind of research R3a, named by case ids F001 … F050, seed 0, digest unchanged and the drawing recovered
  or a typed failure (FR-R03G0610-005). Acceptance: T-013. — Verified 2026-12-06: sim27-presenter-3 and sim26-presenter exit 0 (GradientLocksmithFaultTests)
- [X] T-R03G0610-012 [P] [US1] Agent G drafts `GradientLocksmithPresenter.swift` per research R7 (L4 … L10, P5 … P8,
  Q1 … Q8; `LitEffectSlot` with `requiresLitFrame` true, `WarmProgramSet` over the twelve programs of
  `GradientLocksmithShaders.programOrder`, `TierSnapshotCache` of the lock scene, `LevelSceneCacheSlot`, prefix "gl.",
  summary prefix "Gradient Locksmith.") and `GradientLocksmithExperience.swift` (`id` `r03-g06.gradient-locksmith`,
  public `make(id:storage:reduceMotion:reduceFlashing:) -> any Experience`, internal test `make` returning
  `ExperienceShell<GradientLocksmithPresenter>`); `GradientLocksmithLitDrawing` gains `LitFallbackReporting`
  conformance (it has `fallbackReason` and `releaseGPU()`, not the conformance) (FR-R03G0610-002, 004).
  Acceptance: T-013. — Verified 2026-12-06: sim27-presenter-3, sim26-presenter, app-ui exit 0
- [X] T-R03G0610-013 [US1] Lead adds `VisualCoreExperienceHost` to the `GradientLocksmithExperience` and
  `GradientLocksmithExperienceTests` targets in `Packages/ExperiencesRound03/Package.swift` (`package-deps`), installs
  T-010 … T-012 and runs the presenter and fault tests on sim-27.2 and sim-26.5; run-checks `sim27-presenter`,
  `sim26-presenter`. — Verified 2026-12-06: package-deps, sim27-presenter-3 (27 tests), sim26-presenter (27 tests) exit 0; the first two sim27 attempts failed on a test-helper compile error and a reused result-bundle name
- [X] T-R03G0610-014 [US1] Lead links and registers the candidate: `project.yml` (products GradientLocksmithCore,
  GradientLocksmithScene, GradientLocksmithExperience), `xcodegen generate`, `ExperienceRegistry.swift` (imports,
  `fileprivate static var gradientLocksmith`, `candidates = [gradientLocksmith]` with the schema-1 example, opening
  seed 0 and the scenario manifest under DEBUG or VISUALCORE_AUTOMATION), `AppModelTests.swift` (the synthetic
  candidate id moves from `r03-g06.gradient-locksmith` to the next catalog id) (FR-R03G0610-001, 003); run-check
  `app-build-for-testing`. — Verified 2026-12-06: app-build-for-testing exit 0; app-unit exit 0 (AppModelTests synthetic candidate r03-g07.bessel-fountain)
- [X] T-R03G0610-015 [US1] Lead adds the `Catalog/registrations.json` entry (capabilities, `level-0` … `level-3`, a
  palette from `LockLookTable`, content {curriculum digest, 100}, manifest path, permissions [], summary "≤ 300
  characters"), runs `python3 scripts/build_catalog.py` then `--check` and `CatalogSearchTests`; `available` stays false
  (FR-R03G0610-006); run-check `real-catalog`. — Verified 2026-12-06: build_catalog --check PASS (100 experiences, 55 available); real-catalog-2 exit 0 (RealCatalogTests registered list gains the candidate); app-unit exit 0 (CatalogSearchTests)
- [X] T-R03G0610-016 [P] [US1] Agent K drafts `GradientLocksmithCandidateTests.swift` (not in `all`; in `candidates`
  with a manifest and the schema-1 example; refused `.notEntitled` without the entitlement; available count unchanged
  without `-vcCandidates`) and `GradientLocksmithUITests.swift` (launch `-vcCandidates -uitestEntitlement premium`,
  open Gradient Locksmith, first frame, solve gl-001 with panel buttons (wheel 2, Turn right, Check), read the solved
  text, attach a screenshot) (FR-R03G0610-011; research R8). — Verified 2026-12-06: app-unit exit 0 (161 tests), app-ui exit 0 (gl-001 solved with panel buttons)
- [X] T-R03G0610-017 [US1] Lead installs T-016, adds the UI chunk `"n6": ["GradientLocksmithUITests"]` (key checked
  unused, analysis A6) to `release_check.py` and `SERIAL_CHUNKS`, builds the app for testing on sim-27.2 and runs the
  chunks `GradientLocksmithCandidateTests`, `AppModelTests`, `CatalogSearchTests`, `GradientLocksmithUITests`;
  run-checks `app-unit`, `app-ui` (SC-R03G0610-001). — Verified 2026-12-06: xcodegen generate; app-build-for-testing, app-unit, app-ui exit 0; chunk n6 in release_check.py and SERIAL_CHUNKS

## Phase 4: User Story 2 — The verification runner can run the scenarios (P1)

**Independent test**: `verify_experiences.py --only r03-g06.gradient-locksmith --dry-run` plans the scenarios with
no content shortfall.

- [X] T-R03G0610-018 [P] [US2] Agent F drafts `GradientLocksmithScenarioTests.swift` on `ArchivedScenarioChecks`
  (first): 141 scenarios with unique names in order, counts 80 and 50, titles from `GradientLocksmithScenarios.plan`,
  every entry's control among the 12 declared, every scenario replayed twice to its expected digests and outcome,
  `completion`, `full-playthrough` and `ios-compatibility` `level-solved`, `rejection` all refused, manifest < 4 MiB,
  the committed file equal to a regeneration and rewritten only with `UPDATE_SCENARIO_MANIFEST=1`; the schema-1
  example of T-009; any rejection row left out for want of a reachable case recorded with its reason
  (SC-R03G0610-002). Acceptance: T-020. — Verified 2026-12-06: host-scenarios exit 0
- [X] T-R03G0610-019 [P] [US2] Agent E drafts `GradientLocksmithScenarios.swift` per contracts/api.md and research
  R3/R3a: `plan` (R03-G06, "gl-", the 80 archived seeds), the backdrop probes through L3, the moves on S1 … S3 and
  `ArchivedScenarioMoving` (witness through `GradientLocksmithReplay.actions(for:)`, whose `GradientLocksmithAction`
  turns map to `lock.turn [wheel, direction]` as Spires maps its actions, analysis A4; the iOS analog the witness turns
  stably sorted by wheel, else the witness order; the rejection set with `fixedWheel`, `gearedWheel`, `badDirection`,
  nothing to undo or redo, a locked `level.open`, `no-solution`; the injections `lock.turn [6, 1]`, `[w0, 0.5]`,
  `[-1, 1]`, `[w0, 2]`, `[n, 1]`), the rest from the L2, P5 defaults and `refuseShared` (FR-R03G0610-005).
  Acceptance: T-020. — Verified 2026-12-06: host-scenarios exit 0; manifest unchanged on the rerun
- [X] T-R03G0610-020 [US2] Lead installs T-009, T-018 and T-019 after T-008, generates
  `GradientLocksmith/scenario-manifest.json` with `UPDATE_SCENARIO_MANIFEST=1`, reruns without the switch
  (`host-scenarios`), then the runner's dry run and content audit for the id (`runner-plan`, `content-audit`) (US2;
  SC-R03G0610-002). — Verified 2026-12-06: host-scenarios, runner-plan, content-audit exit 0

## Phase 5: User Story 3 — The package is accounted for by hash (P2)

**Independent test**: the check passes on the tree and fails a changed, a missing and an unlisted file by path.

- [X] T-R03G0610-021 [US3] Lead adds the Locksmith row of research R5 to `scripts/check_package_manifest.py` (shader
  names vertex, backdrop-vertex, fragment-0 … fragment-11; pins `pinnedShaderDigests` of
  `GradientLocksmithGoldenFrameTests.swift`; curriculum `Core/Resources/GradientLocksmithCurriculum.json`) and its
  docstring (FR-R03G0610-007, 008); run-check `package-manifest-row`. — Verified 2026-12-06: package-manifest-row exit 0; GradientLocksmithPackageManifestCheckTests pass
- [X] T-R03G0610-022 [US3] Lead writes `docs/apps/gradient-locksmith/package-manifest.json` with `--write` after the
  last source change, adds release-check step `package-manifest-r03-g06` and the regression part `package`, adds the
  `GradientLocksmithPackageManifestCheckTests` class on L11; run-check `package-manifest` (SC-R03G0610-004). — Verified 2026-12-06: package-manifest exit 0 (83 files, written after the last source change); GradientLocksmithRegressionTests and GradientLocksmithPackageManifestCheckTests pass

## Phase 6: User Story 4 — The device campaign knows what to run (P2)

**Independent test**: `check_device_rows.py --experience r03-g06.gradient-locksmith` passes with 8 rows.

- [X] T-R03G0610-023 [P] [US4] Agent J drafts `docs/apps/gradient-locksmith/device-rows.json` (GL-D1 … GL-D8 of the
  Clarifications, devices DEV1/2/3-R03-G06, the device scenarios, status "pending device campaign", the 30-minute
  stress on D3 only, D3 never updated from iPadOS 26.5, covering T-R03G0604-020, T-R03G0605-024, T-R03G0606-033,
  T-R03G0607-026, T-R03G0608-024, T-R03G0609-026) and `device-campaign.md` (FR-R03G0610-009, 010). — Verified 2026-12-06: device-rows exit 0 (GL-D1 … GL-D8)
- [X] T-R03G0610-024 [US4] Lead installs T-023, adds release-check step `device-rows-r03-g06`, adds the
  `GradientLocksmithDeviceRowsCheckTests` class on L11; run-check `device-rows` (SC-R03G0610-005). — Verified 2026-12-06: device-rows exit 0; GradientLocksmithDeviceRowsCheckTests pass; release step device-rows-r03-g06

## Phase 7: User Story 5 — No device success is claimed (P3)

- [X] T-R03G0610-025 [US5] Lead confirms DEV1/2/3-R03-G06 pending and no file under `docs/apps/gradient-locksmith/` or
  the README states a device result (pattern `"result"|measured|passed on (D1|D2|D3|device)`); run-check
  `no-device-claims` (SC-R03G0610-008). — Verified 2026-12-06: no-device-claims exit 0; no device-result pattern under docs/apps/gradient-locksmith/
- [ ] T-R03G0610-026 [device] After ImplementationLock-100: run GL-D1 … GL-D8 on D1, D2, D3 in order (the stress
  session on D3 only); every device handling step is [owner] and recorded as BLOCKED_OWNER_ACTION when not done;
  evidence ids DEV1-R03-G06, DEV2-R03-G06, DEV3-R03-G06.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0610-027 Lead runs `scripts/test_scripts.py` alone and the six regression commands (memory parts alone);
  run-checks `script-tests`, `locksmith-regression`, `spires-regression`, `archipelago-regression`,
  `prism-regression`, `ripple-regression`, `helix-regression`. — Verified 2026-12-06: script-tests-2 exit 0 (1,250+ tests; the first attempt failed only on the pinned app-product list, fixed); locksmith-, spires-, archipelago-, prism-, ripple-, helix-regression exit 0 (every part PASS, stills unchanged)
- [X] T-R03G0610-028 Lead runs the CI local mirror in two halves (`ci-local-a`, `ci-local-b`, SC-R03G0610-007), the
  VisualCore host suite (`vc-host`) and the reference regression in two chunks (`reference-1`, `reference-2`). — Verified 2026-12-06: ci-local-a, ci-local-b, vc-host, reference-1, reference-2 exit 0
- [X] T-R03G0610-029 Lead updates `README.md` (R03-G06 row, date), `Packages/VisualCore/README.md` and
  `Packages/VisualCoreRendering/README.md` rows for Q1 … Q8, S1 … S7, `docs/automatedtesting.md` (the lessons of this
  gate); runs `validate_autocreator.py`; run-checks `docs`, `autocreator` (FR-R03G0610-012). — Verified 2026-12-06: README (R03-G06 row, 60 round-three features, package row), VisualCore and VisualCoreRendering READMEs (Q1 … Q8, S1 … S7), docs/automatedtesting.md (R03-G06-10 lessons); docs and autocreator exit 0
- [X] T-R03G0610-030 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check`
  (`catalog`) as the last step before seal and record. — Verified 2026-12-06: speckit-converge 2026-12-06: 0 findings, nothing appended; catalog exit 0 as the last check

## Dependencies

Phase 1 → Phase 2 (T-006 needs T-002 … T-005; T-008 needs T-006 and T-007) → US1 (T-013 needs T-010 … T-012; T-014
needs T-012 and T-020's manifest; T-017 needs T-014 … T-016) and US2 (T-020 needs T-008, T-009, T-018, T-019) → US3
(T-022 after the last source change) and US4 (independent of US1) → US5 → Polish → T-030. T-026 waits for
ImplementationLock-100.

## Parallel execution

- Wave 1: agents A, B, C, D (lifts), E, F (Locksmith scenarios and their tests against contracts/api.md), J (device
  rows): seven file sets, no overlap.
- Wave 2 after T-006: agents L, M, N, O, P (adoptions) and G (presenter); the lead installs each adoption alone.
- Wave 3 after T-013's install of G: agents H, I, K.
- On the lead: T-006 first (shared pieces), then T-008 per game, T-020 while presenter tests run, T-021 and T-024
  while app tests run.

## Implementation strategy

The shared pieces and the five earlier games' unchanged output come first, so Locksmith builds on proven shared
code. MVP is US1 (candidate opens in the app); US2 follows from the same registration; US3 and US4 close the
packaging; US5 and polish seal the gate. The package manifests are written last, after every source of the gate is
final.

## Analysis amendment log (2026-12-06)

- A1 (medium, wrong name): VisualCoreUI has no `PuzzleGuideView`; the guide panel is `GuidePanelView`
  (`VisualCoreUI/GuidePanelView.swift`), and `LevelListView` is generic over `LevelProgressRules`. Q8's contract now
  names `GuidePanelView` and a generic `LevelListView<Rules>`.
- A2 (medium, module boundary): `ExperienceActionPort` is a final class in VisualCoreExperienceHost; Q4's
  `PuzzleMessenger` therefore lives in `VisualCoreExperienceHost/PuzzleMessenger.swift` (agent B), as R03-G05-10's
  `requestNext` did. contracts/api.md amended.
- A3 (medium, wrong fact): `exampleExperienceID` is not a VisualCore declaration; each game declares its own
  internal `static let exampleExperienceID: String` in its SchemaExample file. S4's `SchemaOneExampling` requires
  `static var exampleExperienceID: String { get }`, and each adopting game makes its own `public` (an addition to
  that game's surface, no VisualCore baseline line). research R2's "makes `exampleExperienceID` public" is read this
  way; contracts/api.md amended (type `String`, not `ExperienceID`).
- A4 (low, underspecified): `GradientLocksmithReplay.actions(for:)` (Core) returns `[GradientLocksmithAction]`, not
  control entries; the scenarios map each turn to `lock.turn [wheel, direction]` as Spires maps its actions.
- A5 (medium, omission): Gradient Locksmith's core has `qualityTier` but no `QualityTierReading` conformance, which
  P6's `drawTier(lookCount:)` needs; agent E adds the one-line conformance file, as Spires has.
- A6 (low, choice): the UI chunk key `n6` is unused in `release_check.py` (`n5` is Spires); T-017 names it. The
  palette type is `LockLookTable` (`GradientLocksmithLook.swift`); T-015 names it.
- A7 (checked, no change): `GradientLocksmithShaders.programOrder` is internal (the presenter is in the same
  module); `pinnedShaderDigests` is in `GradientLocksmithGoldenFrameTests.swift`; `GradientLocksmithSave` documents
  the 1 → 2 step `migrateOneToTwo(_:)`; the curriculum file is `Core/Resources/GradientLocksmithCurriculum.json`; the
  lit and geometry drawings have `releaseGPU()` and the lit one `fallbackReason`. Game identity: the one unique
  mechanic (geared hue wheels whose turns propagate along a drive tree to followers) and shader signature (the twelve
  programs and 14 pins of R03-G06-09) are unchanged and hashed. Runtime: iOS 27.2 and 26.5 simulators; GLES 3.0
  sources pinned, no shader change; GL work on the main actor (`@MainActor` presenter); no device identity in any
  artifact (DEV ids only).
- Stale assumptions to verify at implement: the five games' exact adoption sets of T-007 (agents re-read each file);
  every injection and rejection row reachable on its stated level (T-018 records any omission); the Q6 truncating
  index giving HA's and CAS's words byte-identical.
- Coverage: FR-001 T-014; FR-002 T-012; FR-003 T-009, T-014; FR-004 T-010, T-012; FR-005 T-011, T-018, T-019;
  FR-006 T-015; FR-007, 008 T-021, T-022; FR-009, 010 T-023, T-024; FR-011 T-016, T-017; FR-012 T-002 … T-008,
  T-029; SC-001 … 008 by T-017, T-020, T-013, T-022, T-024, T-008/T-027, T-028, T-025. 12/12 FR, 8/8 SC; device
  work only in T-026 [device]; no constitution conflict; no critical finding. Re-run after the amendments: no blocker.

## Implement amendment log (2026-12-06)

- I1 (contract, Q2, Q3, Q7, Q8): `LevelSceneCacheSlot` also exposes read-only `cache` and `levelID`;
  `PuzzleInputHosting` has `associatedtype Output` and `cancelGesture()`, and `SceneInteractionView` conforms once, so
  every game's input view conforms with no game code; `installInput(_:deliver:)` takes the view and a
  `(View.Output) -> Void`; Q7 is `LevelListView.follow(_ progress:) -> Bool` (the games compare progress, not ids; each
  presenter's `listedProgress` goes); Q8 `PuzzleGuideWiring.wire(_:guide:levels:acknowledge:hint:open:refused:)` holds
  the owner weakly and takes `GuidePanelView` and `LevelListView<Rules>`.
- I2 (contract, Q1, Q4, Q5, Q6): the tutorial enums have no three texts; `PuzzleTutorialText` requires their three
  shared statics `restore(step:)`, `instruction(progress:levelID:enabled:)`, `ideaCard(levelID:progress:enabled:)`, and
  each game adds an empty conformance in its Core module; `GuideTutorialState(moveControls:first:second:)`, and
  `acknowledge` returns the `GuideAcknowledgement`; `PuzzleMessenger.sendMoves` is a static on the existing
  `PuzzleMessenger` class (file `PuzzleMessenger+Moves.swift`) over the game's moves with a `control` mapping and an
  autoclosure port; `refusedCopy` and `presenterRefusal` take the codes from `Core.Game.Codes`; Q6 `index` keeps HA's
  and CAS's exact semantics (nil for nil, NaN, infinity or |v| > 1e6, else `Int(v)` truncated), not tasks.md's wording.
- I3 (contract, S5, S6, S7): `curriculumEntry` takes the 1-based number and throws "no curriculum entry n"; `win` is
  synchronous with a witness closure (asked after `level.open`, as the games did); `forcedLitFallback` takes the
  closure set of `shaderFallbackAndRetry` (drawing, gpuParts, force, nudge, probeCount, play); `keyboardHandoff` takes
  `resolve`, an optional `lookup` and a `focus` closure returning a `KeyboardHandoff`, and shares its tail with
  `accessibilityTurn` (`forwardedTail`); only failure-path texts of a bare `#require` gained words.
- I4 (contract, S1–S4): there is no `ControlEntry` type; the lifts take the games' `(control:, values:)` tuples;
  `SchemaOneExampling` requires the id, seed and payload each game already has, and its defaults keep the games'
  signatures (`schemaOneRestoredDigest(id:) -> StateDigest?`, `schemaOneExample() -> ExperienceSnapshot?`).
- I5 (Locksmith scenarios, T-019): gl-001 … gl-005 have one free wheel, so w0 = 1 and the wheel-sorted iOS order equals
  the witness order; `gearedWheel` never occurs on a reachable level and is left out of `rejection` with its reason in
  the file header (`budgetExhausted`, `levelEnded` and `staleTick` cannot occur at the opening either); the fail pair is
  the first (+1, −1) / (−1, +1) pair the lock does not open (gl-001's budget 5 is odd), as Spires; the probes are
  `GradientLocksmithFrameProbes` (top-left, bottom-left, "dark") behind the protocol's `[String: String]`.
- I6 (T-008 package delta): an adoption adds a file (each game's `Core/<Game>Tutorial+Text.swift`, the empty
  `PuzzleTutorialText` conformance of I2), and `check_package_manifest.py --since --allow` refused every new file as
  `unlisted`; `delta` now accepts `changed <path>` or `unlisted <path>` of an allowed path (any other difference still
  fails), proved by `RippleClockworkPackageManifestCheckTests.test_since_allows_only_the_named_changes`
  (`delta-allows-added`). The new file is staged before `--write`, since the manifest lists tracked files only.
