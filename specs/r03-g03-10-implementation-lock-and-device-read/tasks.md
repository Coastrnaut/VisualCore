# Tasks: R03-G03-10 — Prism Symphony: Implementation lock and device-ready production packaging

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md)

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-10 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers; push once per gate or every 30 minutes.
- **Order:** tests before the code they prove; agents draft both against contracts/api.md in parallel.
- **Ownership (no overlaps):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `project.yml`,
    `Apps/VisualCore/App/ExperienceRegistry.swift`, `Apps/VisualCore/Tests/Unit/AppModelTests.swift`,
    `Catalog/registrations.json`, `Catalog/experiences.json`, the generated `scenario-manifest.json` and
    `package-manifest.json` files, `scripts/release_check.py`, `scripts/prism_symphony_regression.py`,
    `scripts/test_scripts.py`, `docs/api/visualcore-public-api.txt`, the documents, every run and every commit.
  - Agent A: `Packages/VisualCore/Sources/VisualCoreExperience/ArchivedScenarioBuilder.swift` and
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/ArchivedScenarioBuilderTests.swift`.
  - Agent B: `HarmonicHelix/Scene/HarmonicHelixScenarios.swift`.
  - Agent C: `RippleClockwork/Scene/RippleClockworkScenarios.swift`.
  - Agent D: `PrismSymphony/Scene/PrismSymphonyScenarios.swift`, `PrismSymphony/Scene/PrismSymphonySchemaExample.swift`.
  - Agent E: `PrismSymphony/SceneTests/PrismSymphonyScenarioTests.swift`.
  - Agent F: `PrismSymphony/Experience/PrismSymphonyPresenter.swift`,
    `PrismSymphony/Experience/PrismSymphonyExperience.swift`.
  - Agent G: `PrismSymphony/ExperienceTests/PrismSymphonyPresenterTests.swift`.
  - Agent H: `PrismSymphony/ExperienceTests/PrismSymphonyFaultTests.swift`.
  - Agent I: `scripts/check_package_manifest.py`, `docs/apps/prism-symphony/device-rows.json`,
    `docs/apps/prism-symphony/device-campaign.md` and a handover test-class file.
  - Agent J: `Apps/VisualCore/Tests/Unit/PrismSymphonyCandidateTests.swift`,
    `Apps/VisualCore/Tests/UI/PrismSymphony/PrismSymphonyUITests.swift`.
  - Agents draft in `scratchpad/r03-g03-10/<letter>/` only: no build, no commit, no edit of the repository tree.
- **Seeds and fixtures:** seed 0 for every scenario and test (ps-001 opening, R03-G03-08); the certified witnesses of
  ps-001 … ps-005 from the R03-G03-03 curriculum; the 80 archived seeds of rows R03-G03-S001 … S080 (round3.md lines
  4157 … 4236) verbatim; no clock, no random source. No placeholder level, no open-ended generation run.
- **Tags:** [device] tasks wait for ImplementationLock-100; [owner] items are recorded as BLOCKED_OWNER_ACTION by the
  device campaign, never done here.
- **Paths:** `HarmonicHelix/…`, `RippleClockwork/…` and `PrismSymphony/…` are under `Packages/ExperiencesRound03/`.

## Phase 1: Setup

- [X] T-R03G0310-001 Check the duplicate rule (no Prism Symphony registration, presenter, scenario manifest, package
  manifest or device rows exist) and baseline: `swift build --package-path Packages/ExperiencesRound03` passes;
  run-check `baseline` (spec "Rejecting this feature as a duplicate"). — Verified 2026-12-04: 2026-12-04: baseline exit=0 (.autonomy/migration/checks/R03-G03-10.baseline.json); no Prism registration, presenter, scenario or package manifest or device rows exist (only AppModelTests' synthetic id)

## Phase 2: Foundational — the shared builder and both adoptions (blocks US1 and US2)

- [ ] T-R03G0310-002 [P] Agent A drafts `ArchivedScenarioBuilderTests.swift` (first) and
  `ArchivedScenarioBuilder.swift` per contracts/api.md: the `ArchivedScenarioGame` protocol and
  `ArchivedScenarioBuilder<Game>` holding the manifest assembly, the nine standard scenarios, `full-playthrough`,
  `hero`, the twelve-condition and fault-kind dispatch exactly as research R2 describes; a test-only counter game
  (seed 0, deterministic) asserts 141 scenarios in order, names `acceptance-01` … `acceptance-80` and `fault-01` …
  `fault-50`, nil on another id, nil when a move breaks an invariant, two builds equal (FR-R03G0310-012).
  Acceptance: `swift test --package-path Packages/VisualCore --filter ArchivedScenarioBuilder`.
- [ ] T-R03G0310-003 [P] Agent B drafts the Helix adoption: `HarmonicHelixScenarios` conforms to
  `ArchivedScenarioGame` (its nudge `dial.turn [0, 1]`, the accessibility prelude `settings.clues [1]`, zero tick one
  entry, excess `dial.set [6, 0]` and `dial.set [dials, 0]`, its probes) and forwards `manifest(for:)` and
  `scenarios()` to the builder, every public name kept (FR-R03G0310-012; SC-R03G0310-006). Acceptance: the Helix
  regeneration is byte-identical (T-005).
- [ ] T-R03G0310-004 [P] Agent C drafts the Ripple adoption the same way (prelude also `hint.next`, zero tick
  `dial.turn [0, 0]` and `selector.shift [0, 0]`, excess `dial.set [3, 0]` and `selector.shift [2, 1]`)
  (FR-R03G0310-012; SC-R03G0310-006). Acceptance: the Ripple regeneration is byte-identical (T-005).
- [ ] T-R03G0310-005 Lead installs T-002 … T-004; `swift test --package-path Packages/VisualCore` (run-check
  `shared-host`); `check_public_api.py --update` then check (`api-baseline`); `check_documented_api.py --sources
  Packages/VisualCore/Sources` (`api-documented`); `UPDATE_SCENARIO_MANIFEST=1 swift test --package-path
  Packages/ExperiencesRound03 --filter "HarmonicHelixScenario|RippleClockworkScenario"`, then `git diff --exit-code`
  on both `scenario-manifest.json` files (`manifests-identical`) and the run without the switch
  (`adoption-scenarios`); both package manifests `--write` then `--since <base> --allow <the adopted file>`
  (`helix-package-delta`, `ripple-package-delta`).

## Phase 3: User Story 1 — Prism Symphony opens inside the one app (P1) 🎯 MVP

**Independent test**: a debug build with `-vcCandidates -uitestEntitlement premium` opens Prism Symphony to a
rendered first frame and solves ps-001; without the entitlement it is refused; without `-vcCandidates` it is absent.

- [ ] T-R03G0310-006 [P] [US1] Agent D drafts `PrismSymphonySchemaExample.swift`:
  `PrismSymphonyExperienceCore.schemaOneMigrationExample() -> MigrationExample?`, version 1, the fresh opening's
  R03-G03-07 progress payload in the shape `PrismSymphonySave.migrateOneToTwo` accepts; it restores through
  `migrations` to a core whose digest equals a fresh preparation's (FR-R03G0310-003; research R4). Acceptance: the
  example test in T-012.
- [ ] T-R03G0310-007 [P] [US1] Agent G drafts `PrismSymphonyPresenterTests.swift` (simulator, written first): prepare
  seed 0, activate, draw one frame non-blank with probes `backdrop-top-left` and `backdrop-bottom-left` "dark"; panel
  controls turn and set a prism (digest changes as the core's); the summary names level 1, its voices and their
  hues; tiers 0 … 3 keep the digest; teardown and a memory warning leave zero live GL objects; 12 open/close cycles
  grow memory under 2 MiB (SC-R03G0310-003). Acceptance: T-011.
- [ ] T-R03G0310-008 [P] [US1] Agent H drafts `PrismSymphonyFaultTests.swift`: one test per GL-side fault kind of
  research R3a (context recreation, rapid pause/resume, NaN payload, end-of-level save, tier switch, rotation, motion
  reduction, screen reader focus, corrupt save, shader variant failure, memory warning, double tap during drag,
  camera clipping, two-finger release, lost surface, disk write interruption, restarted process, keyboard focus,
  long procedural scene), named by case ids, seed 0, the digest unchanged and the drawing recovered or a typed
  failure (FR-R03G0310-005). Acceptance: T-011.
- [ ] T-R03G0310-009 [P] [US1] Agent F drafts `PrismSymphonyPresenter.swift` (`ExperiencePresenter`, Core
  `PrismSymphonyExperienceCore`): setup builds `PrismSymphonyLitDrawing` at the core's tier (geometry drawing on a
  program failure, no probes then), draw recompiles only when the snapshot key (level, prism settings, selection,
  tier) changes, teardown releases GPU, `shedCaches`, `describe` (level, voices and hues, outcome), `makeControls`
  (panel with prism turn and set controls, Undo, Redo, Restart, Commit, Hint, level list, guide, Watch; a
  `HostedUIView` of a `SingleViewHost` ("ps.input.host") with `PrismSymphonyInputView`), `pointer`/`cancelPointers`
  through `PrismSymphonyInteraction`, `probes` = `PrismSymphonyFrameProbes.frameProbes` (FR-R03G0310-002, 004).
  Acceptance: T-011.
- [ ] T-R03G0310-010 [P] [US1] Agent F drafts `PrismSymphonyExperience.swift`: `id` (`r03-g03.prism-symphony`),
  public `make(id:storage:reduceMotion:reduceFlashing:) -> any Experience` and the internal test `make` returning
  `ExperienceShell<PrismSymphonyPresenter>`, as `RippleClockworkExperience` (FR-R03G0310-002). Acceptance: T-011.
- [ ] T-R03G0310-011 [US1] Lead adds `VisualCoreExperienceHost` (package VisualCoreRendering, iOS) to the
  `PrismSymphonyExperience` and `PrismSymphonyExperienceTests` targets in `Packages/ExperiencesRound03/Package.swift`
  (`package-deps`), installs T-006 … T-010 and runs the presenter and fault tests on sim-27.2 and sim-26.5;
  run-checks `sim27-presenter`, `sim26-presenter`.
- [ ] T-R03G0310-012 [US1] Lead links and registers the candidate: `project.yml` (products PrismSymphonyCore,
  PrismSymphonyScene, PrismSymphonyExperience), `xcodegen generate`, `ExperienceRegistry.swift` (imports,
  `fileprivate static var prismSymphony`, `candidates = [prismSymphony]` with the schema-1 example, opening seed 0
  and the scenario manifest under DEBUG or VISUALCORE_AUTOMATION), `AppModelTests.swift` (the synthetic candidate id
  moves from `r03-g03.prism-symphony` to `r03-g04.harmonic-archipelago`) (FR-R03G0310-001, 003).
- [ ] T-R03G0310-013 [US1] Lead adds the `Catalog/registrations.json` entry (capabilities, `level-0` … `level-3`, a
  palette from the look table, content {curriculum digest, 100}, manifest path, permissions [], summary ≤ 300
  characters), runs `python3 scripts/build_catalog.py` then `--check` and `CatalogSearchTests`; `available` stays
  false (FR-R03G0310-006).
- [ ] T-R03G0310-014 [P] [US1] Agent J drafts `PrismSymphonyCandidateTests.swift` (not in `all`; in `candidates` with
  a manifest and the schema-1 example; refused `.notEntitled` without the entitlement; available count unchanged
  without `-vcCandidates`) and `PrismSymphonyUITests.swift` (launch `-vcCandidates -uitestEntitlement premium`, open
  Prism Symphony, first frame, solve ps-001 with panel buttons, read the solved text, attach a screenshot)
  (FR-R03G0310-011).
- [ ] T-R03G0310-015 [US1] Lead installs T-014, adds the UI chunk `"m4": ["PrismSymphonyUITests"]` (key checked
  unused) to `release_check.py` and `SERIAL_CHUNKS`, builds the app for testing on sim-27.2 and runs the chunks
  `PrismSymphonyCandidateTests`, `RippleClockworkCandidateTests`, `HarmonicHelixCandidateTests`, `AppModelTests`,
  `CatalogSearchTests`, `PrismSymphonyUITests`; run-checks `app-unit`, `app-ui` (SC-R03G0310-001).

## Phase 4: User Story 2 — The verification runner can run the scenarios (P1)

**Independent test**: `verify_experiences.py --only r03-g03.prism-symphony --dry-run` plans the scenarios with no
content shortfall.

- [ ] T-R03G0310-016 [P] [US2] Agent E drafts `PrismSymphonyScenarioTests.swift` (first): 141 scenarios with unique
  names in order, counts 80 and 50, titles from `PrismSymphonyScenarios.plan`, every entry's control declared, every
  scenario replayed twice to its expected digests and outcome, `completion` and `full-playthrough` `level-solved`,
  `rejection` all refused, manifest < 4 MiB, the committed file equal to a regeneration and rewritten only with
  `UPDATE_SCENARIO_MANIFEST=1`; the schema-1 example of T-006 (SC-R03G0310-002). Acceptance: T-018.
- [ ] T-R03G0310-017 [P] [US2] Agent D drafts `PrismSymphonyScenarios.swift` per contracts/api.md and research
  R3/R3a: `plan` (R03-G03, "ps", the 80 archived seeds), `PrismSymphonyFrameProbes`, the conformance's moves on
  `ScenarioScript<PrismSymphonyExperienceCore>` (witness turns through `PrismSymphonyReplay.turnActions(for:)`, the
  target sets, the rejection set with `fixedPrism` and `indexOutOfRange`, the injections), `manifest(for:)` and
  `scenarios()` through `ArchivedScenarioBuilder` (FR-R03G0310-005). Acceptance: T-018.
- [ ] T-R03G0310-018 [US2] Lead installs T-016 and T-017, generates `PrismSymphony/scenario-manifest.json` with
  `UPDATE_SCENARIO_MANIFEST=1`, reruns without the switch (`host-scenarios`), then the runner's dry run and content
  audit for the id (`runner-plan`, `content-audit`) (US2; SC-R03G0310-002).

## Phase 5: User Story 3 — The package is accounted for by hash (P2)

**Independent test**: the check passes on the tree and fails a changed, a missing and an unlisted file by path.

- [ ] T-R03G0310-019 [P] [US3] Agent I extends `scripts/check_package_manifest.py` with the Prism row of research R5
  (five shader names) and its docstring; handover test class `PrismSymphonyPackageManifestCheckTests` (real tree
  passes; planted changed, missing, unlisted and a pin edit fail by name) (FR-R03G0310-007, 008).
- [ ] T-R03G0310-020 [US3] Lead installs T-019, writes `docs/apps/prism-symphony/package-manifest.json` with
  `--write` after the last source change, adds release-check step `package-manifest-r03-g03` and the regression part
  `package`, inserts the test class; run-check `package-manifest` (SC-R03G0310-004).

## Phase 6: User Story 4 — The device campaign knows what to run (P2)

**Independent test**: `check_device_rows.py --experience r03-g03.prism-symphony` passes with 8 rows.

- [ ] T-R03G0310-021 [P] [US4] Agent I drafts `docs/apps/prism-symphony/device-rows.json` (PS-D1 … PS-D8 of the
  Clarifications, devices DEV1/2/3-R03-G03, 11 device scenarios, status "pending device campaign", the 30-minute
  stress on D3 only, D3 never updated from iPadOS 26.5), `device-campaign.md` and the handover class
  `PrismSymphonyDeviceRowsCheckTests` (FR-R03G0310-009, 010).
- [ ] T-R03G0310-022 [US4] Lead installs T-021, adds release-check step `device-rows-r03-g03`, inserts the test class;
  run-check `device-rows` (SC-R03G0310-005).

## Phase 7: User Story 5 — No device success is claimed (P3)

- [ ] T-R03G0310-023 [US5] Lead confirms DEV1/2/3-R03-G03 pending and no file under `docs/apps/prism-symphony/` or the
  README states a device result (pattern `"result"|measured|passed on (D1|D2|D3|device)`); run-check
  `no-device-claims` (SC-R03G0310-008).
- [ ] T-R03G0310-024 [device] After ImplementationLock-100: run PS-D1 … PS-D8 on D1, D2, D3 in order (the stress
  session on D3 only); every device handling step is [owner] and recorded as BLOCKED_OWNER_ACTION when not done;
  evidence ids DEV1-R03-G03, DEV2-R03-G03, DEV3-R03-G03.

## Phase 8: Polish and cross-cutting

- [ ] T-R03G0310-025 Lead runs `scripts/test_scripts.py` alone and the three regression commands; run-checks
  `script-tests`, `prism-regression`, `ripple-regression`, `helix-regression`.
- [ ] T-R03G0310-026 Lead runs the CI local mirror (`ci-local`, SC-R03G0310-007) and the reference regression in two
  chunks (`reference-1`, `reference-2`).
- [ ] T-R03G0310-027 Lead updates `README.md` (R03-G03 row, date), `Packages/VisualCore/README.md` row,
  `docs/automatedtesting.md` (shared scenario builder lesson); runs `validate_autocreator.py`; run-check `docs`
  (FR-R03G0310-012).
- [ ] T-R03G0310-028 (lead) Converge until nothing is appended; then `python3 scripts/build_catalog.py --check`
  (`catalog`) as the last step before seal and record.

## Dependencies

Phase 1 → Phase 2 (T-005 needs T-002 … T-004) → US1 (T-011 needs T-006 … T-010; T-012 needs T-010 and T-018's
manifest; T-015 needs T-012 … T-014) and US2 (T-018 needs T-005, T-016, T-017) → US3 (T-020 after the last source
change) and US4 (independent of US1) → US5 → Polish → T-028. T-024 waits for ImplementationLock-100.

## Parallel execution

- Wave 1: agents A … D together (four file sets, no overlap); B, C and D write against contracts/api.md.
- Wave 2: agents E … J together after T-005 (six file sets, no overlap).
- On the lead: T-005 first (shared builder), then T-018 while presenter tests run; T-022 while app tests run.

## Implementation strategy

The shared builder and both earlier games' unchanged output come first, so Prism builds on proven shared code. MVP
is US1 (candidate opens in the app); US2 follows from the same registration; US3 and US4 close the packaging; US5
and polish seal the gate. The package manifests are written last, after every source of the gate is final.

## Analysis amendment log (2026-12-04)

- A1 (high, conflict): SC-006 said both earlier games' package manifests stay byte-identical, but adopting the
  builder edits each game's scenario source, so its sha256 in the package manifest changes. SC-006 now requires the
  scenario manifests byte-identical and the package manifests to differ only in the adopted source's hash; T-005's
  `--since … --allow` delta checks prove it.
- A2 (checked, no change): every name the tasks use exists in the committed code: `PrismSymphonyExperienceCore`
  `solvedCode`/`failedCode`, `prepare(seed:)` (every seed opens ps-001), `PrismSymphonySave.migrateOneToTwo`,
  `PrismSymphonyInputView`, `PrismSymphonyInteraction`, `PrismSymphonyGuideView` and `PrismSymphonyLevelListView`
  (typealiases as Ripple's), level ids `ps-001` …, `HarmonicHelixFrameProbes.expectations` and
  `RippleClockworkFrameProbes.probes` (the protocol's `frameProbes` forwards to each), the UI chunk key `m4` unused,
  `r03-g04.harmonic-archipelago` in the catalog for the synthetic candidate.
- A3 (checked, no change): Helix's excess injection reads the level's dial count, so the protocol takes the script
  (`excessInjections(_:)`); Prism's second excess injection also reads the level's prism count.
- A4 (low): the presenter stays per game (R03-G02-10's decision); no presenter lift is planned, and converge checks
  that Prism's presenter copies no game-independent glue that Ripple's also holds.
- Coverage: FR-001 T-012; FR-002 T-009, T-010; FR-003 T-006, T-012; FR-004 T-007, T-009; FR-005 T-008, T-016,
  T-017; FR-006 T-013; FR-007, 008 T-019, T-020; FR-009, 010 T-021, T-022; FR-011 T-014, T-015; FR-012 T-002 …
  T-005, T-027; SC-001 … 008 by T-015, T-018, T-011, T-020, T-022, T-005/T-025, T-026, T-023. 12/12 FR, 8/8 SC.
