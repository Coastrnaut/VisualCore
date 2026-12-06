# Tasks: R03-G07-10 — Bessel Fountain: Implementation lock and device-ready production packaging

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-10 --name <check> -- <command>`
  (relative paths, an argument list, no shell wrapper).
- **Commits:** commit after each task with explicit paths and no trailers; push once per gate or every 30 minutes,
  each push after `python3 scripts/prepush_scan.py`.
- **Order:** tests before the code they prove; agents draft both against contracts/api.md in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `Packages/VisualCore*/Package.swift`, `project.yml`,
    `Apps/VisualCore/App/ExperienceRegistry.swift`, `Apps/VisualCore/Tests/Unit/AppModelTests.swift`,
    `Catalog/registrations.json`, `Catalog/experiences.json`, the generated `scenario-manifest.json` and
    `package-manifest.json` files, `scripts/check_package_manifest.py`, `scripts/release_check.py`,
    `scripts/bessel_fountain_regression.py`, `scripts/test_scripts.py`, `docs/api/*`, the two one-line conformances
    in `BesselFountain/Experience/BesselFountainLitDrawing.swift` and `BesselFountainInputView.swift`, the documents,
    every run and every commit.
  - Agent A (B1): `Packages/VisualCoreRendering/Sources/VisualCoreRendering/LitEffectSlot+Frame.swift` and
    `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/LitEffectSlotFrameTests.swift`.
  - Agent B (B2, B3): `Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Pairs.swift` and
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/ScenarioScriptPairsTests.swift`.
  - Agent E: `BesselFountain/Scene/BesselFountainScenarios.swift`,
    `BesselFountain/Scene/BesselFountainSchemaExample.swift`,
    `BesselFountain/Scene/BesselFountainExperienceCore+QualityTier.swift`,
    `BesselFountain/Core/BesselFountainTutorial+Text.swift` (analysis A1, A2).
  - Agent F: `BesselFountain/SceneTests/BesselFountainScenarioTests.swift`.
  - Agent G: `BesselFountain/Experience/BesselFountainPresenter.swift`,
    `BesselFountain/Experience/BesselFountainExperience.swift`.
  - Agent H: `BesselFountain/ExperienceTests/BesselFountainPresenterTests.swift`,
    `BesselFountain/ExperienceTests/BesselFountainShellTest.swift` (shared with agent I; analysis A4).
  - Agent I: `BesselFountain/ExperienceTests/BesselFountainFaultTests.swift`.
  - Agent J: `docs/apps/bessel-fountain/device-rows.json`, `docs/apps/bessel-fountain/device-campaign.md`.
  - Agent K: `Apps/VisualCore/Tests/Unit/BesselFountainCandidateTests.swift`,
    `Apps/VisualCore/Tests/UI/BesselFountain/BesselFountainUITests.swift`.
  - Agents L, M, N, O: the Gradient Locksmith (B1, B2, B3), Color Alchemy Spires (B1, B2, B3), Harmonic Archipelago
    (B1) and Prism Symphony (B1's mesh, tier, orbit and render steps) adoptions (each game's Presenter and Scenarios
    files only).
  - Agents draft in `scratchpad/g0710/<letter>/` only: no build, no commit, no edit of the repository tree.
- **Seeds and fixtures:** seed 0 for every scenario and test (bf-001 opening, R03-G07-08); the certified witnesses of
  bf-001 … bf-005 (each curriculum entry's `steps`, then `play.commit`; bf-001's is `fountain.step [0, 1, 1]`); the 80
  archived seeds of rows R03-G07-S001 … S080 (round3.md lines 8417 … 8496) and the fault cases F001 … F050 (lines 8501 …
  8550) verbatim; no clock, no random source. No placeholder level, no open-ended generation run.
- **Tags:** [device] tasks wait for ImplementationLock-100; [owner] items are recorded as BLOCKED_OWNER_ACTION by the
  device campaign, never done here.
- **Paths:** `BesselFountain/…`, `GradientLocksmith/…`, `ColorAlchemySpires/…`, `HarmonicArchipelago/…` and
  `PrismSymphony/…` are under `Packages/ExperiencesRound03/`.

## Phase 1: Setup

- [X] T-R03G0710-001 Check the duplicate rule (no Bessel Fountain registration, presenter, scenario manifest,
  package manifest or device rows exist) and baseline: `swift build --package-path Packages/ExperiencesRound03` passes;
  run-check `baseline` (spec "Rejecting this feature as a duplicate"). — Verified 2026-12-06: Verified 2026-12-06: no Bessel Fountain registration, presenter, manifests or rows; baseline exit 0

## Phase 2: Foundational — lifts B1 … B3 and the four adoptions (blocks US1 and US2)

- [X] T-R03G0710-002 [P] Agent A drafts `LitEffectSlotFrameTests.swift` first (a fake scene and a fake lit drawing:
  `dropIfLevelChanged` tears down and clears `drawn` only for another level and returns true then;
  `syncMesh` calls `update` only when `meshChanged` and always stores the key; `syncTier` applies and stores only a
  new tier; `syncOrbit` ignores nil and an unchanged orbit; `renderNoting` notes the frame and calls
  `fallbackFlipped` exactly when the fallback state changed during the render, including when render throws after
  the flip), then B1 in `LitEffectSlot+Frame.swift` with `///` docs (FR-R03G0710-012). Acceptance: T-004
  `shared-rendering`. — Verified 2026-12-06: Verified 2026-12-06: shared-rendering exit 0 (LitEffectSlotFrameTests, 6 tests, on sim-27.2)
- [X] T-R03G0710-003 [P] Agent B drafts `ScenarioScriptPairsTests.swift` first on a test-only counter game, seed 0:
  `failOnFirstUnsolvedPair` skips a pair whose move does not apply (`solvesAfter` nil) or solves, spends `remaining`
  moves and commits to `level-failed` with the same entries as GL's and CAS's own `fail`; a failed `require` when no
  pair qualifies, when not at the start or when the start is solved; `sweepFirstPair` alternates the first pair with
  the same entries as their `sweep`; `orderedIfLegal` returns `ordered` only when `precheck`, the count fits
  `movesLeft`, every move applies and the end is `reached`, else `fallback` (one test per failing condition); then B2
  and B3 in `ScenarioScript+Pairs.swift` with `///` docs (FR-R03G0710-012). Acceptance: T-004 `shared-host`. — Verified 2026-12-06: Verified 2026-12-06: shared-host exit 0 (ScenarioScriptPairsTests, 16 tests)
- [X] T-R03G0710-004 Lead installs T-002 and T-003; `swift test --package-path Packages/VisualCore --filter
  ScenarioScriptPairs` (`shared-host`); the `LitEffectSlotFrameTests` on sim-27.2 (`shared-rendering`);
  `check_public_api.py --update` then check (`api-baseline`); `check_documented_api.py` on each touched module
  (`api-documented`, `api-documented-rendering`). — Verified 2026-12-06: Verified 2026-12-06: shared-host, shared-rendering, api-baseline (8 lines added), api-documented, api-documented-rendering exit 0
- [X] T-R03G0710-005 [P] Agents L, M, N, O draft the adoptions: GL and CAS presenters call B1's five steps where their
  copied lines stood (uniform calls and `advanceGestureClocks()` unchanged between `syncOrbit` and `renderNoting`),
  their `fail` and `sweep` call B2 and their `compatibilityTurns` / `targetBuild` call B3 with their own precheck and
  reached test; HA calls B1's five steps and keeps `drawnCluesOn = nil` after a true `dropIfLevelChanged`; PS calls
  `syncMesh`, `syncTier`, `syncOrbit` and `renderNoting`; every public name, word, identifier, probe and test method
  name kept (FR-R03G0710-012; SC-R03G0710-006). Acceptance: T-006. — Verified 2026-12-06: Drafted by agents L, M, N, O; installed 2026-12-06 (evidence T-006)
- [X] T-R03G0710-006 Lead installs each adoption alone: `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path
  Packages/ExperiencesRound03 --filter <Game>Scenario`, `git diff --exit-code` on its `scenario-manifest.json`
  (`manifests-identical-<game>`), the game's presenter and fault suites on sim-27.2 and sim-26.5 through its regression
  script (`adoption-<game>-sim27`, `-sim26`), its package manifest `--write` then `--since <base> --allow <adopted
  files>` (`<game>-package-delta`). — Verified 2026-12-06: Verified 2026-12-06: manifests-identical-{archipelago,prism,locksmith,spires}, adoption-{archipelago,prism,spires}-sim27/-sim26, adoption-locksmith-sim27-2/-sim26-2 (I5), {archipelago,prism,spires,locksmith}-package-delta(-2) exit 0

## Phase 3: User Story 1 — Bessel Fountain opens inside the one app (P1) 🎯 MVP

**Independent test**: a debug build with `-vcCandidates -uitestEntitlement premium` opens Bessel Fountain to a
rendered first frame and solves bf-001; without the entitlement it is refused; without `-vcCandidates` it is absent.

- [X] T-R03G0710-007 [P] [US1] Agent E drafts `BesselFountainSchemaExample.swift`:
  `BesselFountainExperienceCore: SchemaOneExampling` with `exampleExperienceID` "r03-g07.bessel-fountain",
  `schemaOneExampleSeed` 0 and `schemaOnePayload` the fresh opening's R03-G07-07 progress in the shape
  `BesselFountainSave.migrateOneToTwo` accepts; it restores to a core whose digest equals a fresh preparation's
  (FR-R03G0710-003; research R4); also the two empty conformances `extension BesselFountainExperienceCore:
  QualityTierReading {}` and `extension FountainTutorial: PuzzleTutorialText {}` (Rules = `FountainLevelRules`) with
  `///` docs (analysis A1, A2). Acceptance: T-018. — Verified 2026-12-06: Installed 2026-12-06; verified by host-scenarios, sim27-presenter and sim26-presenter exit 0 (27 presenter and fault tests per runtime)
- [X] T-R03G0710-008 [P] [US1] Agent H drafts `BesselFountainPresenterTests.swift` and the shared
  `BesselFountainShellTest.swift` (kit, nudge, witnesses; analysis A4) on the kits (simulator, written first): prepare
  seed 0, activate, draw one frame non-blank with the two backdrop probes "dark"; panel controls select slot 1 and step
  its level up (digest changes as the core's); the summary names level 1, its slots, crowns, lids and pump; tiers 0 … 3
  keep the digest; the forced fallback (`PresenterChecks.forcedLitFallback`) keeps the digest and declares no probe;
  teardown and a memory warning leave zero live GL objects; 12 open/close cycles grow memory under 2 MiB; bf-001 won
  through `ExperienceShellKit.win` (SC-R03G0710-003; research R9). Acceptance: T-011. — Verified 2026-12-06: Installed 2026-12-06; verified by host-scenarios, sim27-presenter and sim26-presenter exit 0 (27 presenter and fault tests per runtime)
- [X] T-R03G0710-009 [P] [US1] Agent I drafts `BesselFountainFaultTests.swift` on `FaultChecks`: the shared bodies,
  `shaderFallbackAndRetry`, `twoFingerRelease`, `keyboardHandoff`, plus one test per remaining GL-side fault kind of
  research R3a, named by case ids F001 … F050, seed 0, digest unchanged and the drawing recovered or a typed failure
  (FR-R03G0710-005). Acceptance: T-011. — Verified 2026-12-06: Installed 2026-12-06; verified by host-scenarios, sim27-presenter and sim26-presenter exit 0 (27 presenter and fault tests per runtime)
- [X] T-R03G0710-010 [P] [US1] Agent G drafts `BesselFountainPresenter.swift` per research R7 on the shared pieces
  and B1 (`LitEffectSlot` with `requiresLitFrame` true, `WarmProgramSet` over the fourteen programs of
  `BesselFountainShaders.programOrder`, `TierSnapshotCache` of the fountain scene, `LevelSceneCacheSlot`, prefix
  "bf.", summary prefix "Bessel Fountain.") and `BesselFountainExperience.swift` (`id` `r03-g07.bessel-fountain`,
  public `make(id:storage:reduceMotion:reduceFlashing:) -> any Experience`, internal test `make` returning
  `ExperienceShell<BesselFountainPresenter>`) (FR-R03G0710-002, 004). Acceptance: T-011. — Verified 2026-12-06: Installed 2026-12-06; verified by host-scenarios, sim27-presenter and sim26-presenter exit 0 (27 presenter and fault tests per runtime)
- [X] T-R03G0710-011 [US1] Lead adds `VisualCoreExperienceHost` to the `BesselFountainExperience` and
  `BesselFountainExperienceTests` targets in `Packages/ExperiencesRound03/Package.swift` (`package-deps`), adds
  `extension BesselFountainLitDrawing: LitFallbackReporting {}` (the input view needs no code: its base
  `SceneInteractionView` already conforms to `PuzzleInputHosting`; analysis A3), installs T-008 … T-010 and runs the
  presenter and fault tests on sim-27.2 and sim-26.5; run-checks `sim27-presenter`, `sim26-presenter`. — Verified 2026-12-06: Verified 2026-12-06: package-deps exit 0; sim27-presenter, sim26-presenter exit 0 (BesselFountainPresenterTests 8 and BesselFountainFaultTests 19; no conformance needed, I3)
- [X] T-R03G0710-012 [US1] Lead links and registers the candidate: `project.yml` (products BesselFountainCore,
  BesselFountainScene, BesselFountainExperience), `xcodegen generate`, `ExperienceRegistry.swift` (imports,
  `fileprivate static var besselFountain`, `candidates = [besselFountain]` with the schema-1 example, opening seed 0
  and the scenario manifest under DEBUG or VISUALCORE_AUTOMATION), `AppModelTests.swift` (the synthetic candidate id
  moves from `r03-g07.bessel-fountain` to `r03-g08.phase-prism`, analysis A6) (FR-R03G0710-001, 003); run-check
  `app-build-for-testing`. — Verified 2026-12-06: Verified 2026-12-06: app-build-for-testing exit 0 (candidates = [besselFountain]; synthetic id r03-g08.phase-prism)
- [X] T-R03G0710-013 [US1] Lead adds the `Catalog/registrations.json` entry (capabilities, `level-0` … `level-3`, a
  palette from `FountainLookTable`, content {curriculum digest, 100}, manifest path, permissions [], summary "≤ 300
  characters"), runs `python3 scripts/build_catalog.py` then `--check` and `CatalogSearchTests`; `available` stays false
  (FR-R03G0710-006); run-check `real-catalog`. — Verified 2026-12-06: Verified 2026-12-06: real-catalog exit 0 (100 experiences, 56 available; summary 238 characters); CatalogSearchTests in app-unit pass
- [X] T-R03G0710-014 [P] [US1] Agent K drafts `BesselFountainCandidateTests.swift` (not in `all`; in `candidates`
  with a manifest and the schema-1 example; refused `.notEntitled` without the entitlement; available count unchanged
  without `-vcCandidates`) and `BesselFountainUITests.swift` (launch `-vcCandidates -uitestEntitlement premium`, open
  Bessel Fountain, first frame, solve bf-001 with panel buttons (slot 1, Level up, Check), read the solved text, attach
  a screenshot) (FR-R03G0710-011; research R8). — Verified 2026-12-06: Drafted by agent K; installed 2026-12-06 (evidence T-015)
- [X] T-R03G0710-015 [US1] Lead installs T-014, adds the UI chunk `"n7": ["BesselFountainUITests"]` (key checked
  unused) to `release_check.py` and `SERIAL_CHUNKS`, builds the app for testing on sim-27.2 and runs the chunks
  `BesselFountainCandidateTests`, `AppModelTests`, `CatalogSearchTests`, `BesselFountainUITests`; run-checks
  `app-unit`, `app-ui` (SC-R03G0710-001). — Verified 2026-12-06: Verified 2026-12-06: app-unit exit 0 (161 tests incl. BesselFountainCandidateTests 7), app-ui exit 0 (BesselFountainUITests solves bf-001)

## Phase 4: User Story 2 — The verification runner can run the scenarios (P1)

**Independent test**: `verify_experiences.py --only r03-g07.bessel-fountain --dry-run` plans the scenarios with no
content shortfall.

- [X] T-R03G0710-016 [P] [US2] Agent F drafts `BesselFountainScenarioTests.swift` on `ArchivedScenarioChecks`
  (first): 141 scenarios with unique names in order, counts 80 and 50, titles from `BesselFountainScenarios.plan`,
  every entry's control among the 12 declared, every scenario replayed twice to its expected digests and outcome,
  `completion`, `full-playthrough` and `ios-compatibility` `level-solved`, `rejection` all refused, manifest < 4 MiB,
  the committed file equal to a regeneration and rewritten only with `UPDATE_SCENARIO_MANIFEST=1`; the schema-1
  example of T-007; any rejection case left out for want of a reachable level recorded with its reason
  (SC-R03G0710-002). Acceptance: T-018. — Verified 2026-12-06: Verified 2026-12-06: host-scenarios exit 0 (12 tests, 141 scenarios replayed twice)
- [X] T-R03G0710-017 [P] [US2] Agent E drafts `BesselFountainScenarios.swift` per contracts/api.md and research R3/R3a:
  `BesselFountainFrameProbes` (backdrop pair), `plan` (R03-G07, "bf-", the 80 archived seeds), the moves on S1 … S3, B2,
  B3 and `ArchivedScenarioMoving` (witness: the curriculum entry's `steps` mapped to `fountain.step [slot, dial,
  direction]`, then `play.commit` (analysis A5); the nudge the first witness step and its inverse; fail and sweep on B2
  over (step, inverse) pairs; the iOS analog the witness steps stably sorted by (slot, dial) through B3, else the
  witness order; the rejection set with `fixedSlot`, `modeLocked`, `badDirection`, `levelLimit`, `pumpOverrun`, nothing
  to undo or redo, a locked `level.open`, `no-solution`; the injections `[4, 1, 1]`, `[s, 1, 0.5]`, `[−1, 1, 1]`, `[s,
  1, 2]`, `[n, 1, 1]`), the rest from the shared defaults and `refuseShared` (FR-R03G0710-005). Acceptance: T-018. — Verified 2026-12-06: Verified 2026-12-06: host-scenarios exit 0; manifest generated (I4)
- [X] T-R03G0710-018 [US2] Lead installs T-007, T-016 and T-017 after T-006, generates
  `BesselFountain/scenario-manifest.json` with `UPDATE_SCENARIO_MANIFEST=1`, reruns without the switch
  (`host-scenarios`), then the runner's dry run and content audit for the id (`runner-plan`, `content-audit`) (US2;
  SC-R03G0710-002). — Verified 2026-12-06: Verified 2026-12-06: host-scenarios, runner-plan (app path, nine scenarios planned), content-audit exit 0

## Phase 5: User Story 3 — The package is accounted for by hash (P2)

**Independent test**: the check passes on the tree and fails a changed, a missing and an unlisted file by path.

- [X] T-R03G0710-019 [US3] Lead widens `PIN_ENTRY`'s name class to `[A-Za-z0-9.-]+` and adds the Fountain row of
  research R5 to `scripts/check_package_manifest.py` (the 16 names keyed in `BesselFountainGoldenFrameTests`; pins
  `pinnedShaderDigests`; curriculum `Core/Resources/BesselFountainCurriculum.json`) and its docstring; the six other
  rows' outputs unchanged (`check_package_manifest.py` for each exits 0) (FR-R03G0710-007, 008); run-check
  `package-manifest-row`. — Verified 2026-12-06: Verified 2026-12-06: package-manifest-row-2 exit 0 (11 tests: dotted and wrapped pins, 16 real pins, earlier rows unchanged); the six earlier rows' checks exit 0
- [X] T-R03G0710-020 [US3] Lead writes `docs/apps/bessel-fountain/package-manifest.json` with `--write` after the last
  source change, adds release-check step `package-manifest-r03-g07` and the regression part `package`, adds the
  `BesselFountainPackageManifestCheckTests` class (a dotted pin name and a wrapped entry accepted, a changed, a missing
  and an unlisted file named); run-check `package-manifest` (SC-R03G0710-004). — Verified 2026-12-06: Verified 2026-12-06: package manifest written (83 files, 16 pins); package-manifest exit 0 (regression part package); BesselFountainPackageManifestCheckTests in device-rows run pass

## Phase 6: User Story 4 — The device campaign knows what to run (P2)

**Independent test**: `check_device_rows.py --experience r03-g07.bessel-fountain` passes with 8 rows.

- [X] T-R03G0710-021 [P] [US4] Agent J drafts `docs/apps/bessel-fountain/device-rows.json` (BF-D1 … BF-D8 of the
  Clarifications, devices DEV1/2/3-R03-G07, the device scenarios, status "pending device campaign", the 30-minute
  stress on D3 only, D3 never updated from iPadOS 26.5, covering T-R03G0704-017, T-R03G0705-023, T-R03G0706-031,
  T-R03G0707-024, T-R03G0708-022, T-R03G0709-023) and `device-campaign.md` (FR-R03G0710-009, 010). — Verified 2026-12-06: Drafted by agent J, installed 2026-12-06; 8 rows, devices DEV1/2/3-R03-G07, no claims; checked by T-022 device-rows
- [X] T-R03G0710-022 [US4] Lead installs T-021, adds release-check step `device-rows-r03-g07`, adds the
  `BesselFountainDeviceRowsCheckTests` class; run-check `device-rows` (SC-R03G0710-005). — Verified 2026-12-06: Verified 2026-12-06: device-rows exit 0 (46 script tests incl. BesselFountainDeviceRowsCheckTests; check_device_rows PASS 8 rows, 11 scenarios)

## Phase 7: User Story 5 — No device success is claimed (P3)

- [X] T-R03G0710-023 [US5] Lead confirms DEV1/2/3-R03-G07 pending and no file under `docs/apps/bessel-fountain/` or
  the README states a device result (pattern `"result"|measured|passed on (D1|D2|D3|device)`); run-check
  `no-device-claims` (SC-R03G0710-008). — Verified 2026-12-06: Verified 2026-12-06: no-device-claims exit 0 (claim scan clean; DEV1/2/3-R03-G07 pending)
- [ ] T-R03G0710-024 [device] After ImplementationLock-100: run BF-D1 … BF-D8 on D1, D2, D3 in order (the stress
  session on D3 only); every device handling step is [owner] and recorded as BLOCKED_OWNER_ACTION when not done;
  evidence ids DEV1-R03-G07, DEV2-R03-G07, DEV3-R03-G07.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0710-025 Lead runs `scripts/test_scripts.py` alone and the seven regression commands (memory parts
  alone); run-checks `script-tests`, `fountain-regression`, `locksmith-regression`, `spires-regression`,
  `archipelago-regression`, `prism-regression`, `ripple-regression`, `helix-regression`. — Verified 2026-12-06: 2026-12-06, script-tests-2 (1296) and the seven regressions fountain, locksmith, spires, archipelago, prism, ripple, helix exit 0
- [X] T-R03G0710-026 Lead runs the CI local mirror in two halves (`ci-local-a`, `ci-local-b`, SC-R03G0710-007), the
  VisualCore host suite (`vc-host`) and the reference regression in two chunks (`reference-1`, `reference-2`). — Verified 2026-12-06: 2026-12-06, ci-local-a, ci-local-b, vc-host-2, reference-1 and reference-2 exit 0 (vc-host exit 1 fixed, see note)
- [X] T-R03G0710-027 Lead updates `README.md` (R03-G07 row, date), `Packages/VisualCore/README.md` and
  `Packages/VisualCoreRendering/README.md` rows for B1 … B3, `docs/automatedtesting.md` (the lessons of this gate);
  runs `validate_autocreator.py`; run-checks `docs`, `autocreator` (FR-R03G0710-012). — Verified 2026-12-06: 2026-12-06, run-checks docs and autocreator exit 0
- [X] T-R03G0710-028 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check`
  (`catalog`) as the last step before seal and record. — Verified 2026-12-06: 2026-12-06, catalog (build_catalog.py --check) exit 0, last; Fountain package manifest current (83 files, 16 pins)

## Dependencies

Phase 1 → Phase 2 (T-004 needs T-002 and T-003; T-006 needs T-004 and T-005) → US1 (T-011 needs T-008 … T-010 and
T-004; T-012 needs T-010 and T-018's manifest; T-015 needs T-012 … T-014) and US2 (T-018 needs T-006, T-007, T-016,
T-017) → US3 (T-020 after the last source change) and US4 (independent of US1) → US5 → Polish → T-028. T-024 waits
for ImplementationLock-100.

## Parallel execution

- Wave 1: agents A, B (lifts), E, F (Fountain scenarios and their tests against contracts/api.md), J (device rows):
  five file sets, no overlap.
- Wave 2 after T-004: agents L, M, N, O (adoptions) and G (presenter); the lead installs each adoption alone.
- Wave 3 after T-011's install of G: agents H, I, K.
- On the lead: T-004 first (shared pieces), then T-006 per game, T-018 while presenter tests run, T-019 and T-022
  while app tests run.

## Implementation strategy

The shared pieces and the six earlier games' unchanged output come first, so the Fountain builds on proven shared
code. MVP is US1 (candidate opens in the app); US2 follows from the same registration; US3 and US4 close the
packaging; US5 and polish seal the gate. The package manifests are written last, after every source of the gate is
final.

## Analysis amendment log (2026-12-06)

- A1 (medium, omission): Bessel Fountain's core has `qualityTiers` 4 and `setQualityTier(_:)` but no
  `QualityTierReading` conformance, which the presenter's `drawTier(lookCount:)` needs; agent E adds
  `Scene/BesselFountainExperienceCore+QualityTier.swift` as Locksmith's (R03-G06-10 A5). T-007 amended.
- A2 (medium, omission): the shared guide wiring needs `PuzzleTutorialText`; `FountainTutorial` already has the three
  statics (`restore(step:)`, `instruction(progress:levelID:enabled:)`, `ideaCard(levelID:progress:enabled:)` with
  `FountainProgress` = `LevelProgress<FountainLevelRules>`), so agent E adds the empty conformance in
  `Core/BesselFountainTutorial+Text.swift` (R03-G06-10 I2). A new Core file of this game; listed by T-020's manifest.
- A3 (medium, wrong fact): `BesselFountainInputView` subclasses `SceneInteractionView<BesselFountainInteraction>`,
  which conforms to `PuzzleInputHosting` once (R03-G06-10 I1); the lead adds no input-view conformance. T-011 amended;
  plan's "two conformances" read as the one `LitFallbackReporting` line.
- A4 (low, omission): presenter and fault suites share the kit, nudge and witnesses in
  `ExperienceTests/BesselFountainShellTest.swift` (Locksmith's `GradientLocksmithShellTest.swift`); owned by agent H,
  read by agent I.
- A5 (medium, wrong name): the certified witness is the curriculum entry's `steps: [FountainMove]`;
  `BesselFountainReplay.actions(for:)` takes a `FountainWitness`, not a level number. The scenarios and shell test map
  each move to `fountain.step [slot, dial, direction]` and finish with `play.commit` (the core's `.commit`). Seeds and
  T-017 amended; spec and research "witness" read this way.
- A6 (low, choice): the next catalog experience is `r03-g08.phase-prism`, the synthetic candidate id of
  `testTheCandidatesArgumentMakesTheCandidatesAvailableAndRegistersThem`; UI chunk `n7` confirmed unused (`n6` =
  Locksmith) and added to `SERIAL_CHUNKS` as `n6` was.
- A7 (checked, no change): `fountain.step` and the shared tail are the core's `actionIDs`; `BesselFountainShaders`,
  `BesselFountainGoldenFrameTests.pinnedShaderDigests`, `BesselFountainSave.migrateOneToTwo`, the curriculum
  resource and the regression script `scripts/bessel_fountain_regression.py` exist; `check_device_rows.py` and
  `check_package_manifest.py` exist. Game identity: the one unique mechanic (radial mode and level dials raising
  Bessel-ring crowns under a pump budget) and shader signature (the fourteen programs and 16 pins of R03-G07-09) are
  unchanged and hashed. Runtime: iOS 27.2 and 26.5 simulators; GLES 3.0 sources pinned, no shader change; GL work on
  the main actor (`@MainActor` presenter); no device identity in any artifact (DEV ids only); one app, no target or
  bundle identifier added.
- Stale assumptions to verify at implement: B1 … B3 keep the four adopters byte-identical (T-006 proves it per game);
  every injection and rejection row reachable on its stated level (T-018 records any omission); the iOS analog's
  sorted order legal on bf-001 … bf-005 or the witness order used.
- Coverage: FR-001 T-012; FR-002 T-010; FR-003 T-007, T-012; FR-004 T-008, T-010; FR-005 T-009, T-016, T-017;
  FR-006 T-013; FR-007, 008 T-019, T-020; FR-009, 010 T-021, T-022; FR-011 T-014, T-015; FR-012 T-002 … T-006, T-027;
  SC-001 … 008 by T-015, T-018, T-008/T-011, T-020, T-022, T-006, T-026, T-023. 12/12 FR, 8/8 SC; device work only
  in T-024 [device]; no constitution conflict; no critical finding. Re-run after the amendments: no blocker.

## Implement amendment log (2026-12-06)

- I1 (B1, T-002): a render that throws rethrows before the frame is noted and before `fallbackFlipped` runs, as all
  four games' copied lines do (`try scene.render` first); T-002's "including when render throws after the flip" is
  read this way, so adopters stay byte-identical (`renderNotingRethrowsWithoutNotingOrReporting`). Each game keeps
  its `guard let lit` before the mesh step, HA its `drawnCluesOn = nil` after a true `dropIfLevelChanged`, and PS
  takes its lit drawing from `PrismSymphonyPresentation.litDrawing(of:)` (the same object as `slot.drawing`).
- I2 (B2, B3, T-003): the contract signatures held unchanged; `remaining` is computed before the `require`s (pure,
  no output change); GL's and CAS's pair typealiases are labelled `(move:, back:)` tuples and pass in directly.
- I3 (T-011): `BesselFountainLitDrawing` already conforms to `LitFallbackReporting` (R03-G07-09,
  `BesselFountainLitDrawing.swift`), and the input view conforms through `SceneInteractionView` (analysis A3): the
  lead adds no conformance; T-011's lead part is the package dependency (`package-deps`) and the installs.
- I4 (T-017, research R3a): on bf-005 (level 2, L 2, budget 5) no step pair from the start keeps the fountain down,
  so B2 alone would break the failure analog (acceptance rows 15 and 75). The Fountain's `fail()` uses B2 whenever a
  pair from the start qualifies (bf-001 … bf-004); otherwise it takes the shortest legal path (breadth-first) to a
  setting with a qualifying pair, then the shared `spendAndFail` for the rest of the budget (on bf-005 `[0,1,-1]`
  twice, then −1, +1, −1; the commit fails). The rejection set derives `fixedSlot`, `levelLimit` and `pumpOverrun`
  from the open level and sends each only when bf-001 offers it (none does); `budgetExhausted`, `levelEnded` and
  `staleTick` cannot occur in a refused-only script. Reasons in the file header.
- I5 (T-006, Locksmith): the first sim-27.2 and sim-26.5 runs (`adoption-locksmith-sim27`, `-sim26`, exit 1) failed
  only `shaderSourcesMatchTheirPins` and `goldenAlterationsAreNamed`: R03-G07-06 (f50ce0d88) appended
  `vc_highlightCoveredRange` to the shared `vc/highlight.glsl` after R03-G06-09 pinned Locksmith's expanded
  fragments, so all twelve fragment digests changed while every golden frame stayed byte-equal (the adoption touches
  no shader). The twelve pins are re-pinned from the run's printed digests (identical on both runtimes); the
  Fountain, the only other includer, was pinned after that change. Commit 7beac29b3's message wrongly says the runs
  passed; the reruns `-sim27-2` and `-sim26-2` are the evidence, and T-006 is ticked only on them.

## Phase 9: Convergence

Round 1 (2026-12-06): a read-only copy check of the seven round-three games' presenters, entry points, scenario
files and presenter, fault, shell and scenario tests. Three repeats are lifted or adopted below. Not taken, with the
reason: the `deliver(_:from:)` tail and the `draw` tail after `syncOrbit` (the shared part would be closures only;
canvas method names and lit-drawing setters differ per game), `refreshScene(_:)` (each game's state type, preview
and key fields need a generic protocol), the `ArchivedScenarioMoves` block (forwards to script extensions on each
concrete core), the fault tests' `inputView(for:)` (two shapes, per-game update signatures), the shell-kit setup (the
entry points share no protocol for `make`), and the `*FrameProbes` enums (one-line forwards to
`BackdropFrameProbes`).

- [X] T-R03G0710-029 Ripple Clockwork and Prism Symphony adopt `PuzzleCoreParts.presenterRefusal` in place of their
  private `refusalText(_:control:values:explainPlayRefusal:)` (`RippleClockworkPresenter.swift`,
  `PrismSymphonyPresenter.swift`; play prefixes and the shift or prism text as the `playText` closure) per
  FR-R03G0710-012 and the owner's reuse rule (partial). Evidence: `adoption-ripple-sim27`, `adoption-ripple-sim26`,
  `adoption-prism-sim27`, `adoption-prism-sim26` (each game's regression `--only sim27|sim26`), scenario manifests
  unchanged, package manifests rewritten (`ripple-package-delta`, `prism-package-delta`). — Verified 2026-12-06: 2026-12-06, converge-ripple-sim27/sim26, converge-prism-sim27/sim26, converge-ripple-package, converge-prism-package exit 0
- [X] T-R03G0710-030 Lift `ArchivedScenarioChecks.declaredProbes(_:)`, `declaredSolvedCode(_:)` and
  `isDarkBackdropPair(_:)` into `Packages/VisualCore/Sources/VisualCoreTestSupport/ArchivedScenarioChecks.swift` with
  tests in `ArchivedScenarioChecksTests.swift`; Gradient Locksmith's and Bessel Fountain's scenario tests drop their
  private copies per FR-R03G0710-012 (partial). Evidence: `testsupport-host` (`swift test --package-path
  Packages/VisualCore --filter ArchivedScenarioChecksTests`), `scenarios-host-2` (both games' scenario suites),
  package manifests rewritten (`locksmith-package-delta-3`, `fountain-package-delta`). — Verified 2026-12-06: 2026-12-06, testsupport-host-2 (12 tests), scenarios-host-2, converge-locksmith-package, converge-fountain-package, api-baseline-2 exit 0
- [X] T-R03G0710-031 Lift `PresenterChecks.moveAndBack(_:move:back:spent:label:)` (opening equals the bare core,
  the move through the shell changes the digest and the revision by one, the move back through the port is accepted
  and equals the bare core, optional "a move is spent" check, a non-blank frame, close) into
  `Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost/PresenterChecks+Move.swift` with tests; Harmonic
  Helix, Ripple Clockwork, Prism Symphony and Harmonic Archipelago presenter tests adopt it per FR-R03G0710-012
  (partial). Evidence: `shared-host-2` (`ExperienceShellKitTests` and the new suite on sim-27.2), the four games'
  `--only sim27` and `--only sim26` runs, API baseline updated if public (`api-baseline-2`). — Verified 2026-12-06: 2026-12-06, shared-host-2 (PresenterChecksMoveTests 5 tests on sim-27.2), converge-helix/ripple/prism/archipelago-sim27 and -sim26, four package checks, api-baseline-2 exit 0

Implement round 2 note (2026-12-06): the first `vc-host` run failed in `RealCatalogTests` (the registrations list
lacked the Fountain candidate added by T-014); the list gains `r03-g07.bessel-fountain` and `vc-host-2` passes. The
failed attempt stays on record.

Convergence round 1 implement log (2026-12-06): the run-check names are `converge-<game>-sim27|sim26` (each game's
regression `--only sim27|sim26`) and `converge-<game>-package` in place of the planned `adoption-…` and
`…-package-delta` names. The first `testsupport-host` run trapped: the draft built `BackdropFrameProbes(.topLeft,
.topLeft)`, whose probe literal repeats a key; that case is covered by the single-entry refusal and the construction
is gone (`testsupport-host-2` passes, 12 tests). R03-G06-10's research R2 had deferred T-029 because the shared index
refuses level numbers past 1,000,000; the old `Int(value)` could trap there, so the shared path is taken and the
words are unchanged for every level number in range. Scenario manifests unchanged.

Convergence round 2 (2026-12-06): no new gap; nothing appended. Converged.
