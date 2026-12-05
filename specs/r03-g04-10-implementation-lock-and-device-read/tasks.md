# Tasks: R03-G04-10 — Harmonic Archipelago: Implementation lock and device-ready production packaging

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G04-10 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; push once per gate or every 30 minutes.
- **Order:** tests before the code they prove; agents draft both against contracts/api.md in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `Packages/VisualCore*/Package.swift`, `project.yml`,
    `Apps/VisualCore/App/ExperienceRegistry.swift`, `Apps/VisualCore/Tests/Unit/AppModelTests.swift`,
    `Catalog/registrations.json`, `Catalog/experiences.json`, the generated `scenario-manifest.json` and
    `package-manifest.json` files, `scripts/release_check.py`, `scripts/harmonic_archipelago_regression.py`,
    `scripts/test_scripts.py` (L11), `docs/api/*`, the documents, every run and every commit.
  - Agent A (L1, L2, L3): `VisualCoreExperience/SchemaOneExample.swift`, `VisualCoreExperience/BackdropFrameProbes.swift`,
    the defaults in `VisualCoreExperience/ArchivedScenarioBuilder.swift`, their tests under
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/`.
  - Agent B (L4, L5, L6): `VisualCoreExperience/TierSnapshotCache.swift`,
    `VisualCoreExperience/PuzzleCoreParts+Presenter.swift`, `VisualCoreExperience/PuzzleSummaryText.swift`, their tests.
  - Agent C (L7, L8): `Packages/VisualCoreRendering/Sources/VisualCoreRendering/WarmProgramSet.swift`,
    `LitEffectSlot.swift`, their tests.
  - Agent D (L9, L10): `Packages/VisualCoreRendering/Sources/VisualCoreUI/PuzzleStatusMirror.swift`,
    `PuzzlePanelScaffold.swift`, their tests.
  - Agents E, F, G: the Helix, Ripple, Prism adoptions (each game's Presenter, Scenarios, SchemaExample and
    FrameProbes files only).
  - Agent H: `HarmonicArchipelago/Scene/HarmonicArchipelagoScenarios.swift`,
    `HarmonicArchipelago/Scene/HarmonicArchipelagoSchemaExample.swift`.
  - Agent I: `HarmonicArchipelago/Experience/HarmonicArchipelagoPresenter.swift`,
    `HarmonicArchipelago/Experience/HarmonicArchipelagoExperience.swift`.
  - Agent J: `HarmonicArchipelago/SceneTests/HarmonicArchipelagoScenarioTests.swift`.
  - Agent K: `HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoPresenterTests.swift`.
  - Agent L: `HarmonicArchipelago/ExperienceTests/HarmonicArchipelagoFaultTests.swift`.
  - Agent M: `scripts/check_package_manifest.py` (one row), `docs/apps/harmonic-archipelago/device-rows.json`,
    `docs/apps/harmonic-archipelago/device-campaign.md`.
  - Agent N: `Apps/VisualCore/Tests/Unit/HarmonicArchipelagoCandidateTests.swift`,
    `Apps/VisualCore/Tests/UI/HarmonicArchipelago/HarmonicArchipelagoUITests.swift`.
  - Agents draft in `scratchpad/r03-g04-10/<letter>/` only: no build, no commit, no edit of the repository tree.
- **Seeds and fixtures:** seed 0 for every scenario and test (ha-001 opening, R03-G04-08); the certified witnesses of
  ha-001 … ha-005 from the R03-G04-03 curriculum; the 80 archived seeds of rows R03-G04-S001 … S080 (round3.md lines
  5222 … 5301) verbatim; no clock, no random source. No placeholder level, no open-ended generation run.
- **Tags:** [device] tasks wait for ImplementationLock-100; [owner] items are recorded as BLOCKED_OWNER_ACTION by the
  device campaign, never done here.
- **Paths:** `HarmonicHelix/…`, `RippleClockwork/…`, `PrismSymphony/…`, `HarmonicArchipelago/…` are under
  `Packages/ExperiencesRound03/`; `VisualCoreExperience/…` is under `Packages/VisualCore/Sources/`.

## Phase 1: Setup

- [X] T-R03G0410-001 Check the duplicate rule (no Harmonic Archipelago registration, presenter, scenario manifest,
  package manifest or device rows exist) and baseline: `swift build --package-path Packages/ExperiencesRound03`
  passes; run-check `baseline` (spec "Rejecting this feature as a duplicate"). — Verified 2026-12-04: baseline exit=0 (.autonomy/migration/checks/R03-G04-10.baseline.json); no Archipelago registration, presenter, scenario manifest, package manifest or device rows

## Phase 2: Foundational — lifts L1 … L11 and the three adoptions (blocks US1 and US2)

- [X] T-R03G0410-002 [P] Agent A drafts tests first, then L1 `SchemaOneExample.migrationExample`, L2 the
  `ArchivedScenarioGame` defaults (`scenarios()`, `manifest(for:)`, `open`, `reach`, `watch`, requirements
  `levelID(number:)`, `keptActionCount(level:)`) and `ScenarioScript.refuse`, L3 `BackdropFrameProbes`, per
  contracts/api.md; a test-only counter game (seed 0) proves the defaults give the same 141 scenarios as the
  builder's explicit members, nil on another id, the schema example restoring to the fresh digest
  (FR-R03G0410-012). Acceptance: T-006 `shared-host`. — Verified 2026-12-04: shared-host exit 0 (ArchivedScenarioGameDefaultsTests, SchemaOneExampleTests, BackdropFrameProbesTests); contract differences in the implement amendment log
- [X] T-R03G0410-003 [P] Agent B drafts tests first, then L4 `TierSnapshotCache` (one compile per key and tier,
  `keepOnly` drops other tiers), L5 the `PuzzleCoreParts` helpers, `PuzzleInputSource`, `PuzzleHintKey`,
  `GuideComfort.init(settings:reduceMotion:reduceFlashing:system:)`, L6 `PuzzleSummaryText.compose` (each earlier
  game's exact sentence reproduced from its inputs) (FR-R03G0410-012). Acceptance: T-006 `shared-host`. — Verified 2026-12-04: shared-host exit 0 (TierSnapshotCacheTests, PuzzlePresenterPartsTests, PuzzleSummaryTextTests)
- [X] T-R03G0410-004 [P] Agent C drafts tests first, then L7 `WarmProgramSet` (first failure by name, release twice
  safe) and L8 `LitFallbackReporting` and `LitEffectSlot` (probes gate with `requiresLitFrame`, teardown leaves zero
  live objects in a recording registry) (FR-R03G0410-012). Acceptance: T-006 `shared-rendering`. — Verified 2026-12-04: shared-rendering exit 0 on sim-27.2 (WarmProgramSetTests, LitEffectSlotTests in the full VisualCoreRendering run)
- [X] T-R03G0410-005 [P] Agent D drafts tests first, then L9 `PuzzleStatusMirror` and L10 `PuzzlePanelScaffold`
  (identifiers through the caller's function, `hasHint`, `tagsHostedViews`; the three earlier panels' identifiers,
  labels and order reproducible) (FR-R03G0410-012). Acceptance: T-006 `shared-rendering`. — Verified 2026-12-04: shared-rendering exit 0 (PuzzlePanelScaffoldTests, 8 passed)
- [X] T-R03G0410-006 Lead installs T-002 … T-005; `swift test --package-path Packages/VisualCore` (`shared-host`);
  the VisualCoreRendering tests on sim-27.2 (`shared-rendering`); `check_public_api.py --update` then check
  (`api-baseline`); `check_documented_api.py --sources Packages/VisualCore/Sources` and the rendering sources
  (`api-documented`); adds L11 `RoundThreePackagingChecks` to `scripts/test_scripts.py` with Helix's, Ripple's and
  Prism's package-manifest and device-row classes inheriting it, every method name kept. — Verified 2026-12-04: shared-host, shared-rendering, api-baseline (5,359 declarations), api-documented, api-documented-rendering, api-documented-rendering-ui all exit 0; L11 mixins in 8cc40806f
- [X] T-R03G0410-007 [P] Agents E, F, G draft the Helix (L1, L2, L3, L7, L10, and L4/L8 where its types fit), Ripple
  and Prism (all lifts) adoptions; every public name kept (FR-R03G0410-012; SC-R03G0410-006). Acceptance: T-008. — Verified 2026-12-04: agents E, F, G drafts installed one at a time; every public name kept (forwards and typealiases), Ripple's snapshot key made Hashable at install
- [X] T-R03G0410-008 Lead installs each adoption alone: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path
  Packages/ExperiencesRound03 --filter <Game>Scenario`, `git diff --exit-code` on its `scenario-manifest.json`
  (`manifests-identical-<game>`), the game's SaveTests and presenter suites on sim-27.2 and sim-26.5 through its
  regression script (`adoption-<game>-sim27`, `-sim26`), its package manifest `--write` then `--since <base>
  --allow <adopted files>` (`<game>-package-delta`). — Verified 2026-12-04: Helix, Ripple, Prism: manifests-identical-<game> exit 0, adoption-<game>-sim27/-sim26 exit 0 (Ripple's iOS 27 rerun alone, -sim27-3), <game>-package-delta exit 0

## Phase 3: User Story 1 — Harmonic Archipelago opens inside the one app (P1) 🎯 MVP

**Independent test**: a debug build with `-vcCandidates -uitestEntitlement premium` opens Harmonic Archipelago to a
rendered first frame and solves ha-001; without the entitlement it is refused; without `-vcCandidates` it is absent.

- [X] T-R03G0410-009 [P] [US1] Agent H drafts `HarmonicArchipelagoSchemaExample.swift`:
  `HarmonicArchipelagoExperienceCore.schemaOneMigrationExample() -> MigrationExample?` through L1, version 1, the
  fresh opening's R03-G04-07 progress payload in the shape `HarmonicArchipelagoSave.migrateOneToTwo` accepts; it
  restores to a core whose digest equals a fresh preparation's (FR-R03G0410-003; research R4). Acceptance: T-017. — Verified 2026-12-04: HarmonicArchipelagoSchemaExample through L1 (d2e42c06c); restores to the fresh digest in HarmonicArchipelagoScenarioTests (host-scenarios-pre exit 0)
- [X] T-R03G0410-010 [P] [US1] Agent K drafts `HarmonicArchipelagoPresenterTests.swift` (simulator, written first):
  prepare seed 0, activate, draw one frame non-blank with probes `backdrop-top-left` and `backdrop-bottom-left`
  "dark"; panel controls tune and set an island (digest changes as the core's); the summary names level 1, its
  islands and bridges; tiers 0 … 3 keep the digest; the forced fallback keeps the digest and declares no probe;
  teardown and a memory warning leave zero live GL objects; 12 open/close cycles grow memory under 2 MiB
  (SC-R03G0410-003). Acceptance: T-013. — Verified 2026-12-04: HarmonicArchipelagoPresenterTests (7) and PresenterMemoryTests: sim27-presenter, sim26-presenter exit 0
- [X] T-R03G0410-011 [P] [US1] Agent L drafts `HarmonicArchipelagoFaultTests.swift`: one test per GL-side fault kind
  of research R3a (as Prism's: context recreation, rapid pause/resume, NaN payload, end-of-level save, tier switch,
  rotation, motion reduction, screen reader focus, corrupt save, shader variant failure, memory warning, double tap
  during drag, camera clipping, two-finger release, lost surface, disk write interruption, restarted process,
  keyboard focus, long procedural scene), named by case ids F001 … F050, seed 0, digest unchanged and the drawing
  recovered or a typed failure (FR-R03G0410-005). Acceptance: T-013. — Verified 2026-12-04: HarmonicArchipelagoFaultTests, 19 tests F001…F050: sim27-presenter, sim26-presenter exit 0
- [X] T-R03G0410-012 [P] [US1] Agent I drafts `HarmonicArchipelagoPresenter.swift` on L4 … L10 per research R7 and
  `HarmonicArchipelagoExperience.swift` (`id` `r03-g04.harmonic-archipelago`, public
  `make(id:storage:reduceMotion:reduceFlashing:) -> any Experience`, internal test `make` returning
  `ExperienceShell<HarmonicArchipelagoPresenter>`); `HarmonicArchipelagoLitDrawing` gains `LitFallbackReporting`
  conformance (FR-R03G0410-002, 004). Acceptance: T-013. — Verified 2026-12-04: HarmonicArchipelagoPresenter on L4…L10 and HarmonicArchipelagoExperience; LitFallbackReporting conformance; compiled first time on sim-27.2
- [X] T-R03G0410-013 [US1] Lead adds `VisualCoreExperienceHost` to the `HarmonicArchipelagoExperience` and
  `HarmonicArchipelagoExperienceTests` targets in `Packages/ExperiencesRound03/Package.swift` (`package-deps`),
  installs T-010 … T-012 and runs the presenter and fault tests on sim-27.2 and sim-26.5; run-checks
  `sim27-presenter`, `sim26-presenter`. — Verified 2026-12-04: Package.swift VisualCoreExperienceHost on both targets (package-deps exit 0); sim27-presenter and sim26-presenter exit 0 (26 tests); regression script gains the presenter run and package part
- [X] T-R03G0410-014 [US1] Lead links and registers the candidate: `project.yml` (products HarmonicArchipelagoCore,
  HarmonicArchipelagoScene, HarmonicArchipelagoExperience), `xcodegen generate`, `ExperienceRegistry.swift`
  (imports, `fileprivate static var harmonicArchipelago`, `candidates = [harmonicArchipelago]` with the schema-1
  example, opening seed 0 and the scenario manifest under DEBUG or VISUALCORE_AUTOMATION), `AppModelTests.swift` (the
  synthetic candidate id moves from `r03-g04.harmonic-archipelago` to `r03-g05.color-alchemy-spires`)
  (FR-R03G0410-001, 003). — Verified 2026-12-04: project.yml three products, xcodegen generate, ExperienceRegistry candidates = [harmonicArchipelago] with schema-1 example, seed 0 and manifest; AppModelTests synthetic id r03-g05.color-alchemy-spires; app-build-for-testing exit 0
- [X] T-R03G0410-015 [US1] Lead adds the `Catalog/registrations.json` entry (capabilities, `level-0` … `level-3`, a
  palette from `HarmonicArchipelagoLook`, content {curriculum digest, 100}, manifest path, permissions [], summary
  "≤ 300 characters"), runs `python3 scripts/build_catalog.py` then `--check` and `CatalogSearchTests`; `available`
  stays false (FR-R03G0410-006). — Verified 2026-12-04: registrations.json entry (available false), build_catalog --check PASS, real-catalog exit 0, CatalogSearchTests in app-unit exit 0
- [X] T-R03G0410-016 [P] [US1] Agent N drafts `HarmonicArchipelagoCandidateTests.swift` (not in `all`; in
  `candidates` with a manifest and the schema-1 example; refused `.notEntitled` without the entitlement; available
  count unchanged without `-vcCandidates`) and `HarmonicArchipelagoUITests.swift` (launch `-vcCandidates
  -uitestEntitlement premium`, open Harmonic Archipelago, first frame, solve ha-001 with panel buttons, read the
  solved text, attach a screenshot) (FR-R03G0410-011). — Verified 2026-12-04: agent N's HarmonicArchipelagoCandidateTests and HarmonicArchipelagoUITests installed; identifiers match the presenter
- [X] T-R03G0410-017 [US1] Lead installs T-016, adds the UI chunk `"n4": ["HarmonicArchipelagoUITests"]` (key checked
  unused) to `release_check.py` and `SERIAL_CHUNKS`, builds the app for testing on sim-27.2 and runs the chunks
  `HarmonicArchipelagoCandidateTests`, `HarmonicHelixCandidateTests`, `RippleClockworkCandidateTests`,
  `PrismSymphonyCandidateTests`, `AppModelTests`,
  `CatalogSearchTests`, `HarmonicArchipelagoUITests`, `PrismSymphonyUITests`; run-checks `app-unit`, `app-ui`
  (SC-R03G0410-001). — Verified 2026-12-04: UI chunk n4 (key unused) in UI_CHUNKS and SERIAL_CHUNKS; app-unit 175 tests exit 0, app-ui 2 tests exit 0 (ha-001 solved through the panel) on iOS 27.2

## Phase 4: User Story 2 — The verification runner can run the scenarios (P1)

**Independent test**: `verify_experiences.py --only r03-g04.harmonic-archipelago --dry-run` plans the scenarios with
no content shortfall.

- [X] T-R03G0410-018 [P] [US2] Agent J drafts `HarmonicArchipelagoScenarioTests.swift` (first): 141 scenarios with
  unique names in order, counts 80 and 50, titles from `HarmonicArchipelagoScenarios.plan`, every entry's control
  declared, every scenario replayed twice to its expected digests and outcome, `completion` and `full-playthrough`
  `level-solved`, `rejection` all refused, manifest < 4 MiB, the committed file equal to a regeneration and
  rewritten only with `UPDATE_SCENARIO_MANIFEST=1`; the schema-1 example of T-009 (SC-R03G0410-002). Acceptance:
  T-020. — Verified 2026-12-04: HarmonicArchipelagoScenarioTests (10 tests, 141 scenarios, schema-1 example) committed d2e42c06c; host-scenarios exit 0
- [X] T-R03G0410-019 [P] [US2] Agent H drafts `HarmonicArchipelagoScenarios.swift` per contracts/api.md and research
  R3/R3a: `plan` (R03-G04, "ha", the 80 archived seeds), `HarmonicArchipelagoFrameProbes` through L3, the
  conformance's moves on `ScenarioScript<HarmonicArchipelagoExperienceCore>` (witness tunes through
  `HarmonicArchipelagoReplay.tuneActions(for:)`, the target sets through `HarmonicArchipelagoReplay.setActions`, the
  rejection set with `fixedIsland` and `stepOutOfRange`, the injections), the rest from the L2 defaults
  (FR-R03G0410-005). Acceptance: T-020. — Verified 2026-12-04: HarmonicArchipelagoScenarios on the L2 defaults (keptActionCount) and the L3 BackdropFrameProbes pair; open/reach/watch/refuse/scenarios/manifest removed; manifest regenerates byte-identical
- [X] T-R03G0410-020 [US2] Lead installs T-018 and T-019 after T-008, generates
  `HarmonicArchipelago/scenario-manifest.json` with `UPDATE_SCENARIO_MANIFEST=1`, reruns without the switch
  (`host-scenarios`), then the runner's dry run and content audit for the id (`runner-plan`, `content-audit`) (US2;
  SC-R03G0410-002). — Verified 2026-12-04: host-scenarios, runner-plan (9 scenarios planned, no shortfall), content-audit exit 0

## Phase 5: User Story 3 — The package is accounted for by hash (P2)

**Independent test**: the check passes on the tree and fails a changed, a missing and an unlisted file by path.

- [X] T-R03G0410-021 [P] [US3] Agent M extends `scripts/check_package_manifest.py` with the Archipelago row of
  research R5 (shader names vertex, fragment-island, fragment-membrane, fragment-stone, fragment-storm) and its
  docstring (FR-R03G0410-007, 008). — Verified 2026-12-04: Archipelago row (five shader names) installed; check_package_manifest exit 0
- [X] T-R03G0410-022 [US3] Lead installs T-021, writes `docs/apps/harmonic-archipelago/package-manifest.json` with
  `--write` after the last source change, adds release-check step `package-manifest-r03-g04` and the regression part
  `package`, adds the `HarmonicArchipelagoPackageManifestCheckTests` class on L11; run-check `package-manifest`
  (SC-R03G0410-004). — Verified 2026-12-04: package-manifest.json written after the last source change (78 files), release step package-manifest-r03-g04, regression part package, HarmonicArchipelagoPackageManifestCheckTests 15 OK; package-manifest exit 0

## Phase 6: User Story 4 — The device campaign knows what to run (P2)

**Independent test**: `check_device_rows.py --experience r03-g04.harmonic-archipelago` passes with 8 rows.

- [X] T-R03G0410-023 [P] [US4] Agent M drafts `docs/apps/harmonic-archipelago/device-rows.json` (HA-D1 … HA-D8 of the
  Clarifications, devices DEV1/2/3-R03-G04, 11 device scenarios, status "pending device campaign", the 30-minute
  stress on D3 only, D3 never updated from iPadOS 26.5) and `device-campaign.md` (FR-R03G0410-009, 010). — Verified 2026-12-04: device-rows.json HA-D1…HA-D8 and device-campaign.md installed; check_device_rows PASS (8 rows, 11 scenarios); no device claim
- [X] T-R03G0410-024 [US4] Lead installs T-023, adds release-check step `device-rows-r03-g04`, adds the
  `HarmonicArchipelagoDeviceRowsCheckTests` class on L11; run-check `device-rows` (SC-R03G0410-005). — Verified 2026-12-04: release-check step device-rows-r03-g04, HarmonicArchipelagoDeviceRowsCheckTests 21 OK; run-check device-rows exit 0

## Phase 7: User Story 5 — No device success is claimed (P3)

- [X] T-R03G0410-025 [US5] Lead confirms DEV1/2/3-R03-G04 pending and no file under
  `docs/apps/harmonic-archipelago/` or the README states a device result (pattern
  `"result"|measured|passed on (D1|D2|D3|device)`); run-check `no-device-claims` (SC-R03G0410-008). — Verified 2026-12-04: DEV1/2/3-R03-G04 pending; no device-result pattern in docs/apps/harmonic-archipelago or the README; no-device-claims exit 0
- [ ] T-R03G0410-026 [device] After ImplementationLock-100: run HA-D1 … HA-D8 on D1, D2, D3 in order (the stress
  session on D3 only); every device handling step is [owner] and recorded as BLOCKED_OWNER_ACTION when not done;
  evidence ids DEV1-R03-G04, DEV2-R03-G04, DEV3-R03-G04.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0410-027 Lead runs `scripts/test_scripts.py` alone and the four regression commands (memory parts alone);
  run-checks `script-tests`, `archipelago-regression`, `prism-regression`, `ripple-regression`, `helix-regression`. — Verified 2026-12-04: script-tests-r2 1162 OK alone; archipelago-, prism-, ripple-, helix-regression exit 0 in sequence (every part, stills unchanged)
- [X] T-R03G0410-028 Lead runs the CI local mirror in two halves (`ci-local-a`, `ci-local-b`, SC-R03G0410-007), the
  VisualCore host suite (`vc-host`) and the reference regression in two chunks (`reference-1`, `reference-2`). — Verified 2026-12-04: ci-local-a, ci-local-b, vc-host, reference-1, reference-2 all exit 0
- [X] T-R03G0410-029 Lead updates `README.md` (R03-G04 row, date), `Packages/VisualCore/README.md` and
  `Packages/VisualCoreRendering/README.md` rows for L1 … L10, `docs/automatedtesting.md` (L11 and the lifted presenter
  pieces lesson); runs `validate_autocreator.py`; run-checks `docs`, `autocreator` (FR-R03G0410-012). — Verified 2026-12-04: README.md R03-G04 row carries the R03-G04-10 pass text (date 2026-12-04); package READMEs list L1–L10 and the convergence pieces; testing doc lessons; docs-r4 and autocreator exit 0
- [X] T-R03G0410-030 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check`
  (`catalog`) as the last step before seal and record. — Verified 2026-12-04: converged in three rounds (round 3 appended nothing); catalog exit 0 as the last check

## Dependencies

Phase 1 → Phase 2 (T-006 needs T-002 … T-005; T-008 needs T-006 and T-007) → US1 (T-013 needs T-010 … T-012; T-014
needs T-012 and T-020's manifest; T-017 needs T-014 … T-016) and US2 (T-020 needs T-008, T-018, T-019) → US3 (T-022
after the last source change) and US4 (independent of US1) → US5 → Polish → T-030. T-026 waits for
ImplementationLock-100.

## Parallel execution

- Wave 1: agents A, B, C, D (lifts), H, J (Archipelago scenarios and their tests against contracts/api.md): six file
  sets, no overlap.
- Wave 2 after T-006: agents E, F, G (adoptions) and I (presenter); the lead installs each adoption alone.
- Wave 3 after T-013's install of I: agents K, L, M, N.
- On the lead: T-006 first (shared pieces), then T-008 per game, T-020 while presenter tests run, T-024 while app
  tests run.

## Implementation strategy

The shared pieces and the three earlier games' unchanged output come first, so Archipelago builds on proven shared
code. MVP is US1 (candidate opens in the app); US2 follows from the same registration; US3 and US4 close the
packaging; US5 and polish seal the gate. The package manifests are written last, after every source of the gate is
final.

## Analysis amendment log (2026-12-04)

- A1 (medium, ambiguity): quickstart step 1 named "<lift suites of plan.md>"; it now lists the suites' filter
  (`SchemaOneExample|BackdropFrameProbes|ArchivedScenarioBuilder|TierSnapshotCache|PuzzleCoreParts|PuzzleSummaryText`).
- A2 (low, underspecified): T-017's "the three earlier `*CandidateTests` or integration tests" now names the three
  files that exist (`HarmonicHelixCandidateTests`, `RippleClockworkCandidateTests`, `PrismSymphonyCandidateTests`).
- A3 (low, code check): `GuideComfort` already has `init(settings:shellReduceFlashing:shellReduceMotion:system:)`;
  each presenter maps its Bool flags to `.on`/`.off` before calling it. L5's
  `init(settings:reduceMotion:reduceFlashing:system:)` is a forwarding convenience over that initializer, not a second
  resolution path; its test asserts both give equal values.
- A4 (checked, no change): every name the tasks use exists: `HarmonicArchipelagoExperienceCore.solvedCode`,
  `failedCode`, `prepare(seed:)`, `migrations` with `HarmonicArchipelagoSave.migrateOneToTwo`,
  `HarmonicArchipelagoReplay.tuneActions(for:)` and `setActions`, `HarmonicArchipelagoGuideView` (`GuidePanelView`) and
  `HarmonicArchipelagoLevelListView` (`LevelListView<ArchipelagoLevelRules>`), `MigrationExample(version:snapshot:
  expectedDigest:)`, `ArchivedScenarioGame`'s `open`/`reach`/`watch` requirements (L2 turns them into defaults), the
  catalog id `r03-g05.color-alchemy-spires` for the synthetic candidate, the UI chunk key `n4` unused.
- A5 (low, ordering): T-018 (US2) uses T-009's schema example (US1) and agent H drafts T-019 against L2's defaults
  before T-006 installs them; both are drafts, installed only after T-006 and T-008 (Dependencies).
- Coverage: FR-001 T-014; FR-002 T-012; FR-003 T-009, T-014; FR-004 T-010, T-012; FR-005 T-011, T-018, T-019;
  FR-006 T-015; FR-007, 008 T-021, T-022; FR-009, 010 T-023, T-024; FR-011 T-016, T-017; FR-012 T-002 … T-008,
  T-029; SC-001 … 008 by T-017, T-020, T-013, T-022, T-024, T-008/T-027, T-028, T-025. 12/12 FR, 8/8 SC; no
  constitution conflict; no critical finding.

## Implement amendment log (2026-12-04)

- I1 (contract, L1–L3): `keptActionCount(_ core:level:)` takes the core and the level id (the count is read from the
  restored core); `SchemaOneExample.migrationExample(_:experienceID:payload:seed:)` takes `Core.Type` and the encoded
  payload `Data`; `BackdropFrameProbes(_:_:colorClass:)` takes two corners (inset 0.02, far edge 0.98).
- I2 (contract, L5–L6): `PuzzleInputSource` has the cases `canvas` and `panel`; `PuzzleHintKey` is a struct
  (`fingerprint`, `level`); `PuzzleSummaryText.compose` also takes `levelNumber` and `levelCount`.
- I3 (contract, L7–L8): `LitEffectSlot` is generic over `Scene`, `Lit` and `Key`; `WarmProgramSet.warm` keeps the
  first failure by name where the games kept the last (the games only test that some failure is reported).
- I4 (evidence): the documented-API check also runs on the two rendering modules this feature touched
  (`api-documented-rendering`, `api-documented-rendering-ui`); `VisualCoreExperienceHost/ScenarioRunner.swift`'s six
  undocumented names predate the feature and are not in its scope.
- I5 (convergence round 1, T-031 … T-033): Harmonic Helix also adopts `PuzzleHintSearch`, keyed by its play
  fingerprint (`PuzzleHintSearch<String>`), so all four presenters share it; `request` keeps the previous text until
  the new search finishes and `PuzzleMessenger` holds the port weakly, both as the presenters did. Each presenter
  keeps `message`, `hintText` and its own `port` as forwarding names.
- I6 (decision, T-033): `cancelPointers` and `advanceGestureClocks` are not lifted. The four presenters deliver
  them in two ways (through the scene's gesture recogniser or through the panel's drag state) over four different
  canvas types, so one shared type would add more code than the eight short bodies it replaces.
- I7 (decision, T-035): `deliver(_:from:)` is not lifted. A shared `PuzzleOutputDelivery.deliver` was drafted
  and adopted by all four presenters, but the clear call, the feedback type and the refresh tail had to be passed as
  closures: every presenter grew by three lines and the shared type added thirty, so the draft was withdrawn before
  any commit. The shared order already lives in `PuzzleMessenger.send`, which each `deliver` calls.
- I8 (contract, T-036): the presenters reach the shared `PuzzleSession.shown` through a one-line `shown` property on
  each of the three session cores (the session itself is internal to the core's module); their static `shown(_:)`
  is removed and every call site reads `core.shown`.

## Phase 9: Convergence

- [X] T-R03G0410-031 [P] Lift `PuzzleHintSearch` into the shared packages, tests first: the hint key, its text and
  the cancellable off-main search; `clear()`, `request(key:search:shown:)` (a stale result is dropped) and
  `follow(current:)` (clears on another key). Ripple Clockwork, Prism Symphony and Harmonic Archipelago adopt it,
  replacing `clearHint`, the body of `requestHint`'s search and the hint clause of `follow`, with every public name
  kept, per FR-R03G0410-012 and the owner reuse ruling of 2026-12-03 (partial). — Verified 2026-12-04: shared-host-r2 exit 0 (PuzzleHintSearchTests, 4 tests); all four presenters adopt it (Helix keyed by fingerprint, amendment I5); manifests-identical-r2, sim27-presenters-r3 and sim26-presenters-r3 exit 0
- [X] T-R03G0410-032 [P] Lift the shared action sender and message line, tests first. The sender sends through the
  port, clears the message, advances the tutorial on acceptance and shows the refusal words; the message line sets
  the message and its mirror field and announces it. All four presenters adopt it in place of `send` and `say`,
  per FR-R03G0410-012 (partial). — Verified 2026-12-04: shared-rendering-r3 exit 0 (PuzzleMessengerTests, 3 tests); all four presenters send and say through PuzzleMessenger; sim27-presenters-r3 and sim26-presenters-r3 exit 0 (eight presenter and fault suites)
- [X] T-R03G0410-033 [P] Lift the guide's acknowledge decision as a pure function, tests first: dismiss the shown
  idea card, else take the tutorial from step 3 to 4, else answer "nothing to acknowledge". Prism Symphony and
  Harmonic Archipelago adopt it; also assess `cancelPointers` and `advanceGestureClocks` and lift them only if one
  shared type fits all four presenters (record the decision). Per FR-R03G0410-012 (partial). — Verified 2026-12-04: shared-host-r2 exit 0 (GuideAcknowledgement.decide); Prism Symphony and Harmonic Archipelago adopt it; cancelPointers and advanceGestureClocks are not lifted (amendment I6: two delivery paths over four canvas types)
- [X] T-R03G0410-034 Prove T-031 … T-033 as for T-006 and T-008:
  - API baseline, documented API per touched module, `shared-host-r2` and `shared-rendering-r2`;
  - for each adopting game: its manifest byte-identical, its presenter and fault suites on sim-27.2 then sim-26.5,
    and its package manifest `--write` with a `--since`/`--allow` delta;
  - Archipelago's package manifest rewritten, `app-unit-r2` and `app-ui-r2`, script tests alone;
  - package READMEs and the testing doc updated; `docs-r2`. Per SC-R03G0410-006 and SC-R03G0410-007 (partial). — Verified 2026-12-04: api-baseline-r3, api-documented-r4, api-documented-host-r4, api-documented-r5, shared-host-r2, shared-rendering-r3, manifests-identical-r2, sim27-presenters-r3, sim26-presenters-r3 (eight suites each), the four *-package-delta-r2, app-build-for-testing-r2, app-unit-r2 (175), app-ui-r2 (2), script-tests-r3 and docs-r2 exit 0

## Phase 10: Convergence

- [X] T-R03G0410-035 [P] Lift the shared delivery of an interaction output, tests first: clear the pending choice
  on the other input source, keep the active source, present the feedback, send each move through the messenger
  (play refusals not explained) and present its rejection, then refresh once; the clear call, the feedback type and
  the refresh tail are closures. All four presenters adopt it in place of the body of `deliver(_:from:)`, keeping
  the name, per FR-R03G0410-012 and the owner reuse ruling of 2026-12-03 (partial). — Verified 2026-12-04: assessed and not lifted (amendment I7): the drafted shared delivery made all four presenters longer and was withdrawn before any commit; the shared send order stays in PuzzleMessenger.send
- [X] T-R03G0410-036 [P] Add a `PuzzleSession` accessor for the shown play and whether it is a watched copy,
  tests first; Ripple Clockwork, Prism Symphony and Harmonic Archipelago adopt it in `shown(_:)` (Harmonic Helix's
  core is not a `PuzzleSession` and keeps its own), per FR-R03G0410-012 (partial). — Verified 2026-12-04: shared-host-r3 exit 0 (PuzzleSessionTests, shownIsTheWatchedCopyWhileWatchingElseThePlay); Ripple Clockwork, Prism Symphony and Harmonic Archipelago read core.shown (amendment I8); manifests-identical-r3 exit 0
- [X] T-R03G0410-037 Prove T-035 and T-036 as for T-034: API baseline, documented API per touched module,
  shared host and rendering suites, each game's manifest byte-identical, the eight presenter and fault suites on
  sim-27.2 then sim-26.5, the four package manifests `--write` with `--since`/`--allow` deltas, app build, unit
  and UI tests, script tests alone, package READMEs and the testing doc, docs check. Per SC-R03G0410-006 and
  SC-R03G0410-007 (partial). — Verified 2026-12-04: api-baseline-r4, api-documented-r6, api-documented-r7, shared-host-r3, manifests-identical-r3, sim27-presenters-r4, sim26-presenters-r4 (eight suites each), the three *-package-delta-r3, app-build-for-testing-r3, app-unit-r3 (175), app-ui-r3 (2), script-tests-r4 (1162 OK) and docs-r3 exit 0
