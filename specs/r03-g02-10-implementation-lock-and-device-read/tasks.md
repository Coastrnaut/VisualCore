# Tasks: R03-G02-10 — Ripple Clockwork: Implementation lock and device-ready production packaging

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-10 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; push once per gate or every 30 minutes.
- **Order:** tests before the code they prove; agents draft both against contracts/api.md in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `project.yml`,
    `Apps/VisualCore/App/ExperienceRegistry.swift`, `Apps/VisualCore/Tests/Unit/AppModelTests.swift`,
    `Catalog/registrations.json`, `Catalog/experiences.json`, the generated `scenario-manifest.json` and
    `package-manifest.json` files, `scripts/release_check.py`, `scripts/ripple_clockwork_regression.py`,
    `scripts/test_scripts.py`, `docs/api/visualcore-public-api.txt`, the documents, every run and every commit.
  - Agent A: `Packages/VisualCore/Sources/VisualCoreExperience/ArchivedScenarioPlan.swift` and
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/ArchivedScenarioPlanTests.swift`.
  - Agent B: `Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript.swift` and
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/ScenarioScriptTests.swift`.
  - Agent C: `Packages/VisualCoreRendering/Sources/VisualCoreUI/HostedUIView.swift` and
    `Packages/VisualCoreRendering/Tests/VisualCoreUITests/HostedUIViewTests.swift`.
  - Agent D: `HarmonicHelix/Scene/HarmonicHelixScenarios.swift`,
    `HarmonicHelix/Experience/HarmonicHelixPresenter.swift`.
  - Agent E: `RippleClockwork/Scene/RippleClockworkScenarios.swift`,
    `RippleClockwork/Scene/RippleClockworkSchemaExample.swift`.
  - Agent F: `RippleClockwork/SceneTests/RippleClockworkScenarioTests.swift`.
  - Agent G: `RippleClockwork/Experience/RippleClockworkPresenter.swift`,
    `RippleClockwork/Experience/RippleClockworkExperience.swift`.
  - Agent H: `RippleClockwork/ExperienceTests/RippleClockworkPresenterTests.swift`,
    `RippleClockwork/ExperienceTests/RippleClockworkFaultTests.swift`.
  - Agent I: `scripts/check_package_manifest.py`, `docs/apps/ripple-clockwork/device-rows.json`,
    `docs/apps/ripple-clockwork/device-campaign.md` and a handover test-class file.
  - Agent J: `Apps/VisualCore/Tests/Unit/RippleClockworkCandidateTests.swift`,
    `Apps/VisualCore/Tests/UI/RippleClockworkUITests.swift`.
  - Agents draft in scratchpad copies only: no build, no commit, no edit of the repository tree.
- **Seeds and fixtures:** seed 0 for every scenario and test (rc-001 opening, R03-G02-08); the certified witnesses of
  rc-001 … rc-005 from the R03-G02-03 curriculum; the 80 archived seeds of rows R03-G02-S001 … S080 (round3.md
  §5.2.9) verbatim; no clock, no random source. No placeholder level, no open-ended generation run.
- **Tags:** [device] tasks wait for ImplementationLock-100; [owner] items are recorded as BLOCKED_OWNER_ACTION by the
  device campaign, never done here.
- **Paths:** `HarmonicHelix/…` and `RippleClockwork/…` are under `Packages/ExperiencesRound03/`.

## Phase 1: Setup

- [X] T-R03G0210-001 Check the duplicate rule (no Ripple Clockwork registration, presenter, scenario manifest,
  package manifest or device rows exist) and baseline: `swift build --package-path Packages/ExperiencesRound03`
  passes; run-check `baseline` (spec "Rejecting this feature as a duplicate"). — Verified 2026-12-03: run-check baseline exit 0 (.autonomy/migration/checks/R03-G02-10.baseline.json); no Ripple Clockwork registration, presenter, scenario or package manifest or device rows existed

## Phase 2: Foundational — shared pieces and Helix adoption (blocks US1 and US2)

- [X] T-R03G0210-002 [P] Agent A drafts `ArchivedScenarioPlanTests.swift` (first) and `ArchivedScenarioPlan.swift`
  per contracts/api.md: 12 conditions, 25 fault kinds, 80 rows, 50 cases, 5 reachable levels; `init?` refuses a code
  not matching `^R\d{2}-G\d{2}$`, a prefix outside 1 … 8 lowercase letters, or a seed list that is not exactly 80
  strings of 12 lowercase hex; assertions: `acceptanceName(1)` "acceptance-01", `faultName(50)` "fault-50",
  `archivedLevel(1)` 14, `faultArchivedLevel(1)` 18, `faultTicks(50)` 450, `analogLevel(6)` 1; for Helix's code,
  prefix and seeds, `acceptanceTitle(1)` and `faultTitle(1)` equal Helix's R03-G01-10 strings byte for byte
  (FR-R03G0210-012). — Verified 2026-12-03: ArchivedScenarioPlanTests 5/5 (swift test --filter ArchivedScenarioPlan), check archived-plan exit=0
- [X] T-R03G0210-003 [P] Agent B drafts `ScenarioScriptTests.swift` (first) and `ScenarioScript.swift` per
  contracts/api.md, with a test-only counter core: `send` runs steps, validates against `Core.controls` (an undeclared
  value is refused with the validator's code), applies, records result and digest (when `recordsDigests`), marks the
  script broken on a contradicted expectation; `idleUnchanged` and `refusedInjection` keep the digest; `spec` is nil
  when broken; two identical scripts give equal specs (FR-R03G0210-012). — Verified 2026-12-03: ScenarioScriptTests 11/11 (swift test --filter ScenarioScript), check scenario-script exit=0
- [X] T-R03G0210-004 [P] Agent C drafts `HostedUIViewTests.swift` (first) and `HostedUIView.swift`: `HostedUIView`
  returns the given view from `makeUIView`; `SingleViewHost(identifier:)` is not an accessibility element, carries
  the identifier, pins an installed view to its bounds with flexible width and height, removes and cancels the old
  view on `install` (FR-R03G0210-012). — Verified 2026-12-03: HostedUIViewTests 4/4 on sim-27.2, check hosted-ui exit=0
- [X] T-R03G0210-005 [P] Agent D drafts the Helix adoption: `HarmonicHelixScenarios` builds on
  `ArchivedScenarioPlan` (code "R03-G01", prefix "hh", its 80 seeds) and `ScenarioScript<HarmonicHelixExperienceCore>`
  (Helix-only helpers as an extension), keeping every public name as a forward; `HarmonicHelixPresenter` uses
  `HostedUIView` and `SingleViewHost` (identifier "hh.input.host") in place of its two private types. No change of
  names, entries, digests, titles or identifiers (FR-R03G0210-012; SC-R03G0210-006). — Verified 2026-12-03: Helix adoption installed; HarmonicHelixScenarioTests 9/9 against the committed manifest (helix-identical), rewrite + git diff --exit-code clean (helix-rewrite, helix-manifest-diff); presenter/fault/input 30/30 on sim-27.2 (helix-presenter)
- [X] T-R03G0210-006 Lead installs T-002 … T-005; `swift test --package-path Packages/VisualCore` (run-check
  `shared-host`); `check_public_api.py --update` then check (`api-baseline`); `check_documented_api.py --sources
  Packages/VisualCore/Sources` (`api-documented`); `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path
  Packages/ExperiencesRound03 --filter HarmonicHelixScenario`, then `git diff --exit-code
  Packages/ExperiencesRound03/HarmonicHelix/scenario-manifest.json` and the run without the switch
  (`helix-identical`); VisualCoreUI tests on sim-27.2 (`xcodebuild_package.py --package
  Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --only-testing VisualCoreUITests/HostedUIViewTests`,
  `ui-glue`); Helix presenter tests on sim-27.2
  (`helix-presenter`); `check_package_manifest.py --experience r03-g01.harmonic-helix --write` then check
  (`helix-package`). — Verified 2026-12-03: shared-host exit=0 (479+ tests), api-baseline and api-documented exit=0, helix-identical/helix-rewrite/helix-manifest-diff exit=0, ui-glue = hosted-ui (HostedUIViewTests 4/4 sim-27.2), helix-presenter 30/30 sim-27.2, helix-package exit=0 after --write

## Phase 3: User Story 1 — Ripple Clockwork opens inside the one app (P1) 🎯 MVP

**Independent test**: a debug build with `-vcCandidates -uitestEntitlement premium` opens Ripple Clockwork to a
rendered first frame and solves rc-001; without the entitlement it is refused; without `-vcCandidates` it is absent.

- [X] T-R03G0210-007 [P] [US1] Agent E drafts `RippleClockworkSchemaExample.swift`:
  `RippleClockworkExperienceCore.schemaOneMigrationExample() -> MigrationExample?`, version 1, the fresh opening's
  R03-G02-07 progress payload in the shape `RippleClockworkSave.migrateOneToTwo` accepts; it restores through
  `migrations` to a core whose digest equals a fresh preparation's (FR-R03G0210-003; research R4). — Verified 2026-12-03: RippleClockworkScenarioTests 9/9 (141 scenarios replayed twice, committed manifest equal to a regeneration, schema-1 example restores to the fresh digest), check host-scenarios exit=0
- [X] T-R03G0210-008 [P] [US1] Agent H drafts `RippleClockworkPresenterTests.swift` (simulator, written first):
  prepare seed 0, activate, draw one frame non-blank with probes `backdrop-top-left` and `backdrop-bottom-left`
  "dark"; panel controls turn a dial and shift a selector (digest changes as the core's); the summary names level 1
  and the dials; tiers 0 … 3 keep the digest; teardown and a memory warning leave zero live GL objects; 12 open/close
  cycles grow memory under 2 MiB (SC-R03G0210-003). — Verified 2026-12-03: presenter, memory and fault suites 26/26 on sim-27.2 (sim27-presenter-r2) and sim-26.5 (sim26-presenter), after implement amendment I1
- [X] T-R03G0210-009 [P] [US1] Agent H drafts `RippleClockworkFaultTests.swift`: one test per GL-side kind of
  research R3a (context recreation, rapid pause/resume, NaN payload, end-of-level save, tier switch, rotation, motion
  reduction, screen reader focus, corrupt save, shader variant failure, memory warning, double tap during drag,
  camera clipping, two-finger release, lost surface, disk write interruption, restarted process, keyboard focus,
  long procedural scene), named by case ids (e.g. `contextRecreationF001F026`), seed 0, the digest unchanged and the
  drawing recovered or a typed failure (FR-R03G0210-005). — Verified 2026-12-03: presenter, memory and fault suites 26/26 on sim-27.2 (sim27-presenter-r2) and sim-26.5 (sim26-presenter), after implement amendment I1
- [X] T-R03G0210-010 [P] [US1] Agent G drafts `RippleClockworkPresenter.swift` (`ExperiencePresenter`, Core
  `RippleClockworkExperienceCore`): setup builds `RippleClockworkLitDrawing` at the core's tier (geometry drawing on
  a program failure, no probes then), draw recompiles only when the snapshot key (level, dial steps, selectors,
  tier) changes, teardown releases GPU, `shedCaches`, `describe`, `makeControls` (panel with dial and selector
  steppers, Undo, Redo, Restart, Commit, Hint, level list, guide, Watch; `HostedUIView` of a `SingleViewHost`
  ("rc.input.host") with `RippleClockworkInputView`), `pointer`/`cancelPointers` through
  `RippleClockworkInteraction`, `probes` = `RippleClockworkFrameProbes` (FR-R03G0210-002, 004). — Verified 2026-12-03: installed; builds for iOS; presenter and fault suites 26/26 on sim-27.2 and sim-26.5 (sim27-presenter-r2, sim26-presenter)
- [X] T-R03G0210-011 [P] [US1] Agent G drafts `RippleClockworkExperience.swift`: `id`
  (`r03-g02.ripple-clockwork`), public `make(id:storage:reduceMotion:reduceFlashing:) -> any Experience` and the
  internal test `make` returning `ExperienceShell<RippleClockworkPresenter>`, as `HarmonicHelixExperience`
  (FR-R03G0210-002). — Verified 2026-12-03: installed; builds for iOS; presenter and fault suites 26/26 on sim-27.2 and sim-26.5 (sim27-presenter-r2, sim26-presenter)
- [X] T-R03G0210-029 [US1] Lead adds `VisualCoreExperienceHost` and `VisualCoreParameters` (package
  VisualCoreRendering and VisualCore, as Helix's targets name them) to the `RippleClockworkExperience` and
  `RippleClockworkExperienceTests` targets in `Packages/ExperiencesRound03/Package.swift`; `swift build` passes
  (analyze A1; FR-R03G0210-002). — Verified 2026-12-03: swift build of ExperiencesRound03 with both products on the two Ripple targets, check package-deps exit=0
- [X] T-R03G0210-012 [US1] Lead installs T-007 … T-011 (after T-029) and runs the presenter and fault tests on
  sim-27.2 and sim-26.5; run-checks `sim27-presenter`, `sim26-presenter`. — Verified 2026-12-03: T-007…T-011 installed after T-029; checks sim27-presenter-r2 and sim26-presenter exit=0 (26/26 each); first sim27-presenter exit=65 fixed by amendment I1
- [X] T-R03G0210-013 [US1] Lead links and registers the candidate: `project.yml` (products RippleClockworkCore,
  RippleClockworkScene, RippleClockworkExperience), `xcodegen generate`, `ExperienceRegistry.swift` (imports,
  `fileprivate static var rippleClockwork`, `candidates = [rippleClockwork]` with the schema-1 example, opening seed
  0 and the scenario manifest under DEBUG or VISUALCORE_AUTOMATION), `AppModelTests.swift` (the synthetic candidate
  id moves to `r03-g03.prism-symphony`) (FR-R03G0210-001, 003). — Verified 2026-12-03: project.yml links the three Ripple products, xcodegen generate; registry candidates = [rippleClockwork] with schema-1 example, seed 0, manifest; AppModelTests synthetic id r03-g03.prism-symphony; app build-for-testing PASS, app-unit exit=0 (161 tests)
- [X] T-R03G0210-014 [US1] Lead adds the `Catalog/registrations.json` entry (capabilities, `level-0` … `level-3`, a
  palette from the look table, content {curriculum digest, 100}, manifest path, permissions [], summary ≤ 300
  characters), runs `python3 scripts/build_catalog.py` then `--check` and `CatalogSearchTests`; `available` stays
  false (FR-R03G0210-006). — Verified 2026-12-03: registrations.json entry (5 capabilities, level-0…3, palette, curriculum e32f8454…, 100 levels, manifest, summary 248 chars); build_catalog then --check (catalog exit=0); CatalogSearchTests in app-unit; RealCatalogTests updated (catalog-fixtures-r2 exit=0); available stays false (51)
- [X] T-R03G0210-015 [P] [US1] Agent J drafts `RippleClockworkCandidateTests.swift` (not in `all`; in `candidates`
  with a manifest and the schema-1 example; refused `.notEntitled` without the entitlement; available count
  unchanged without `-vcCandidates`) and `RippleClockworkUITests.swift` (launch `-vcCandidates -uitestEntitlement
  premium`, open Ripple Clockwork, first frame, solve rc-001 with panel buttons, read the solved text, attach a
  screenshot) (FR-R03G0210-011). — Verified 2026-12-03: RippleClockworkCandidateTests 7/7 (app-unit) and RippleClockworkUITests 1/1 solving rc-001 (app-ui), iOS 27.2
- [X] T-R03G0210-016 [US1] Lead installs T-015, builds the app for testing on sim-27.2 and runs the chunks
  `RippleClockworkCandidateTests`, `HarmonicHelixCandidateTests`, `AppModelTests`, `CatalogSearchTests`,
  `RippleClockworkUITests`; run-checks `app-unit`, `app-ui` (SC-R03G0210-001). — Verified 2026-12-03: built once for testing on sim-27.2; app-unit exit=0 (Ripple 7, Helix 7, AppModelTests, CatalogSearchTests; 161 tests), app-ui exit=0 (UI chunk l4)

## Phase 4: User Story 2 — The verification runner can run the scenarios (P1)

**Independent test**: `verify_experiences.py --only r03-g02.ripple-clockwork --dry-run` plans the scenarios with no
content shortfall.

- [X] T-R03G0210-017 [P] [US2] Agent F drafts `RippleClockworkScenarioTests.swift` (first): 141 scenarios with unique
  names in order, counts 80 and 50, titles from `RippleClockworkScenarios.plan`, every entry's control declared,
  every scenario replayed twice to its expected digests and outcome, `completion` and `full-playthrough`
  `level-solved`, `rejection` all refused, manifest < 4 MiB, the committed file equal to a regeneration and rewritten
  only with `UPDATE_SCENARIO_MANIFEST=1`; the schema-1 example test of T-007 (SC-R03G0210-002). — Verified 2026-12-03: RippleClockworkScenarioTests 9/9 (141 scenarios replayed twice, committed manifest equal to a regeneration, schema-1 example restores to the fresh digest), check host-scenarios exit=0
- [X] T-R03G0210-018 [P] [US2] Agent E drafts `RippleClockworkScenarios.swift` per contracts/api.md and research
  R3/R3a: `plan` (R03-G02, "rc", the 80 archived seeds), `RippleClockworkFrameProbes`, the 9 standard scenarios,
  `full-playthrough` (rc-001 … rc-003 by their certified witnesses and `play.commit`, `level.open` between), `hero`
  (rc-001 won; the probes), `acceptance-01` … `acceptance-80` and `fault-01` … `fault-50` by the analog tables, all
  through `ScenarioScript<RippleClockworkExperienceCore>` (FR-R03G0210-005). — Verified 2026-12-03: RippleClockworkScenarioTests 9/9 (141 scenarios replayed twice, committed manifest equal to a regeneration, schema-1 example restores to the fresh digest), check host-scenarios exit=0
- [X] T-R03G0210-019 [US2] Lead installs T-017 and T-018, generates `RippleClockwork/scenario-manifest.json` with
  `UPDATE_SCENARIO_MANIFEST=1`, reruns without the switch (`host-scenarios`), then the runner's dry run and content
  audit for the id (`runner-plan`, `content-audit`) (US2; SC-R03G0210-002). — Verified 2026-12-03: manifest generated with UPDATE_SCENARIO_MANIFEST=1 and rerun (host-scenarios-r2 exit=0), runner-plan exit=0 (9 standard scenarios, iOS 27.x), content-audit exit=0 (52 registered)

## Phase 5: User Story 3 — The package is accounted for by hash (P2)

**Independent test**: the check passes on the tree and fails a changed, a missing and an unlisted file by path.

- [X] T-R03G0210-020 [P] [US3] Agent I extends `scripts/check_package_manifest.py`: the Ripple row of research R5,
  per-row `shader_names` replacing `SHADER_NAMES` (Helix's four unchanged), docstring updated; handover test class
  `RippleClockworkPackageManifestCheckTests` (real tree passes; planted changed, missing, unlisted and a pin edit fail
  by name) (FR-R03G0210-007, 008). — Verified 2026-12-03: check_package_manifest per-row shader_names (Helix's four unchanged, PASS 77 files) and the Ripple row (7 pins); RippleClockworkPackageManifestCheckTests 15/15
- [X] T-R03G0210-021 [US3] Lead installs T-020, writes `docs/apps/ripple-clockwork/package-manifest.json` with
  `--write` after the last source change, adds release-check step `package-manifest-r03-g02` and the regression part
  `package`, inserts the test class; run-check `package-manifest` (SC-R03G0210-004). — Verified 2026-12-03: package-manifest.json written (76 files) after the last source change; release step package-manifest-r03-g02; regression part package (+ presenter run, presenter memory); RippleClockworkRegressionTests 7/7; check package-manifest exit=0

## Phase 6: User Story 4 — The device campaign knows what to run (P2)

**Independent test**: `check_device_rows.py --experience r03-g02.ripple-clockwork` passes with 8 rows.

- [X] T-R03G0210-022 [P] [US4] Agent I drafts `docs/apps/ripple-clockwork/device-rows.json` (RC-D1 … RC-D8 of
  research R6, devices DEV1/2/3-R03-G02, 11 device scenarios, status "pending device campaign", the 30-minute stress
  on D3 only, D3 never updated from iPadOS 26.5), `device-campaign.md` and the handover class
  `RippleClockworkDeviceRowsCheckTests` (FR-R03G0210-009, 010). — Verified 2026-12-03: device-rows.json RC-D1…RC-D8 and device-campaign.md installed; check_device_rows PASS (8 rows, 11 scenarios)
- [X] T-R03G0210-023 [US4] Lead installs T-022, adds release-check step `device-rows-r03-g02`, inserts the test
  class; run-check `device-rows` (SC-R03G0210-005). — Verified 2026-12-03: release step device-rows-r03-g02 added; RippleClockworkDeviceRowsCheckTests 21/21; check device-rows exit=0

## Phase 7: User Story 5 — No device success is claimed (P3)

- [X] T-R03G0210-024 [US5] Lead confirms DEV1/2/3-R03-G02 pending and no file under `docs/apps/ripple-clockwork/` or
  the README states a device result (pattern `"result"|measured|passed on (D1|D2|D3|device)`); run-check
  `no-device-claims` (SC-R03G0210-008). — Verified 2026-12-03: DEV1/2/3-R03-G02 pending in the ledger; check_device_rows claim scan of docs/apps/ripple-clockwork passes (no-device-claims exit=0); README R03-G02 row has no hit of the pattern
- [ ] T-R03G0210-025 [device] After ImplementationLock-100: run RC-D1 … RC-D8 on D1, D2, D3 in order (the stress
  session on D3 only); every device handling step is [owner] and recorded as BLOCKED_OWNER_ACTION when not done;
  evidence ids DEV1-R03-G02, DEV2-R03-G02, DEV3-R03-G02.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0210-026 Lead runs `scripts/test_scripts.py` alone and both regression commands; run-checks
  `script-tests`, `ripple-regression`, `helix-regression`. — Verified 2026-12-03: script-tests-r2 exit=0 (1075 tests, alone); ripple-regression exit=0 (host, sim27, sim26, memory, stills, package PASS); helix-regression exit=0 (all six parts PASS)
- [X] T-R03G0210-027 Lead runs the CI local mirror (`ci-local`, SC-R03G0210-007) and the reference regression in two
  chunks (`reference-1`, `reference-2`). — Verified 2026-12-03: ci-local exit=0 (unfiltered ExperiencesRound03 host tests, CI's round03 job); reference-1 and reference-2 exit=0 (the seven-step ProjectM reference regression)
- [X] T-R03G0210-028 Lead updates `README.md` (R03-G02 row, date), `Packages/VisualCore/README.md` and
  `Packages/VisualCoreRendering/README.md` rows, `docs/automatedtesting.md` (shared scenario pieces lesson); runs
  `validate_autocreator.py`; run-check `docs` (FR-R03G0210-012). — Verified 2026-12-03: README R03-G02 row (R03-G02-10 sentence, spec link) and date, Packages/VisualCore and VisualCoreRendering README rows, docs/automatedtesting.md lesson and date; validate_autocreator PASS (docs exit=0)

## Dependencies

Phase 1 → Phase 2 (T-006 needs T-002 … T-005) → US1 (T-012 needs T-008 … T-011; T-013 needs T-011 and T-019's
manifest; T-016 needs T-013 … T-015) and US2 (T-019 needs T-006, T-017, T-018) → US3 (T-021 after the last source
change) and US4 (independent of US1) → US5 → Polish. T-025 waits for ImplementationLock-100.

## Parallel execution

- Agents A … J start together (ten file sets, no overlap); D, E and G write against contracts/api.md.
- On the lead: T-006 first (shared pieces), then T-019 while presenter tests run; T-023 while app tests run.

## Implementation strategy

The shared pieces and Helix's unchanged output come first, so every later step builds on proven shared code. MVP is
US1 (candidate opens in the app); US2 follows from the same registration; US3 and US4 close the packaging; US5 and
polish seal the gate. The package manifests are written last, after every source of the gate is final.

## Analysis amendment log (2026-12-03)

- A1 (high): Ripple's Experience and ExperienceTests targets lack `VisualCoreExperienceHost` and
  `VisualCoreParameters`; plan corrected, T-029 added before T-012.
- A2: research R7 names the level-list view.
- A3: T-006 names the VisualCoreUI test command.
- A4: spec "Identity" line (mechanic and shader signature).
- A5, stale assumptions to verify before execution: `AppModelTests.swift` line 132 still uses
  `r03-g02.ripple-clockwork` as its synthetic candidate (verified; `r03-g03.prism-symphony` exists in the catalog);
  Helix's forwarded helper names are the ones its tests call; `ExperienceStorage` is the factory's parameter type in
  VisualCoreExperience (corrected at the second analysis pass: it lives in VisualCoreExperience, not the host).
- Second pass (2026-12-03): no placeholder, no stale "no new package edge" text, 29 tasks; Helix's scene tests call
  only `acceptanceRows` and `faultCases` of the forwarded names, both kept. No blockers.

## Implement amendment log (2026-12-03)

- I1: the second backdrop probe moved from (0.98, 0.98) `backdrop-bottom-right` to (0.02, 0.98)
  `backdrop-bottom-left`: on the iOS 27.2 simulator the ripple sheet covers the right of rc-001's frame (a 7 × 7 grid
  of the first frame was dark only on its left), so the bottom-right corner drew `blue`. Spec text, research R7 and
  the contract follow; the scenario manifest was regenerated (hero and Graphics probes).
- I2: the presenter declares `RippleClockworkFrameProbes.frameProbes` (one table in the Scene target) instead of its
  own position table.

## Phase 9: Convergence

- [X] T-R03G0210-030 Record that Harmonic Helix's package manifest changed only in the sha256 of the two adopted
  sources (`HarmonicHelixScenarios.swift`, `HarmonicHelixPresenter.swift`), with its curriculum digest, four shader
  pins and scenario-manifest hash unchanged since R03-G02-09 (run-check `helix-package-delta`) per SC-R03G0210-006
  (partial) — Verified 2026-12-03: check_package_manifest --since 079c8bf81 --allow the two adopted Helix sources: PASS, 2 allowed changes, curriculum, 4 shader pins and scenario-manifest hash unchanged (helix-package-delta exit=0); new option tested (script-tests-r3, 1076 tests)
