# Tasks: R03-G01-10 — Harmonic Helix: Implementation lock and device-ready production packaging

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-10 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; push once per gate or every 30 minutes.
- **Order:** tests before the code they prove; agents draft both against the contract in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, `project.yml`, `Apps/VisualCore/App/ExperienceRegistry.swift`,
    `Apps/VisualCore/Tests/Unit/AppModelTests.swift`, `Catalog/registrations.json`, `Catalog/experiences.json`, the
    generated `scenario-manifest.json` and `package-manifest.json`, `scripts/release_check.py`,
    `scripts/harmonic_helix_regression.py`, `scripts/test_scripts.py`, the documents, every run and every commit.
  - Agent A drafts `Scene/HarmonicHelixScenarios.swift` and `Scene/HarmonicHelixSchemaExample.swift`.
  - Agent B drafts `SceneTests/HarmonicHelixScenarioTests.swift`.
  - Agent C drafts `Experience/HarmonicHelixPresenter.swift` and `Experience/HarmonicHelixExperience.swift`.
  - Agent D drafts `ExperienceTests/HarmonicHelixPresenterTests.swift` and
    `ExperienceTests/HarmonicHelixFaultTests.swift`.
  - Agent E drafts `scripts/check_package_manifest.py` and a handover test class file.
  - Agent F drafts the round-three discovery in `scripts/check_device_rows.py`,
    `docs/apps/harmonic-helix/device-rows.json`, `docs/apps/harmonic-helix/device-campaign.md` and a handover test
    class file.
  - Agent G drafts `Apps/VisualCore/Tests/Unit/HarmonicHelixCandidateTests.swift` and
    `Apps/VisualCore/Tests/UI/HarmonicHelixUITests.swift`.
  - Agents draft in scratchpad copies only: no build, no commit, no edit of the repository tree.
- **Seeds and fixtures:** seed 0 for every scenario and test (hh-001 opening, R03-G01-08); the certified witnesses of
  hh-001 … hh-005 from the R03-G01-03 curriculum; no clock, no random source. No placeholder level, no open-ended
  generation run.
- **Tags:** [device] tasks wait for ImplementationLock-100; [owner] items are recorded as BLOCKED_OWNER_ACTION by the
  device campaign, never done here.
- **Paths:** `Core`, `Scene`, `SceneTests`, `Experience`, `ExperienceTests` are under
  `Packages/ExperiencesRound03/HarmonicHelix/`.

## Phase 1: Setup

- [X] T-R03G0110-001 Check the duplicate rule (no Harmonic Helix registration, presenter, scenario manifest, package
  manifest or device rows exist) and baseline the package: `swift build --package-path Packages/ExperiencesRound03`
  passes; record as run-check `baseline` (spec "Rejecting this feature as a duplicate"). — Verified 2026-12-03: run-check baseline exit 0 (.autonomy/migration/checks/R03-G01-10.baseline.json); no Harmonic Helix registration, presenter, scenario or package manifest or device rows existed

## Phase 2: Foundational (blocks US1 and US2)

- [X] T-R03G0110-002 [P] Agent A drafts `Scene/HarmonicHelixSchemaExample.swift`:
  `HarmonicHelixExperienceCore.schemaOneExample() -> ExperienceSnapshot?`, version 1, the fresh opening's payload in
  the shape `HelixSave.migrateOneToTwo` accepts; unit assertion: it restores through `migrations` to a core whose
  digest equals a fresh preparation's (FR-R03G0110-003; research R4). — Verified 2026-12-03: 2026-12-03 host-scenarios exit 0 (9 tests, 141 scenarios replayed twice; manifest 473 KB)
- [X] T-R03G0110-003 [P] Agent A drafts `Scene/HarmonicHelixScenarios.swift` per contracts/api.md: `manifest(for:)`
  with `controls` = the core's 12, `kind` "game", `round` 3, seed "0", and in order the 9 standard scenarios,
  `full-playthrough` (wins hh-001 … hh-003 by their certified witnesses and `play.commit`, `level.open` between),
  `hero` (hh-001 won; probes `level` "hh-001", `solved` "true"), `acceptance-01` … `acceptance-80` (row r on level
  (r − 1) mod 5 + 1, the archived row's condition, title with the archived level and seed) and `fault-01` …
  `fault-50` (the case's logic invariant), both by the analog tables of research R3a; every digest derived by
  playing the entries on a core (FR-R03G0110-005). — Verified 2026-12-03: 2026-12-03 host-scenarios exit 0 (9 tests, 141 scenarios replayed twice; manifest 473 KB)
- [X] T-R03G0110-004 [P] Agent B drafts `SceneTests/HarmonicHelixScenarioTests.swift` (written first, fails without
  T-003): 141 scenarios with unique names, counts 80 and 50, every entry's control declared, every scenario replayed
  twice to its expected digests and outcome, manifest < 4 MiB (`ScenarioManifest.maxBytes`), the committed file equal
  to a regeneration and rewritten only when `UPDATE_SCENARIO_MANIFEST=1`; the schema-1 example test of T-002
  (SC-R03G0110-002). — Verified 2026-12-03: 2026-12-03 host-scenarios exit 0 (9 tests, 141 scenarios replayed twice; manifest 473 KB)
- [X] T-R03G0110-005 Lead installs T-002 … T-004, generates `scenario-manifest.json` with
  `UPDATE_SCENARIO_MANIFEST=1`, then runs `swift test --package-path Packages/ExperiencesRound03 --filter
  "HarmonicHelixScenario|HarmonicHelixSchemaExample"` without the switch; run-check `host-scenarios`. — Verified 2026-12-03: 2026-12-03 host-scenarios exit 0 (9 tests, 141 scenarios replayed twice; manifest 473 KB)

## Phase 3: User Story 1 — Harmonic Helix opens inside the one app (P1) 🎯 MVP

**Independent test**: a debug build with `-vcCandidates -uitestEntitlement premium` opens Harmonic Helix to a
rendered first frame and solves hh-001; without the entitlement it is refused; without `-vcCandidates` it is absent.

- [X] T-R03G0110-006 [P] [US1] Agent D drafts `ExperienceTests/HarmonicHelixPresenterTests.swift` (simulator):
  prepare seed 0, activate, draw one frame non-blank with probes `level` "hh-001" and `solved` "false"; panel controls
  turn a dial (digest changes as the core's); summary names level 1 and the dials; tier 0 … 3 keeps the digest;
  teardown leaves zero live GL objects; 12 open/close cycles grow memory under 2 MiB (SC-R03G0110-003). — Verified 2026-12-03: sim27-presenter and sim26-presenter exit 0 (25 tests: 7 presenter, 18 fault; growth 208 KiB over 12 cycles)
- [X] T-R03G0110-007 [P] [US1] Agent D drafts `ExperienceTests/HarmonicHelixFaultTests.swift`: one test per GL-side
  simulator part of research R3a's fault table (17 kinds, named by their case ids, e.g.
  `contextRecreationF001F026`), each with seed 0, the digest unchanged and the drawing recovered or a typed failure
  (FR-R03G0110-005). — Verified 2026-12-03: sim27-presenter and sim26-presenter exit 0 (25 tests: 7 presenter, 18 fault; growth 208 KiB over 12 cycles)
- [X] T-R03G0110-008 [P] [US1] Agent C drafts `Experience/HarmonicHelixPresenter.swift` (`ExperiencePresenter`, Core
  `HarmonicHelixExperienceCore`): setup builds `HarmonicHelixLitDrawing` at the core's tier, draw updates the snapshot
  only when level, settings or tier changed, teardown `releaseGPU`, `shedCaches`, `describe`, `makeControls`
  (`UIViewRepresentable` around input, guide and level-list views), `pointer`/`cancelPointers` through
  `HarmonicHelixInteraction`, `probes` (FR-R03G0110-002, 004). — Verified 2026-12-03: sim27-presenter and sim26-presenter exit 0 (25 tests: 7 presenter, 18 fault; growth 208 KiB over 12 cycles)
- [X] T-R03G0110-009 [P] [US1] Agent C drafts `Experience/HarmonicHelixExperience.swift`: `id`
  (`r03-g01.harmonic-helix`), public `make(id:storage:reduceMotion:reduceFlashing:)` and the internal test `make`
  returning `ExperienceShell<HarmonicHelixPresenter>`, as `StarlightSurveyorsExperience` (FR-R03G0110-002). — Verified 2026-12-03: sim27-presenter and sim26-presenter exit 0 (25 tests: 7 presenter, 18 fault; growth 208 KiB over 12 cycles)
- [X] T-R03G0110-010 [US1] Lead installs T-006 … T-009 and runs the presenter and fault tests on sim-27.2 and
  sim-26.5 (`xcodebuild_package.py … --only-testing HarmonicHelixExperienceTests/HarmonicHelixPresenterTests` and
  `…/HarmonicHelixFaultTests`); run-checks `sim27-presenter`, `sim26-presenter`. — Verified 2026-12-03: sim27-presenter and sim26-presenter exit 0 (25 tests: 7 presenter, 18 fault; growth 208 KiB over 12 cycles)
- [X] T-R03G0110-011 [US1] Lead links the packages and registers the candidate: `project.yml` (package
  `ExperiencesRound03`; products HarmonicHelixCore, HarmonicHelixScene, HarmonicHelixExperience), `xcodegen generate`,
  `ExperienceRegistry.swift` (imports, `fileprivate static var harmonicHelix`, `candidates = [harmonicHelix]` with
  examples, opening seed 0 and the scenario manifest under DEBUG or VISUALCORE_AUTOMATION), `AppModelTests.swift`
  (the synthetic candidate becomes `r03-g02.ripple-clockwork`), and the `Package.swift` comment (FR-R03G0110-001,
  003). — Verified 2026-12-03: app-unit exit 0 (HarmonicHelixCandidateTests 7, AppModelTests, CatalogSearchTests; 154 tests, iOS 27.2)
- [X] T-R03G0110-012 [US1] Lead adds the `Catalog/registrations.json` entry (5 capabilities, `level-0` … `level-3`, a
  5-colour palette from the look table, content {curriculum digest, 100}, manifest path, permissions [], summary ≤
  300 characters) and runs `python3 scripts/build_catalog.py` then `--check`; `available` stays false
  (FR-R03G0110-006). — Verified 2026-12-03: catalog exit 0 (build_catalog --check: 100 experiences, 50 available)
- [X] T-R03G0110-013 [P] [US1] Agent G drafts `Tests/Unit/HarmonicHelixCandidateTests.swift` (candidate not in `all`,
  in `candidates` with a manifest and the schema-1 example; refused `.notEntitled` without the entitlement; 50
  available without `-vcCandidates`) and `Tests/UI/HarmonicHelixUITests.swift` (launch `-vcCandidates
  -uitestEntitlement premium`, open Harmonic Helix, first frame, solve hh-001 with panel buttons, read the solved text,
  attach a screenshot) (FR-R03G0110-011). — Verified 2026-12-03: app-unit exit 0 (7 candidate tests)
- [X] T-R03G0110-014 [US1] Lead installs T-013, builds the app for testing on sim-27.2 and runs the chunks
  `HarmonicHelixCandidateTests`, `AppModelTests`, `CatalogSearchTests`, `HarmonicHelixUITests`; run-checks
  `app-unit`, `app-ui` (SC-R03G0110-001). — Verified 2026-12-03: app-unit and app-ui-2 exit 0 (UI: hh-001 solved with panel buttons, iOS 27.2)

## Phase 4: User Story 2 — The verification runner can run the scenarios (P1)

**Independent test**: `verify_experiences.py --only r03-g01.harmonic-helix --dry-run` plans 141 scenarios with no
content shortfall.

- [X] T-R03G0110-015 [US2] Lead runs the runner's dry run and its content audit for the id; run-check `runner-plan`
  (US2 scenario 3; SC-R03G0110-002). — Verified 2026-12-03: runner-plan exit 0 (9 standard scenarios on iOS 27.x); content-audit exit 0 (51 registered; Harmonic Helix 80 acceptance, 50 fault, 100 levels)

## Phase 5: User Story 3 — The package is accounted for by hash (P2)

**Independent test**: the check passes on the tree and fails a changed, a missing and an unlisted file by path.

- [X] T-R03G0110-016 [P] [US3] Agent E drafts `scripts/check_package_manifest.py` per contracts/api.md (schema 1,
  `git ls-files` of the six target directories plus `scenario-manifest.json`, sha256, curriculum digest and four
  shader pins read from sources, `--write`, `--root`) and the handover test class `PackageManifestCheckTests`
  (passes the real tree; planted changed, missing, unlisted and a pin mismatch fail by name) (FR-R03G0110-007, 008). — Verified 2026-12-03: package-manifest exit 0 (PackageManifestCheckTests pass: changed, missing, unlisted, pin edit named)
- [X] T-R03G0110-017 [US3] Lead installs T-016, writes `docs/apps/harmonic-helix/package-manifest.json` with
  `--write`, adds the release-check step `package-manifest-r03-g01` and the regression part `package`, inserts the
  test class in `scripts/test_scripts.py`; run-check `package-manifest` (SC-R03G0110-004). — Verified 2026-12-03: package-manifest exit 0 (77 files, curriculum de1d4917ebed, 4 shader pins); release-steps exit 0

## Phase 6: User Story 4 — The device campaign knows what to run (P2)

**Independent test**: `check_device_rows.py --experience r03-g01.harmonic-helix` passes with 8 rows; planted defects
fail by name.

- [X] T-R03G0110-018 [P] [US4] Agent F drafts the round-three task discovery in `scripts/check_device_rows.py` (rules
  unchanged), `docs/apps/harmonic-helix/device-rows.json` (HH-D1 … HH-D8 of research R6, devices
  DEV1/2/3-R03-G01, 11 device scenarios, status "pending device campaign", the 30-minute stress on D3 only),
  `device-campaign.md` and the handover class `HarmonicHelixDeviceRowsCheckTests` (FR-R03G0110-009, 010). — Verified 2026-12-03: device-rows exit 0 (HarmonicHelixDeviceRowsCheckTests 13 pass; 6 round-three [device] tasks found)
- [X] T-R03G0110-019 [US4] Lead installs T-018, adds release-check step `device-rows-r03-g01`, inserts the test class;
  reviews that plan and definition agree on ids, titles, devices and gating; run-check `device-rows`
  (SC-R03G0110-005). — Verified 2026-12-03: device-rows and release-steps exit 0 (8 rows, 11 scenarios)

## Phase 7: User Story 5 — No device success is claimed (P3)

- [X] T-R03G0110-020 [US5] Lead confirms the ledger leaves DEV1/2/3-R03-G01 pending and that no file under
  `docs/apps/harmonic-helix/` or the README states a device result (`grep` for result fields); run-check
  `no-device-claims`, the pattern `"result"|measured|passed on (D1|D2|D3|device)` (SC-R03G0110-008). — Verified 2026-12-03: no-device-claims exit 0 (DEV1/2/3-R03-G01 pending; round-three claim scan of docs/apps/harmonic-helix finds none)
- [ ] T-R03G0110-021 [device] After ImplementationLock-100: run HH-D1 … HH-D8 on D1, D2, D3 in order (the stress
  session on D3 only); every device handling step is [owner] and recorded as BLOCKED_OWNER_ACTION when not done;
  evidence ids DEV1-R03-G01, DEV2-R03-G01, DEV3-R03-G01.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0110-022 Lead runs `scripts/test_scripts.py` alone and the regression command (all parts); run-checks
  `script-tests`, `regression-command`. — Verified 2026-12-03: script-tests-3 exit 0 (1028); regression-command-3 exit 0 (host, sim27, sim26, memory 320 KiB growth isolated, stills 0/255, package)
- [X] T-R03G0110-023 Lead runs the CI local mirror; run-check `ci-local` (SC-R03G0110-007). — Verified 2026-12-03: ci-local exit 0 (swift test, 122 tests in 14 suites)
- [X] T-R03G0110-024 Lead updates `README.md` (R03-G01 row: candidate, package manifest, pending device rows; date)
  and `docs/automatedtesting.md` (new checks and lessons); runs `validate_autocreator.py`; run-check `docs`
  (FR-R03G0110-012). — Verified 2026-12-03: docs exit 0 (README R03-G01 row and docs/automatedtesting.md updated; validate_docs now reads wrapped task blocks: 490 dossiers, 0 problems)

## Dependencies

Phase 1 → Phase 2 → US1 (T-010 needs T-008/T-009; T-011 needs T-005 and T-009; T-014 needs T-011 … T-013) → US2
(needs T-011, T-012) → US3 (T-017 after the last source change, so the hashes are final) and US4 (independent of
US1) → US5 → Polish. T-021 waits for ImplementationLock-100.

## Parallel execution

- Agents A, B, C, D, E, F, G start together (seven files sets, no overlap).
- On the lead: T-005 while agents C/D work; T-019 (scripts) while app tests run in the background.

## Implementation strategy

MVP is US1 (candidate opens in the app); US2 follows from the same registration; US3 and US4 close the packaging;
US5 and polish seal the gate. The package manifest is written last, after every source of the gate is final.

## Phase 9: Convergence

- [X] T-R03G0110-025 Reconcile the frame probes with the runner: `FrameProbe.expected` is a `FrameColorClass` read
  at a pixel, so a level id or a solved flag cannot be a probe value. Amend FR-R03G0110-004, contracts/api.md and the
  research R3a Graphics row to backdrop colour-class probes (`HarmonicHelixFrameProbes`, none on the fallback
  drawing), with the open level and the solved state proven through the scenario outcome and digests; rerun the
  docs check per FR-R03G0110-004 (contradicts) — Verified 2026-12-03: docs-converge exit 0 (FR-R03G0110-004, contracts/api.md and research R3a amended to the backdrop colour-class probes the presenter declares)
- [X] T-R03G0110-026 Correct contracts/api.md (`scenarios() -> [ScenarioSpec]`, `schemaOneMigrationExample()` for
  the registration) and data-model.md (`examples`: the schema-1 `MigrationExample`) to the implemented API per
  contracts/api.md (partial) — Verified 2026-12-03: docs-converge exit 0 (contracts/api.md: [ScenarioSpec], schemaOneMigrationExample, HarmonicHelixFrameProbes; data-model examples row)

## Phase 10: Convergence

- [X] T-R03G0110-027 Align plan.md's architecture flow and CPU-isolation note with the corrected FR-R03G0110-004: the
  presenter's probes are `HarmonicHelixFrameProbes` backdrop colour classes read from the drawn frame (none on the
  fallback drawing); the open level and the solved state are proven through outcome and digests, never pixels per
  plan: architecture and flow (contradicts) — Verified 2026-12-03: docs-converge-2 exit 0 (plan.md architecture flow and CPU-isolation note name the backdrop colour-class probes)
