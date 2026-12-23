# Tasks: R03-G09-10 — Polar Waveglass: Implementation lock and device-ready production packaging

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md), [checklists/packaging.md](checklists/packaging.md)

**Date**: 2026-12-22

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G09-10 --name <check> -- <command>`, with
  relative paths only in the argv, one argv per check (no shell, no `&&`, no glob; an environment switch goes in as
  `env NAME=1 …`) and a new name for each run (a rerun takes a numbered suffix, `-2`, and the failed run stays on
  record). The check names are plan.md §Compile and test plan's, plus the per-step names this file adds where one
  plan name covers several commands (the D1 … D5 "before" and "after" records). Abbreviations:
  - `PKG` = `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --action test`;
  - `APP` = `python3 scripts/xcodebuild_app.py --scheme VisualCore --runtime 27.2 --kind phone --max-seconds 540`;
  - `R3` = `swift test --package-path Packages/ExperiencesRound03`;
  - `EIGHT` = the filter `HarmonicHelixScenario|RippleClockworkScenario|PrismSymphonyScenario|
    HarmonicArchipelagoScenario|ColorAlchemySpiresScenario|GradientLocksmithScenario|BesselFountainScenario|
    PhasePrismScenario` (one string, no space);
  - `EIGHT-M` = the eight paths `Packages/ExperiencesRound03/<Game>/scenario-manifest.json` for HarmonicHelix,
    RippleClockwork, PrismSymphony, HarmonicArchipelago, ColorAlchemySpires, GradientLocksmith, BesselFountain and
    PhasePrism, written out in the argv;
  - `PPP` = `PhasePrismExperienceTests/PhasePrismPresenterTests PhasePrismExperienceTests/PhasePrismFaultTests`;
  - `CAND8` = `VisualCoreTests/<Game>CandidateTests` for the eight games above (56 tests, 7 each);
  - `UI-A` = `VisualCoreUITests/HarmonicHelixUITests VisualCoreUITests/RippleClockworkUITests
    VisualCoreUITests/PrismSymphonyUITests VisualCoreUITests/HarmonicArchipelagoUITests` (chunks `k4`, `l4`, `m4`,
    `n4`); `UI-B` = the same for ColorAlchemySpires, GradientLocksmith, BesselFountain, PhasePrism (`n5` … `n8`);
  - `APP16` = the sixteen paths `Apps/VisualCore/Tests/Unit/<Game>CandidateTests.swift` and
    `Apps/VisualCore/Tests/UI/<Game>/<Game>UITests.swift` of the eight games, written out in the argv.
- **Commits:** commit after each task with explicit paths and no trailers (never `git commit -a`, never a tick that
  commits the whole tree; `git status --short` read first); pushes at gate boundaries or about every 30 minutes, each
  after `python3 scripts/prepush_scan.py` passes; the API baseline goes in the same push as D1 … D3; a packaged
  file's edit goes in the same commit as its package manifest `--write`; `gh run list` between steps, never a watch
  on a queued run, never a stop to wait for CI.
- **Order:** tests before the code they prove; agents draft both against contracts/api.md in parallel. D1 … D3 and
  Phase Prism's adoption are installed, proven and committed before any Polar Waveglass file is installed; D4 and
  D5 with the eight adoptions are proven before Polar's candidate and UI tests are installed (Phase 2 before
  Phase 3). The Polar scenario manifest is generated only after the eight earlier manifests are proven
  byte-identical (T-014). The package manifests are written after the last source change of their game.
- **Ownership (one writer per file; shared files lead-only; plan.md §Source code, file ownership and agents):**
  - Lead (A): `Packages/ExperiencesRound03/Package.swift`, `project.yml`,
    `Apps/VisualCore/App/ExperienceRegistry.swift`,
    `Apps/VisualCore/Tests/Unit/AppModelTests.swift`, `Catalog/registrations.json`, `Catalog/experiences.json`
    (through `build_catalog.py`), the fixture copies under
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/Fixtures/Catalog/`,
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift`, every generated
    `scenario-manifest.json` and `docs/apps/*/package-manifest.json`, `scripts/check_package_manifest.py`,
    `scripts/release_check.py`, `scripts/polar_waveglass_regression.py`, `scripts/test_scripts.py`,
    `docs/api/visualcore-public-api.txt`, `README.md`, `Packages/VisualCore/README.md`, `docs/automatedtesting.md`,
    this file, the ledger, every build, run, tick and commit, and every Spec Kit skill.
  - Agent B (D1): `Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Open.swift`,
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/ScenarioScriptOpenTests.swift` (both new); wave 2
    `PhasePrism/Scene/PhasePrismScenarios.swift` (D1 adoption).
  - Agent C (D2, D3): `Packages/VisualCore/Sources/VisualCoreTestSupport/ArchivedScenarioChecks+Open.swift`,
    `Packages/VisualCore/Tests/VisualCoreTestSupportTests/ArchivedScenarioChecksOpenTests.swift` (both new); wave 2
    `PhasePrism/SceneTests/PhasePrismScenarioTests.swift` (D2, D3 adoption).
  - Agent D: `PolarWaveglass/Scene/PolarWaveglassScenarios.swift`, `PolarWaveglassSchemaExample.swift`,
    `PolarWaveglassExperienceCore+QualityTier.swift` (new, wave 1); `PolarWaveglass/Experience/
    PolarWaveglassPresenter.swift`, `PolarWaveglassExperience.swift` (new, wave 2).
  - Agent E: `PolarWaveglass/SceneTests/PolarWaveglassScenarioTests.swift` (new, wave 1);
    `PolarWaveglass/ExperienceTests/PolarWaveglassPresenterTests.swift` (with the suite
    `PolarWaveglassPresenterMemoryTests`), `PolarWaveglassShellTest.swift` (new, wave 3).
  - Agent F: `docs/apps/polar-waveglass/device-rows.json`, `device-campaign.md` (new, wave 1);
    `PolarWaveglass/ExperienceTests/PolarWaveglassFaultTests.swift` (new, wave 3).
  - Agent G (D4): `Apps/VisualCore/Tests/Unit/CandidateRegistrationChecks.swift`,
    `PolarWaveglassCandidateTests.swift` (new, wave 1); the eight `<Game>CandidateTests.swift` (wave 2).
  - Agent H (D5): `Apps/VisualCore/Tests/UI/PuzzlePanelUI.swift`,
    `Apps/VisualCore/Tests/UI/PolarWaveglass/PolarWaveglassUITests.swift` (new, wave 1); the eight
    `<Game>/<Game>UITests.swift` (wave 2).
  - Agents draft whole files in `scratchpad/g0910/<letter>/` only: no build, no test, no commit, no edit of the
    repository tree, no fold of an extension into an existing shared file. Snippets for lead-owned files (a script
    test class, a registry block) are handed over as separate files. At most ten agents at once (seven here). The
    lead installs every draft, scans it for e-mail-like strings, UUIDs and absolute paths, and retests it before a
    task is ticked (an agent's report is not evidence).
- **Fixtures and seeds:** seed 0 for every scenario and test (pw-001 opening, R03-G09-08); the curriculum
  `PolarWaveglass/Core/Resources/PolarWaveglassCurriculum.json` (digest
  `c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b`) and its certified witnesses (pw-001's is
  `lens0.twist −1` twice, budget 6; pw-002 `lens0.amplitude +1` twice; pw-003 … pw-005 one move); the 80 archived
  seeds of rows R03-G09-S001 … S080 (round3.md lines 10547 … 10626) and the cases F001 … F050 (lines 10631 … 10680)
  verbatim; shared-kit tests use literal inputs and test-only games (D2, D3: the internal `CounterGame` of
  `ArchivedScenarioChecksTests.swift` over literal manifests; D1: a private counter core in
  `ScenarioScriptOpenTests.swift` whose non-solving commit is accepted and left open). No clock, no random source,
  no open-ended generation, no soak run.
- **Earlier games' bytes:** the eight earlier scenario manifests stay byte-identical; Phase Prism changes only
  `Scene/PhasePrismScenarios.swift` and `SceneTests/PhasePrismScenarioTests.swift`, and its package manifest only
  those two hashes; the other seven games change no package file; the sixteen app test files keep every test method
  name and the app runs keep their counts (56 candidate tests, 8 UI tests); no Core, Save, shader, golden, still or
  pin file of any game changes.
- **Carried lessons (R03-G08-10, R03-G09-09, docs/automatedtesting.md):**
  - Adopters' "before" runs are taken on the unchanged tree (T-002 … T-004); a sealed log is no baseline.
  - `#expect` and `Issue.record` take a `Comment`: build the text in a local `let` (or one interpolated literal)
    first; a `"a" + "b"` concatenation fails only the simulator build (the host skips `#if os(iOS)` files).
  - Plain `catch` on typed throws (CI compiler crash); loops, not nested closure literals, in test data (CI
    type-check); no mutating calls inside `#expect`.
  - The script tests take about 546 s for 1,350 tests against the 600 s run-check limit: run them alone (no
    run-check, tick or other writer of `.autonomy/migration`, no agent `swift test`); split by `-k` into three parts
    if they near it (T-041; 325 of the tests come from `scripts/tests/test_*.py` under `tool_tests_*` module names
    and match no `__main__.` pattern).
  - Run-check names are unique per attempt; read `exit=` before any tick; never chain a tick after a run-check.
  - Long runs go in their own call with `run_in_background`, never a trailing `&`; no source edit while a chain
    compiles the working tree; verify-style runs never overlap; check `pgrep -fl xcodebuild` before a run.
  - `xcodegen generate` after every new app file (D4, D5, the Polar UI folder); a new UI test file ran 0 tests
    without it; read the build-for-testing step's status before any app-ui error.
  - A new candidate needs `scripts/test_scripts.py`'s linked-products list in the commit that edits `project.yml`
    (T-030) and the `RealCatalogTests` registrations list in the commit that edits `Catalog/registrations.json`
    (T-031); nothing is pushed between T-030 and T-031; the synthetic candidate of `AppModelTests` moves to the
    next unbuilt id; the opening-seed set waits for X-R03-G09.
  - A registration capability is at most 40 characters; the summary at most 300 (CatalogSearchTests in
    `real-catalog`); `build_catalog.py --check` is the last closing check.
  - The package-manifest row tests pass only after `--write` has created the stored manifest: write, then test.
  - Test kits in a library target stay under `#if DEBUG || VISUALCORE_AUTOMATION`; tracking-symbol and denylist
    strings stay in test targets; no type named after the reference engine's denylist.
  - A presenter declares `probes(_:)` (the X gate's run fails "no probe declared"); a snapshot schema above 1 needs
    its schema-1 example registered.
  - UI chunk keys are unique: `n9` is unused (`grep -n '"n9"' scripts/release_check.py` empty before T-034); panels
    are driven by buttons, never a segmented picker or a timed drag.
  - Polar's play refuses a tick at or below its last (`staleTick`): the presenter test kit uses C6 `actionGap: 1`,
    as Phase Prism's does.
  - No e-mail-shaped literal, no real UUID (synthetic `00000000-0000-4000-8000-…` only), no absolute
    home-directory path in any outgoing commit or run-check argv; scan each agent file before commit.
- **Tags:** [P] parallel (different files, no dependency); [US#] user story; [device] waits for
  ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`); [owner] is recorded as
  BLOCKED_OWNER_ACTION by the device campaign, never done here.
- **Paths:** `PolarWaveglass/…`, `PhasePrism/…` and the other game folders are under `Packages/ExperiencesRound03/`.
- **GL suites:** every new `ExperienceTests` file is wrapped in `#if os(iOS)` and declares
  `@Suite(.serialized) @MainActor`, as the existing Polar Waveglass suites do.
- **Lift labels:** D1 … D5 are research.md R2's lifts; the devices are always written "device D1", "device D2",
  "device D3" or by their gate ids (DEV1-R03-G09 …).
- **Task fields:** each task names its file, expected behaviour, falsifiable assertion, fixture or seed, run-check
  name, agent and prerequisites (`Needs:`).

## Phase 1: Setup and baselines on the unchanged tree

- [X] T-R03G0910-001 (lead) Duplicate rule (spec "Rejecting this feature as a duplicate"): `git grep -n
  polar-waveglass -- Catalog/registrations.json Apps/VisualCore/App project.yml` finds nothing and
  `ExperienceRegistry.candidates` is `[]`. `--name duplicate-check` (`test ! -e
  Packages/ExperiencesRound03/PolarWaveglass/Experience/PolarWaveglassPresenter.swift -a ! -e
  Packages/ExperiencesRound03/PolarWaveglass/scenario-manifest.json -a ! -e
  docs/apps/polar-waveglass/package-manifest.json -a ! -e docs/apps/polar-waveglass/device-rows.json`) exit 0.
  Reuse check: no `failOpenOnFirstUnsolvedPair`, `openFailureRows`, `injectionResults`,
  `CandidateRegistrationChecks` or `PuzzlePanelUI` declaration exists (`git grep`), and every shared piece the
  contract names (C1 … C6, B1 … B3, S1 … S7, Q1 … Q8, `BackdropFrameProbes`, `SchemaOneExampling`,
  `QualityTierReading`) is declared with its contract signature; `--name api-before` (`python3
  scripts/check_public_api.py`) exit 0. Assert: the greps for the five new names are empty (on any hit stop and
  write the audit of the existing pieces instead); `python3 scripts/migration_ledger.py status` shows R03-G09-09
  recorded pass. Fixture: none. Needs: nothing. — Verified 2026-12-22: duplicate-check and api-before exit_code 0; git grep of polar-waveglass in registrations, app and project.yml empty; the five lift names undeclared; candidates []; R03-G09-09 recorded pass
- [X] T-R03G0910-002 (lead) Host baseline and the D1 reference: `--name baseline` (the host build, `swift build
  --build-tests --package-path Packages/ExperiencesRound03`) exit 0; `--name scenarios-before` (`R3 --filter EIGHT`,
  no write switch) exit 0 with the eight scenario suites passing and their test names listed in the log;
  `--name pp-manifest-before` (`shasum -a 256 Packages/ExperiencesRound03/PhasePrism/scenario-manifest.json`) exit 0,
  its digest kept as D1's byte-identity reference. Assert: `git status --short` is empty after the runs (no manifest
  rewritten). Do not rerun on an unchanged commit. Fixture: the committed manifests. Needs: T-001. — Verified 2026-12-22: baseline, scenarios-before (eight scenario suites passed), pp-manifest-before exit_code 0; git status showed no manifest change
- [X] T-R03G0910-003 (lead) D2 and D3 reference and Phase Prism's probes, while agents draft: `--name
  pp-scenario-texts-before` (`grep -n -E '@Test|#expect|Issue\.record'
  Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismScenarioTests.swift`) exit 0, its output kept;
  in parallel `--name adopters-before-sim27` (`PKG --destination sim-27.2 --result-name g0910-adopters-before-sim27
  --only-testing PPP`) and `--name adopters-before-sim26` (`sim-26.5`, `g0910-adopters-before-sim26`) exit 0.
  Assert: the sorted `PROBE` lines and the test counts of each runtime are kept as T-013's references; `git status
  --short` empty. Fixture: seed 0, pp-001. Needs: T-001. — Verified 2026-12-22: pp-scenario-texts-before, adopters-before-sim27 and adopters-before-sim26 exit_code 0, 29 tests and 4 PROBE lines on each runtime; git status clean
- [X] T-R03G0910-004 (lead) D4 and D5 reference (test names and counts before), after T-003's simulator runs end
  (one app lane; `pgrep -fl xcodebuild` empty): `--name app-tests-before` (`grep -o
  -E 'func test[A-Za-z0-9_]+' APP16`) exit 0 with 64 lines (7 per candidate file, 1 per UI file); `--name
  xcodegen-before` (`xcodegen generate`, the gitignored project rebuilt from HEAD) exit 0; `--name
  app-build-for-testing-before` (`APP --action build-for-testing --log-name pw-app-build-before`) exit 0; `--name
  app-unit-adopters-before` (`APP --action test-without-building --only-testing CAND8 --log-name
  pw-app-unit-before`) exit 0 with 56 tests; `--name app-ui-adopters-before-a` (`--only-testing UI-A --log-name
  pw-app-ui-before-a`) and `--name app-ui-adopters-before-b` (`UI-B`, `pw-app-ui-before-b`) exit 0 with 4 tests each
  (one run-check per chunk key, `app-ui-adopters-before-<key>`, if a half nears 540 s). Assert: the listing and the
  three counts are kept as T-019's references. Fixture: the integrated eight at their opening levels. Needs: T-001. — Verified 2026-12-22: app-tests-before 64 lines, xcodegen-before exit 0; app-build-for-testing-before and -2 exit 1 (Fractal Explorer BookmarksView.row type-check timeout, also at load 2; their unit/UI runs reused stale products and are not evidence); row split into parts, app-build-for-testing-before-3 exit 0; app-unit-adopters-before-3 exit 0 with 56 tests, app-ui-adopters-before-a-3 and -b-3 exit 0 with 4 tests each

## Phase 2: Foundational — lifts D1 … D5 and their adoptions (blocks every Polar Waveglass install)

**Purpose**: research R2. Polar's scenarios use D1, its scenario tests D2 and D3, its candidate test D4, its UI test
D5; Phase Prism adopts D1 … D3, the eight earlier games D4 and D5.

- [X] T-R03G0910-005 [P] (agent B) `ScenarioScriptOpenTests.swift` (new; write first), Swift Testing on a private
  test counter core whose non-solving `play.commit` is accepted, leaves `outcome == nil` and an open failed-commit
  state, and whose move past the budget is refused with a literal code: `failOpenOnFirstUnsolvedPair` played next
  to a verbatim copy of Phase Prism's former `fail()` (lines 485–505, written in the test) gives equal entries,
  steps, cores and digests for a pair list where the first pair qualifies and one where only the second does; each
  failing path marks the script broken and `manifest(for:)` nil: not at start, start solved, no qualifying pair
  (nothing sent), a refused alternation, a commit that ends the level, a commit not left open, a final refusal
  with another code. Never expects `level-failed`. Fails if a step count, an entry or the order differs from the
  copy. Fixture: literals, seed 0. Check: `shared-host` (T-009). Needs: T-001. — Verified 2026-12-22: installed from agent drafts; shared-host-2 exit 0 (ScenarioScriptOpenTests and ArchivedScenarioChecksOpenTests passed; the D1 test core now records the engine's full rule codes, ActionRejection.rule(code:).code, as Phase Prism's budget code is)
- [X] T-R03G0910-006 [P] (agent B) `ScenarioScript+Open.swift` (new): `extension ScenarioScript` with `public
  mutating func failOpenOnFirstUnsolvedPair` exactly as contracts/api.md D1 (C5 `firstUnsolvedPair` pick, S2
  `sendAlternating(…, count: remaining, firstSteps: 1)`, `play.commit` 1 step later accepted with `leftOpen(core)`
  and no outcome, the pair's move 1 step later refused with exactly `exhaustedCode`); header naming R03-G09-10
  T-R03G0910-006 (agent B), research R2 and the replaced range (PP Scenarios 485–505); `///` with cost and
  determinism; under `DEBUG || VISUALCORE_AUTOMATION` as `ScenarioScript+Pairs.swift`. Expected: T-005 passes.
  Check: `shared-host` (T-009). Needs: T-001. — Verified 2026-12-22: installed from agent drafts; shared-host-2 exit 0 (ScenarioScriptOpenTests and ArchivedScenarioChecksOpenTests passed; the D1 test core now records the engine's full rule codes, ActionRejection.rule(code:).code, as Phase Prism's budget code is)
- [X] T-R03G0910-007 [P] (agent C) `ArchivedScenarioChecksOpenTests.swift` (new; write first) on
  `ArchivedScenarioChecks<CounterGame>` with literal manifests built in loops: `openFailureRows` passes seven
  open Failure rows as `(7, [])`, and each of PP's texts appears exactly once when planted ("<name> missing",
  "<name> outcome <o>, expected none", "<name> expects level-failed", "<name> commit refused: <r>", "<name> has no
  commit", "<name> has no action", "<name> ends on <c>, not a dial move", "<name> last move <r>, expected <code>",
  "<name> refused move follows <c>, not play.commit"); `injectionResults` with counts `[zero tick 1, NaN 1,
  negative 1, excess 2]` passes 8 cases as `(8, [])` and reports "<name> missing", "<name> has <n> actions, expected
  at least <k>", "<name> injection <i>: <control> <values>", "<name> injection <i> <result>, expected <code>" and
  "<name> declares an outcome after its injections" exactly when planted. Fails if a missing scenario passes, a
  text changes by one byte or a problem is reported twice. Fixture: literals. Check: `shared-host` (T-009).
  Needs: T-001. — Verified 2026-12-22: installed from agent drafts; shared-host-2 exit 0 (ScenarioScriptOpenTests and ArchivedScenarioChecksOpenTests passed; the D1 test core now records the engine's full rule codes, ActionRejection.rule(code:).code, as Phase Prism's budget code is)
- [X] T-R03G0910-008 [P] (agent C) `ArchivedScenarioChecks+Open.swift` (new): `extension ArchivedScenarioChecks`
  with `openFailureRows(_:condition:moveControls:exhaustedCode:)` (default condition "Failure") and
  `injectionResults(_:counts:judge:)` exactly as contracts/api.md D2/D3, PP's issue texts word for word; header
  naming T-R03G0910-008 (agent C) and PP ScenarioTests 213–262 and 265–328; `///` with cost and determinism;
  guarded `DEBUG || VISUALCORE_AUTOMATION` as its neighbours. Expected: T-007 passes. Check: `shared-host` (T-009).
  Needs: T-001. — Verified 2026-12-22: installed from agent drafts; shared-host-2 exit 0 (ScenarioScriptOpenTests and ArchivedScenarioChecksOpenTests passed; the D1 test core now records the engine's full rule codes, ActionRejection.rule(code:).code, as Phase Prism's budget code is)
- [X] T-R03G0910-009 (lead) Install T-005 … T-008. `--name shared-host` (`swift test --package-path
  Packages/VisualCore --filter
  'ScenarioScriptOpen|ArchivedScenarioChecksOpen|ArchivedScenarioChecks|ScenarioScriptOrder|ScenarioScriptPairs'`)
  exit 0 with `ScenarioScriptOpenTests` and `ArchivedScenarioChecksOpenTests` listed among the passed and the
  existing suites unchanged in count. Needs: T-005 … T-008. — Verified 2026-12-22: shared-host-2 exit 0, 47 XCTest and 41 Swift Testing tests passed, both new suites listed; shared-host (exit 1) failed on the test core's short rule codes, fixed in the test
- [X] T-R03G0910-010 (lead) API and docs of D1 … D3: `python3 scripts/check_public_api.py --update`, then `--name
  api-baseline` (`python3 scripts/check_public_api.py`) exit 0 with only the D1 … D3 lines added to
  `docs/api/visualcore-public-api.txt` (`git diff` adds lines only); `--name api-documented` (`python3
  scripts/check_documented_api.py --sources Packages/VisualCore/Sources`) exit 0; `--name vc-host` (`swift test
  --package-path Packages/VisualCore`) exit 0 in its own call. Commit the baseline with the lifts. Needs: T-009. — Verified 2026-12-22: check_public_api --update added 3 lines only (D1, D2, D3); api-baseline, api-documented and vc-host (full VisualCore package, every Swift Testing and XCTest run passed) exit 0
- [X] T-R03G0910-011 [P] (agent B) Phase Prism adopts D1: in `PhasePrism/Scene/PhasePrismScenarios.swift` the body
  of `fail()` (485–505) becomes one `failOpenOnFirstUnsolvedPair` call with PP's pairs, `solvesAfter`, `command`,
  remaining count, `leftOpen` (`PrismPlayState.outcome` is `.failedCommit`) and
  `PhasePrismScenarios.budgetExhaustedCode`; the pair choice and the code stay game code. Assert (lead reads the
  diff): no other declaration changes; no Core, Save, shader or golden file changes. Fixture: the committed PP
  manifest (T-002's digest). Check: T-013. Needs: T-006 (signature; drafted against the contract). — Verified 2026-12-22: fail() body is one failOpenOnFirstUnsolvedPair call (diff read: header lines 112-113, the doc comment and the body only); proved by T-013
- [X] T-R03G0910-012 [P] (agent C) Phase Prism adopts D2 and D3: in `PhasePrismScenarioTests.swift`
  `theFailureRowsEndOpenWithTheBudgetSpent` (213–262) calls `openFailureRows(manifest, moveControls:
  ["prism.phase", "prism.harmonic"], exhaustedCode: "action.rule.r03-g08.budgetExhausted")` and keeps the pp-001
  end-move check and `#expect(rows == 7, …)`; `theInjectionsAreRefusedWithTheirCodes` (265–328) calls
  `injectionResults(manifest, counts: ["invalid zero tick": 1, "NaN input payload": 1, "negative parameter": 1,
  "excess object count": 3], judge:)` with PP's shapes and
  codes and keeps `#expect(cases == 8, …)`. Assert: every `@Test` name unchanged; every issue text byte-equal,
  either in the file or in D2/D3 (T-013 compares). Check: T-013. Needs: T-008. — Verified 2026-12-22: both tests call openFailureRows/injectionResults; pp-scenario-texts-after exit 0 (14 @Test names and 13 issue templates all kept)
- [X] T-R03G0910-013 (lead) Install T-011 and T-012 alone. `--name adopt-phase-prism-host` (`R3 --filter
  PhasePrism`) exit 0; `--name adopt-phase-prism-manifest-write` (`env UPDATE_SCENARIO_MANIFEST=1 R3 --filter
  PhasePrismScenario`) exit 0, then `--name adopt-phase-prism-manifest` (`git diff --exit-code --
  Packages/ExperiencesRound03/PhasePrism/scenario-manifest.json`) exit 0, then `--name pp-manifest-after` (T-002's
  `shasum`) exit 0 with the digest of `pp-manifest-before`; `--name pp-scenario-texts-after` (T-003's grep over the
  test file and
  `ArchivedScenarioChecks+Open.swift`) with every `@Test` name of the before output present and every issue-text
  template equal (string literals with each `\(…)` replaced by `<>`, compared as sets; T-007's tests pin each text
  by literal); in
  parallel `--name adopt-phase-prism-sim27` (`PKG --destination sim-27.2 --result-name g0910-adopt-pp-sim27
  --only-testing PPP`) and `--name adopt-phase-prism-sim26` (`sim-26.5`, `g0910-adopt-pp-sim26`) exit 0 with test
  counts and sorted `PROBE` lines equal to T-003's; `--name adopt-phase-prism-package-delta` (`python3
  scripts/check_package_manifest.py --experience r03-g08.phase-prism --since HEAD --allow` the two files) exit 0;
  `--name adopt-phase-prism-package-write` (`--write`), then `--name adopt-phase-prism-package` (the check) exit 0.
  Assert: 0 bytes differ in the PP manifest; the package manifest diff changes only the two files' sha256
  (curriculum digest, 20 pins and scenario-manifest hash unchanged). Commit the two files with the manifest.
  Needs: T-002, T-003, T-010, T-011, T-012. — Verified 2026-12-22: adopt-phase-prism-host exit 0; manifest-write and adopt-phase-prism-manifest (git diff) exit 0; pp-manifest-after sha256 51850a7c... equal to before; pp-scenario-texts-after exit 0; adopt-phase-prism-sim27/sim26 exit 0, 29 tests and 4 sorted PROBE lines equal to T-003's; package-delta (2 allowed, pins unchanged), package-write and package exit 0, two sha256 changed
- [X] T-R03G0910-014 (lead) All eight earlier manifests: `--name earlier-manifests-write` (`env
  UPDATE_SCENARIO_MANIFEST=1 R3 --filter EIGHT`) exit 0, then `--name earlier-manifests` (`git diff --exit-code --
  EIGHT-M`) exit 0. Assert: 0 bytes differ (SC-R03G0910-006). Needs: T-013. — Verified 2026-12-22: earlier-manifests-write and earlier-manifests (git diff --exit-code on the eight) exit 0, 0 bytes differ
- [X] T-R03G0910-015 [P] (agent G) `Apps/VisualCore/Tests/Unit/CandidateRegistrationChecks.swift` (new, D4):
  `@MainActor enum CandidateRegistrationChecks` with `State`, `Subject` and the five checks of contracts/api.md
  (registration, scenario manifest under `#if DEBUG`, catalog with and without `-vcCandidates`, refusal without
  the entitlement, opening with it), each through `XCTAssert…` with the eight files' messages word for word and
  `.candidate` / `.integrated` branches where the files differ; messages built as `String` before the assert;
  header naming T-R03G0910-015 (agent G) and research R2 D4. Expected: T-016's adopters pass unchanged. Check:
  T-019. Needs: T-004. — Verified 2026-12-22: installed (agent G); app-build-for-testing-d45 exit 0; app-unit-adopters exit 0 with 56 tests (names unchanged: app-tests-after equals app-tests-before)
- [X] T-R03G0910-016 [P] (agent G) The eight `Apps/VisualCore/Tests/Unit/<Game>CandidateTests.swift` adopt D4
  (`.integrated`): each of the 7 test methods keeps its name and becomes one call on the game's `Subject` (id,
  display name, X gate code, action ids, schema, opening level, 141 scenarios, schema-1 example, and the fresh
  digest only where the file checks it today: Phase Prism; nil for the other seven; the catalog-flags check stays
  off for Harmonic Helix, which has none). Assert (lead reads the diff): every assertion and message of the eight
  files is kept, none added or dropped; `grep -o -E 'func test[A-Za-z0-9_]+'` over the eight files is unchanged;
  no other app file changes.
  Check: T-019. Needs: T-015 (types; drafted against the contract). — Verified 2026-12-22: installed (agent G); app-build-for-testing-d45 exit 0; app-unit-adopters exit 0 with 56 tests (names unchanged: app-tests-after equals app-tests-before)
- [X] T-R03G0910-017 [P] (agent H) `Apps/VisualCore/Tests/UI/PuzzlePanelUI.swift` (new, D5): `enum PuzzlePanelUI`
  with `Panel` (prefix, tile id, status and message names) and the helper block of research R2 (`open`,
  `waitForFirstFrame`, `controlsList`, `reveal`, `button`, `commit`, `summary`, `statusText`, `messageText`,
  `guideText`, `solvedShown`, `wait`, `attachScreenshot`) with the eight files' waits and failure texts unchanged;
  buttons only, never a segmented picker or a timed drag; header naming T-R03G0910-017 (agent H). Expected: T-018's
  adopters pass unchanged. Check: T-019. Needs: T-004. — Verified 2026-12-22: installed (agent H); app-ui-adopters-a-2 and app-ui-adopters-b exit 0 with 4 tests each (names unchanged: app-tests-after equals app-tests-before)
- [X] T-R03G0910-018 [P] (agent H) The eight `Apps/VisualCore/Tests/UI/<Game>/<Game>UITests.swift` adopt D5: each
  keeps its one test method, its name and its press plan; the helper block becomes calls on its `Panel`. Assert:
  the method names are unchanged (T-019's listing); every panel button identifier literal is unchanged (the lead
  compares the quoted `<prefix>.` literals of each file before and after). Check: T-019. Needs: T-017. — Verified 2026-12-22: installed (agent H); app-ui-adopters-a-2 and app-ui-adopters-b exit 0 with 4 tests each (names unchanged: app-tests-after equals app-tests-before)
- [X] T-R03G0910-019 (lead) Install T-015 … T-018; `--name xcodegen-d45` (`xcodegen generate`) exit 0 (two new app
  test files); `--name app-build-for-testing-d45` (`APP --action build-for-testing --log-name pw-app-build-d45`)
  exit 0, its status read first; `--name app-unit-adopters` (`APP --action test-without-building --only-testing
  CAND8 --log-name pw-app-unit-d45`) exit 0 with 56 tests; `--name app-ui-adopters-a` (`UI-A`, `pw-app-ui-d45-a`)
  and `--name app-ui-adopters-b` (`UI-B`, `pw-app-ui-d45-b`) exit 0 with 4 tests each (one run-check per chunk
  key, `app-ui-adopters-<key>`, if a half nears 540 s); `--name app-tests-after`
  (T-004's grep) exit 0. Assert: the listing equals `app-tests-before` byte for byte and every count equals T-004's
  (SC-R03G0910-006). Needs: T-015 … T-018. — Verified 2026-12-22: xcodegen-d45 and app-build-for-testing-d45 exit 0 (status read first); app-unit-adopters exit 0, 56 tests; app-ui-adopters-b exit 0, 4 tests; app-ui-adopters-a exit 1 (SimRenderServer, CoreSimulator's host render service, segfaulted 5 s into Ripple Clockwork's test; runner restarted with 0 tests), rerun app-ui-adopters-a-2 exit 0, 4 tests; app-tests-after listing equal to app-tests-before (only the log's start time differs)

**Checkpoint**: D1 … D5 shared, D1 … D3 documented and baselined; Phase Prism adopted with an identical manifest,
names, texts and probes on both runtimes; the eight manifests identical; the eight games' app tests unchanged in
names and counts. Polar Waveglass's files may now be installed.

## Phase 3: User Stories 1 and 2 — Polar Waveglass opens in the one app and its scenarios run (P1) 🎯 MVP

**Independent test (US1)**: a debug build with `-vcCandidates -uitestEntitlement premium` opens Polar Waveglass to a
rendered first frame of pw-001 and solves it with its witness; without the entitlement it is refused; without
`-vcCandidates` it is absent and the available count is unchanged.
**Independent test (US2)**: `verify_experiences.py --only r03-g09.polar-waveglass --dry-run` plans the scenarios
with no content shortfall; the host suite replays all 141 twice.

- [X] T-R03G0910-020 [P] [US1] (agent D) `PolarWaveglass/Scene/PolarWaveglassSchemaExample.swift`: `extension
  PolarWaveglassExperienceCore: SchemaOneExampling` with `exampleExperienceID` "r03-g09.polar-waveglass",
  `schemaOneExampleSeed` 0 and `schemaOnePayload` `PolarProgress.fresh.encoded()` (accepted by
  `PolarWaveglassSave.migrateOneToTwo`); `PolarWaveglass/Scene/PolarWaveglassExperienceCore+QualityTier.swift`
  (`extension PolarWaveglassExperienceCore: QualityTierReading {}`), empty, no member, no digest or text change; no
  tutorial file (FR-R03G0910-002, 003; research R4, R10). Assert: the example restores to pw-001 at its start
  (0 moves, tick `null`, open) with a digest equal to a fresh preparation's at seed 0 (proved in T-022). Check:
  `package-deps` (T-026), `host-scenarios` (T-027). Needs: T-001. — Verified 2026-12-22: installed (agent D); package-deps-2 and package-deps-ios-2 exit 0; host-scenarios exit 0 incl. the schema-1 example restoring to the fresh digest
- [X] T-R03G0910-021 [P] [US2] (agent D) `PolarWaveglass/Scene/PolarWaveglassScenarios.swift` per contracts/api.md
  and research R3/R3a: `PolarWaveglassFrameProbes` (the shared `BackdropFrameProbes` pair, top left and bottom left,
  class "dark"); `plan` (`ArchivedScenarioPlan(gameCode: "R03-G09", levelPrefix: "pw", seeds:)`, the 80 seeds
  verbatim); `command` (`polar.<dial> [lens, d]`), `inverse` (−d); nudge f and nudge back f⁻¹; win via S1
  `playWitness` with gap `max(gap, 1)`; the iOS analog through C4 `stablySorted` by `[lens, dial index]` (petals 0,
  amplitude 1, twist 2) and B3 `orderedIfLegal`; sweep via B2 `sweepFirstPair`; Failure through D1 over (f, f⁻¹),
  (f⁻¹, f) with `leftOpen` = play outcome `.failedCommit` and `budgetExhaustedCode` "r03-g09.budgetExhausted"
  (never `failOnFirstUnsolvedPair` or `spendAndFail`); the rejection list of R3a on pw-001 (`fixedDial` by
  `polar.petals [0, 1]` and `polar.amplitude [0, 1]`, `badDirection`, `unknownControl`, `not-whole`, value
  counts, ranges, `nothingToUndo`, `nothingToRedo`, `locked`, `no-solution`); the injections `[l, 2]`, `[l, 0.5]`,
  `[−1, 1]`, `[4, 1]`, `[n, 1]` on f's dial; no idle step before the play refusals (opening tick `nil`). Installed
  by T-026 (the presenter reads `PolarWaveglassFrameProbes`). Assert: no clock or random source; every expectation
  reached by play. Check: T-026, T-027. Needs: T-006 (D1 signature). — Verified 2026-12-22: installed (agent D), Move alias made public for the public command/inverse (package-deps exit 1, fixed; contract amended); host-scenarios exit 0, 141 scenarios
- [X] T-R03G0910-022 [P] [US2] (agent E) `PolarWaveglass/SceneTests/PolarWaveglassScenarioTests.swift` on
  `ArchivedScenarioChecks` (write first): 141 scenarios with unique names in order (9 standard,
  `full-playthrough`, `hero`, `acceptance-01` … `-80`, `fault-01` … `-50`); titles from
  `PolarWaveglassScenarios.plan`; every entry's control among the 14 declared; every scenario replayed twice from
  seed 0 to its expected digests and outcome; `completion`, `full-playthrough` and the six iOS compatibility rows
  `level-solved` through C1 (`moveControls` the three dial controls, noun "move", `commitLast: true`,
  `#expect(rows == 6)`); the seven Failure rows through D2 (`exhaustedCode`
  "action.rule.r03-g09.budgetExhausted", `#expect(rows == 7)`) plus the pw-001 end-move check (the row on pw-001
  ends on `polar.twist [0, -1]` refused, after six alternations of (f, f⁻¹) back to twist 2);
  the injections through D3 (counts keyed by the fault-kind texts "invalid zero tick" 1, "NaN input payload" 1,
  "negative parameter" 1, "excess object count" 2; recorded codes `action.out-of-range`,
  `action.rule.r03-g09.not-whole`, `action.rule.r03-g09.unknownControl`; `#expect(cases == 8)`); `rejection`
  through C2 with research R3a's required codes (full `action.rule.r03-g09.<reason>` texts) and
  left-out reasons (`budgetExhausted`, `levelEnded`, `staleTick`); manifest < 4 MiB; the committed file equals a
  regeneration, rewritten only with `UPDATE_SCENARIO_MANIFEST=1`; the schema-1 example restores to the fresh
  digest. Messages built as `String` first. Check: `host-scenarios` (T-027). Needs: T-009 (C1, C2, D2, D3). — Verified 2026-12-22: installed (agent E, revised against D); host-scenarios-write and host-scenarios exit 0, 18 tests
- [X] T-R03G0910-023 [P] [US1] (agent D) `PolarWaveglass/Experience/PolarWaveglassPresenter.swift` per research R7
  on the shared pieces unchanged (`LitEffectSlot<…, PolarWaveglassLitDrawing, …>` with B1's five frame steps and
  `probesAllowed`, `WarmProgramSet` over the 17 programs of `PolarWaveglassShaders.programOrder` warmed in `setup`,
  `TierSnapshotCache`, `LevelSceneCacheSlot` of `PolarSceneCache`, `PuzzleStatusMirror`, `PuzzlePanelScaffold`
  prefix "pw." with lens pickers `pw.choose-lens.<i>` ("Choose Lens <i + 1>"), dial pickers
  `pw.choose-dial.<petals|amplitude|twist>`, the choice line `pw.picked`, lens readings `pw.lens.<i>` and step
  buttons `pw.step-minus` / `pw.step-plus` (labelled buttons), `PuzzleSummaryText` prefix "Polar Waveglass.",
  `GuideTutorialState<PolarTutorial>`, `PuzzleGuideWiring`, `PuzzleMessenger.sendMoves`, `PuzzleCoreParts`
  `refusedCopy` / `index` / `presenterRefusal`, `CueLog`, `GuideCelebrationClock`, `PuzzleHintSearch`,
  `SingleViewHost.installInput` over `PolarWaveglassInputView`, `PolarWaveglassInputMap.refusalText`,
  `PolarComfortMapping`; `probes(_:)` returns `PolarWaveglassFrameProbes.frameProbes` only when
  `slot.probesAllowed`; fallback to `PolarWaveglassGeometryDrawing` with no probe; every GL object released in
  `teardown` and `shedCaches`; `control(for:)` maps `lens<i>.<dial>` to `polar.<dial> [i, d]`) and
  `PolarWaveglassExperience.swift` (`id` `r03-g09.polar-waveglass`, public `make(id:storage:reduceMotion:
  reduceFlashing:) -> any Experience`, internal `make` returning `ExperienceShell<PolarWaveglassPresenter>`, Phase
  Prism's 46-line form) (FR-R03G0910-002, 004). No drawing, view, shader or core file changes. Check: T-026, T-029.
  Needs: T-010, T-021 (probe type). — Verified 2026-12-22: installed (agent D); package-deps-ios-2 exit 0; presenter run in sim27-presenter and sim26-presenter exit 0; memory exit 0 (zero live GL objects after each close)
- [X] T-R03G0910-024 [P] [US1] (agent E) `PolarWaveglassShellTest.swift` (the kit with C6 `actionGap: 1`,
  `openingID` "pw-001", `nudge` `polar.twist [0, -1]` and `back` `[0, 1]`, `witness(n)` from the entry's `moves`
  plus `play.commit`, `win`) and `PolarWaveglassPresenterTests.swift` (write first, on the kits): prepare seed 0,
  activate, one frame non-blank with the two backdrop probes "dark"; panel buttons `pw.choose-lens.0` ("Choose
  Lens 1"), `pw.choose-dial.twist` and `pw.step-minus` (digest changes as the core's: `polar.twist [0, -1]`);
  `PresenterChecks.moveAndBack`; the summary names level 1, its lens and
  dials, gate, shards, crests and moves left; tiers 0 … 3 keep the digest (`drawTier(lookCount:)`);
  `PresenterChecks.forcedLitFallback` (`failAfterBuildsForTesting`) keeps the digest, switches to
  `PolarWaveglassGeometryDrawing` and declares no probe; `failSetupForTesting` shows the failure view; deactivation
  and a memory warning leave zero live GL objects; `levelOneIsWonByItsCertifiedWitness` through C3 `witnessWin(…
  moves: "steps at least one dial", …, probeValues: PolarWaveglassPresenter.probeValues)`; suite
  `PolarWaveglassPresenterMemoryTests`: 12 open/close cycles through `PresenterChecks.memoryCycles`, growth under
  2 MiB, the bound applied only with `POLAR_WAVEGLASS_MEMORY_ISOLATED` (FR-R03G0910-004; SC-R03G0910-003). Fixture:
  seed 0, pw-001. Check: `sim27-presenter`, `sim26-presenter`, `memory` (T-029). Needs: T-023 (types). — Verified 2026-12-22: installed (agent E); presenter-probe-sim27-2, sim27-presenter, sim26-presenter and memory exit 0 (presenter growth -212,992 bytes, bound 2,097,152, isolated). The failSetupForTesting clause is covered as in Phase Prism by FaultChecks.shaderFallbackAndRetry in T-025: the lit drawing's setup seam only switches to the flat fallback and never throws, so there is no presenter-level failure view to show (no seam added)
- [X] T-R03G0910-025 [P] [US1] (agent F) `PolarWaveglassFaultTests.swift` on `FaultChecks` (kit `actionGap: 1`),
  Phase Prism's 20 tests by name: `everyFaultCaseIsNamedOnce` and one `<kind>F0aaF0bb` test per GL-side fault
  kind of F001 … F050 (`contextRecreationF001F026`, `rapidPauseResumeF002F027`, …, `shaderVariantFailureF013F038`,
  `twoFingerReleaseF019F044`, `keyboardFocusF024F049`, `longProceduralSceneF025F050`; context recreation, rapid
  pause and resume, memory warning mid-frame, rotation, tier change and the
  rest, as the archived cases name them), each named after its case ids, seed 0, digest unchanged and the drawing
  recovered or a typed failure shown (FR-R03G0910-005). Assert: no test sleeps or reads a clock; every case id
  F001 … F050 appears in exactly one test name or its list (`grep -o 'F0[0-9][0-9]'` count 50 distinct). Check:
  `sim27-presenter`, `sim26-presenter` (T-029). Needs: T-024 (shell test types). — Verified 2026-12-22: installed (agent F), kit references renamed to E's PolarShellTest (presenter-probe-sim27 exit 65, fixed); presenter-probe-sim27-2 exit 0, 30 tests in 2 suites; 50 distinct F-ids; sim27/sim26-presenter exit 0
- [X] T-R03G0910-026 [US1] (lead) `Packages/ExperiencesRound03/Package.swift`: `PolarWaveglassExperience` and
  `PolarWaveglassExperienceTests` gain `.product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
  condition: .when(platforms: [.iOS]))` (research R7); no target or product added. Install T-020, T-021 and T-023.
  `--name package-deps` (`swift build --package-path Packages/ExperiencesRound03`) exit 0. Assert: the
  `Package.swift` diff touches only those two targets. Needs: T-014, T-020, T-021, T-023. — Verified 2026-12-22: Package.swift diff touches only PolarWaveglassExperience and PolarWaveglassExperienceTests (VisualCoreExperienceHost, iOS); package-deps-2 (swift build) exit 0; package-deps-ios-2 (iOS 27.2 build incl. the presenter) exit 0
- [X] T-R03G0910-027 [US2] (lead) Install T-022 after T-014; generate `PolarWaveglass/scenario-manifest.json`:
  `--name host-scenarios-write` (`env UPDATE_SCENARIO_MANIFEST=1 R3 --filter PolarWaveglassScenario`) exit 0; assert
  141 scenarios, keys sorted, LF, < 4 MiB, no path or UUID; `git add` the manifest (staged); `--name
  host-scenarios` (`R3 --filter PolarWaveglassScenario`) exit 0; `--name host-scenarios-rewrite` (the write again)
  exit 0; `--name host-scenarios-identical` (`git diff --exit-code --
  Packages/ExperiencesRound03/PolarWaveglass/scenario-manifest.json`, working tree against the staged copy) exit 0
  (SC-R03G0910-002). Commit the manifest with the Scene files. Needs: T-014, T-020, T-022, T-026. — Verified 2026-12-22: host-scenarios-write exit 0, manifest 141 scenarios, keys sorted, LF, 393,673 bytes, no path or UUID; staged; host-scenarios, host-scenarios-rewrite and host-scenarios-identical exit 0
- [X] T-R03G0910-028 [US1] (lead) `scripts/polar_waveglass_regression.py` settings in Phase Prism's shape:
  `extra_runs=(("Presenter", "Fault"),)`, `memory_suites=("Memory", "PresenterMemory")`,
  `experience="r03-g09.polar-waveglass"`, the explicit `parts=` dropped (parts host, sim27, sim26, memory, stills,
  package), docstring naming R03-G09-10; `scripts/test_scripts.py` `PolarWaveglassRegressionTests` gains
  `EXPERIENCE`, `PRESENTER` (`PolarWaveglassExperienceTests/PolarWaveglassPresenterTests
  PolarWaveglassExperienceTests/PolarWaveglassFaultTests`), the package part and both memory suites;
  `test_the_settings_have_no_presenter_run_and_no_package_part` becomes
  `test_the_settings_have_the_presenter_run_and_the_package_part` in Phase Prism's shape (with
  `TEST_RUNNER_POLAR_WAVEGLASS_MEMORY_ISOLATED=1`). `--name regression-settings` (`python3 scripts/test_scripts.py
  PolarWaveglassRegressionTests`) exit 0, before any simulator run that uses the settings. Needs: T-014. — Verified 2026-12-22: settings in Phase Prism's shape (presenter run, PresenterMemory, package part, docstring R03-G09-10); PolarWaveglassRegressionTests gains EXPERIENCE/PRESENTER and the renamed settings test; regression-settings exit 0, ledger tree unchanged
- [X] T-R03G0910-029 [US1] (lead) Install T-024, T-025; in parallel `--name sim27-presenter` (`python3
  scripts/polar_waveglass_regression.py --only sim27`) and `--name sim26-presenter` (`--only sim26`) exit 0 (the
  presenter run included); then alone `--name memory` (`--only memory`, isolated) exit 0. Assert: 0 failures; the
  forced-fallback test declares no probe; zero live GL objects after each close; growth < 2,097,152 bytes over 12
  cycles; the isolated footprint within 16 MB; no golden still or pin changes (`git status --short` lists none)
  (SC-R03G0910-003). Needs: T-026, T-027, T-028, T-024, T-025. — Verified 2026-12-22: sim27-presenter and sim26-presenter exit 0 (PASS incl. the presenter run), memory alone exit 0 (cycles within 0.3 MB of cycle 1, bound 16 MB; presenter growth < 2 MiB); git status lists no still or pin change
- [X] T-R03G0910-030 [US1] (lead) Link and register: `project.yml` gains `PolarWaveglassCore`,
  `PolarWaveglassScene`, `PolarWaveglassExperience` after the Phase Prism entries; `--name xcodegen` (`xcodegen
  generate`) exit 0; `ExperienceRegistry.swift`: the imports, `fileprivate static var polarWaveglass` (examples
  `[PolarWaveglassExperienceCore.schemaOneMigrationExample()]`, opening seed 0, the scenario manifest under `DEBUG
  || VISUALCORE_AUTOMATION`) and `candidates = [polarWaveglass].compactMap { $0 }`, `all` unchanged;
  `AppModelTests.swift` line 139: the synthetic candidate id moves from `r03-g09.polar-waveglass` to
  `r03-g10.standing-wave-garden` and the comment of lines 136–138 names R03-G10 and "R03-G01 … R03-G09 were or are
  real candidates" (research R1); the opening-seed set stays unchanged (X-R03-G09's follow-through adds it); in the
  same commit `scripts/test_scripts.py`'s linked-products list (its round-three part, lines 1800–1818) gains,
  after line 1818, the three products with the
  comment "Feature R03-G09-10: Polar Waveglass, a candidate until X-R03-G09." (FR-R03G0910-001, 003). Assert: `git
  grep -n 'r03-g09.polar-waveglass' Apps/VisualCore/Tests/Unit/AppModelTests.swift` finds nothing. Check: T-034.
  Needs: T-026, T-027 (manifest). — Verified 2026-12-22: project.yml links the three products after Phase Prism's; xcodegen exit 0; ExperienceRegistry candidates = [polarWaveglass] (all unchanged); AppModelTests synthetic id r03-g10.standing-wave-garden (git grep finds no r03-g09.polar-waveglass there); linked-products list gains the three; proved by app-unit (T-034)
- [X] T-R03G0910-031 [US1] (lead) `Catalog/registrations.json` entry (capabilities each ≤ 40 characters,
  `quality_tiers` `level-0` … `level-3`, palette hex colours from `WaveglassLookTable.standard`, content
  {`catalog_sha256` the curriculum digest, `levels` 100}, manifest path, `permissions` [], summary ≤ 300
  characters); `python3 scripts/build_catalog.py`, which also writes the byte-identical fixture copies under
  `Packages/VisualCore/Tests/VisualCoreExperienceTests/Fixtures/Catalog/` (`FIXTURES`; commit them with the rest);
  `RealCatalogTests.swift` registrations list (lines 215–233, not the integrated list near line 80) gains
  `"r03-g09.polar-waveglass"` with the comment "R03-G09-10: a registered candidate until X-R03-G09."; `available`
  stays false (FR-R03G0910-006). `--name real-catalog` (`swift test --package-path Packages/VisualCore --filter
  Catalog`) exit 0. Assert: `Catalog/experiences.json` changes only the Polar Waveglass row's empty fields;
  `available` false; the available count unchanged. Needs: T-030. — Verified 2026-12-22: registration entry (capabilities <= 40 chars, tiers level-0..3, palette from WaveglassLookTable rims, content digest c34251b0..., levels 100, manifest, permissions [], summary 251 chars); build_catalog: 58 available unchanged, Polar available false, only its empty fields filled; fixtures rewritten; RealCatalogTests list gains it; real-catalog exit 0
- [X] T-R03G0910-032 [P] [US1] (agent G) `Apps/VisualCore/Tests/Unit/PolarWaveglassCandidateTests.swift` on D4
  with `Subject` `.candidate` (`r03-g09.polar-waveglass`, the core's 14 action ids, schema 2, opening `pw-001`,
  141 scenarios, the schema-1 example, the fresh digest at seed 0): not in `all`; in `candidates` with a manifest
  and the example, which restores to the fresh digest; `.refused(.notEntitled)` without the entitlement; available
  count unchanged without `-vcCandidates`; seven test methods named as Phase Prism's candidate-era tests
  (`c8e420fd7`: `test<Game>IsTheOnlyCandidateWithItsExampleAndOutsideAll`, …,
  `testWithTheEntitlement<Game>Opens`) (FR-R03G0910-011). Check:
  `app-unit` (T-034). Needs: T-015. — Verified 2026-12-22: installed (agent G); app-unit exit 0, 210 tests incl. the 7 PolarWaveglassCandidateTests passed
- [X] T-R03G0910-033 [P] [US1] (agent H) `Apps/VisualCore/Tests/UI/PolarWaveglass/PolarWaveglassUITests.swift` on
  D5 with `Panel` prefix "pw.": launch `-vcCandidates -uitestEntitlement premium`, open Polar Waveglass by its tile
  id, wait for the first-frame probe, solve pw-001 with panel buttons only (`pw.choose-lens.0` "Choose Lens 1",
  `pw.choose-dial.twist`, `pw.step-minus` twice, `pw.commit`; each press counted by `pw.picked`, `pw.lens.0`,
  `pw.moves` or the canvas summary, as Phase Prism's plan does),
  read "Solved", attach a screenshot; one test method (FR-R03G0910-011; research R8). Check: `app-ui` (T-034).
  Needs: T-017. — Verified 2026-12-22: installed (agent H); app-ui exit 0, 1 test (pw-001 solved with panel buttons, screenshot attached)
- [X] T-R03G0910-034 [US1] (lead) Install T-032, T-033; `release_check.py`: `"n9": ["PolarWaveglassUITests"]` in
  `UI_CHUNKS` and `"n9"` in `SERIAL_CHUNKS` (`grep -n '"n9"' scripts/release_check.py` empty before); `--name
  xcodegen-2` (`xcodegen generate`, the new UI folder) exit 0; `--name app-build-for-testing` (`APP --action
  build-for-testing --log-name pw-app-build`) exit 0; `--name app-unit` (`APP --action test-without-building
  --only-testing VisualCoreTests/PolarWaveglassCandidateTests VisualCoreTests/AppModelTests CAND8 --log-name
  pw-app-unit`) exit 0 with 7 + the AppModelTests count + 56 tests (the eight adopters rerun with Polar Waveglass
  registered, since their catalog assertions read `ExperienceRegistry.candidates`), `--name app-ui`
  (`--only-testing VisualCoreUITests/PolarWaveglassUITests --log-name pw-app-ui`) exit 0 and `--name
  app-ui-adopters-linked` (`UI-B`, `pw-app-ui-linked-b`; Phase Prism's tile now sits next to Polar's) exit 0 with
  4 tests. Assert: the build-for-testing status read before any test error; 7 Polar candidate tests ran;
  the UI test ran (≥ 1 test, not 0) (SC-R03G0910-001, 006). Needs: T-019, T-029, T-030, T-031, T-032, T-033. — Verified 2026-12-22: n9 chunk added (absent before); xcodegen-2 and app-build-for-testing exit 0 (status read first); app-unit exit 0 with 210 tests = 7 Polar + 147 AppModelTests + 56 adopters; app-ui exit 0 with 1 test; app-ui-adopters-linked exit 0 with 4 tests
- [X] T-R03G0910-035 [US2] (lead) Runner: `--name runner-plan` (`python3 scripts/verify_experiences.py --only
  r03-g09.polar-waveglass --runtime 27 --dry-run`) exit 0 with Polar Waveglass planned from its registration and
  manifest, and `--name content-audit` (`python3 scripts/verify_experiences.py --audits`) exit 0 with no shortfall,
  one at a time (US2 acceptance 3). Needs: T-027, T-031. — Verified 2026-12-22: runner-plan exit 0 (Polar planned from its registration and manifest, 9 scenarios on 27); content-audit exit 0 (59 registered experiences, no shortfall); run one at a time

## Phase 4: User Story 3 — The package is accounted for by hash (P2)

**Independent test**: the check passes on the tree and fails a changed, a missing and an unlisted file by path.

- [X] T-R03G0910-036 [US3] (lead) After the last Polar source change: `scripts/check_package_manifest.py` gains one
  `EXPERIENCES` row `r03-g09.polar-waveglass` per research R5 (package `Packages/ExperiencesRound03/PolarWaveglass`,
  the scenario manifest, curriculum `Core/Resources/PolarWaveglassCurriculum.json`, `shader_source`
  `ExperienceTests/PolarWaveglassGoldenFrameTests.swift`, `shader_table` `pins`, the 19 names, output
  `docs/apps/polar-waveglass/package-manifest.json`) and its docstring; no regex change. `--name
  package-manifest-write` (`python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass
  --write`) exit 0; release-check step `package-manifest-r03-g09` after the R03-G08 pair; `--name package-manifest`
  (the check without `--write`) exit 0 reporting 84 files (74 tracked today + 10 new), the curriculum digest and
  19 pins (FR-R03G0910-007, 008). Needs: T-029, T-034, T-027. — Verified 2026-12-22: EXPERIENCES row and docstring added, no regex change; package-manifest-write exit 0; release step package-manifest-r03-g09 added; package-manifest exit 0: 84 files, curriculum c34251b05713, 19 pins
- [X] T-R03G0910-037 [US3] (lead) `scripts/test_scripts.py`: `ROUND_THREE_SHADER_NAMES` gains the 19 names;
  `PolarWaveglassPackageManifestCheckTests(RoundThreePackageManifestChecks)` (the real `pins` table gives 19
  names; a foreign name `phase-prism-frame.frag` refused; the tuple label and the local `let pins` decoy not read;
  the eight earlier rows keep their names; a changed byte, a deleted file, a new file and a pin mismatch each fail
  by path). `--name package-manifest-row` (`python3 scripts/test_scripts.py
  PolarWaveglassPackageManifestCheckTests`) exit 0 (run after T-036's write); `--name regression-package` (`python3
  scripts/polar_waveglass_regression.py --only package`) exit 0 (SC-R03G0910-004). Needs: T-036. — Verified 2026-12-22: ROUND_THREE_SHADER_NAMES gains the 19 names; PolarWaveglassPackageManifestCheckTests; package-manifest-row exit 0 (17 tests); regression-package exit 0

## Phase 5: User Story 4 — The device campaign knows exactly what to run (P2)

**Independent test**: `check_device_rows.py --experience r03-g09.polar-waveglass` passes with 8 rows.

- [X] T-R03G0910-038 [P] [US4] (agent F) `docs/apps/polar-waveglass/device-rows.json` (schema 1 of feature 310;
  devices DEV1/2/3-R03-G09 on device D1, D2, D3 in that order; rows PW-D1 … PW-D8 of Clarifications Q4 with
  `procedure`, `measurements`, `pass`, `gating`, `covers`, `owner_steps` (signing, trust and unlock owner-only) and
  `status` "pending device campaign"; PW-D3's 30-minute stress session on device D3 only; device D3 never updated
  from iPadOS 26.5; scenarios the nine standard, `full-playthrough`, `hero`; coverage T-R03G0904-020,
  T-R03G0905-020, T-R03G0906-029, T-R03G0907-024, T-R03G0908-023, T-R03G0909-043 as data-model "Device row"; no
  `result`, no measured number) and `device-campaign.md` (FR-R03G0910-009). Check: `device-rows` (T-039). Needs:
  T-001. — Verified 2026-12-22: installed (agent F); device-rows exit 0, 8 rows, 11 scenarios
- [X] T-R03G0910-039 [US4] (lead) Install T-038; release-check step `device-rows-r03-g09`;
  `scripts/test_scripts.py` gains `PolarWaveglassDeviceRowsCheckTests(RoundThreeDeviceRowsChecks)` (`ROW` "PW",
  the six `DEVICE_TASKS`, `STEP` "device-rows-r03-g09"; real definition passes; a dropped covered task, a dropped
  row field, an unknown scenario, a `result` field and a measured value each fail by name); `--name device-rows`
  (`python3 scripts/check_device_rows.py --experience r03-g09.polar-waveglass`) exit 0 with 8 rows; `--name
  device-rows-tests` (`python3 scripts/test_scripts.py PolarWaveglassDeviceRowsCheckTests`) exit 0; `--name
  release-steps` (`python3 scripts/release_check.py --only package-manifest-r03-g09 device-rows-r03-g09`) exit 0
  (FR-R03G0910-010; SC-R03G0910-005). Needs: T-037, T-038. — Verified 2026-12-22: release step device-rows-r03-g09; PolarWaveglassDeviceRowsCheckTests (incl. a measured field and a campaign-page claim failing by name); device-rows, device-rows-tests and release-steps (2/2) exit 0

## Phase 6: User Story 5 — No device success is claimed (P3)

- [X] T-R03G0910-040 [US5] (lead) The R03-G09 device gates stay pending (`python3 scripts/migration_ledger.py
  status`); no file under `docs/apps/polar-waveglass/`, README or `docs/automatedtesting.md` states a device result
  (`git grep -nE '"result"|measured|passed on (D1|D2|D3|device)'` over them shows no Polar Waveglass device claim);
  `--name no-device-claims` (`python3 scripts/check_device_rows.py --experience r03-g09.polar-waveglass`) exit 0
  (SC-R03G0910-008). Needs: T-039. — Verified 2026-12-22: ledger status lists device-row and device-campaign gates pending; the grep over docs/apps/polar-waveglass, README and docs/automatedtesting.md finds no Polar Waveglass device result (two hits are simulator probe wording); no-device-claims exit 0

## Phase 7: Polish and closing checks

- [X] T-R03G0910-041 (lead) `--name script-tests` (`python3 scripts/test_scripts.py`) exit 0, run alone (no
  run-check, tick or other writer of `.autonomy/migration` meanwhile; no agent `swift test`). If T-028's and T-037's
  timings put the whole run near 560 s, run it instead as `--name script-tests-a` (`python3 scripts/test_scripts.py
  -k '__main__.[A-L]*'`, 557 tests at `944998768`), `--name script-tests-b` (`-k '__main__.[M-Z]*'`, 468) and
  `--name script-tests-c` (`-k 'tool_tests_*'`, 325: the classes `_collect_tool_tests` imports from
  `scripts/tests/test_*.py`, whose ids start with their own module name), each alone, and assert their "Ran N
  tests" counts sum exactly to the full suite's count (1,350 plus the new tests; the three patterns are disjoint
  and cover every test). Assert: the linked-products list names the three
  products. Needs: T-028, T-030, T-037, T-039. — Verified 2026-12-22: script-tests-a (557), -b (508) and -c (325) exit 0, each alone; 557+508+325 = 1,390 = the loaded suite's count; the linked-products list names the three Polar products
- [X] T-R03G0910-042 (lead) Regressions: Polar Waveglass's parts as their own run-checks after the last source
  change, `--name polar-waveglass-regression-host` (`python3 scripts/polar_waveglass_regression.py --only host`)
  and `--name polar-waveglass-regression-stills` (`--only stills`) exit 0, with sim27, sim26, memory and package
  taken from T-029 and T-037 when `git diff` of `Packages/ExperiencesRound03/PolarWaveglass` since them is empty
  (else rerun as `-2`); the eight earlier commands `--only host`, one at a time: `--name phase-prism-regression`,
  `fountain-regression`, `locksmith-regression`, `spires-regression`, `archipelago-regression`, `prism-regression`
  (Prism Symphony), `ripple-regression`, `helix-regression` exit 0. Needs: T-037, T-041. — Verified 2026-12-22: polar-waveglass-regression-host and -stills exit 0; sim27, sim26, memory and package carried from T-029/T-037 (git diff 2aa9f04c3..HEAD of the PolarWaveglass package empty); phase-prism, fountain, locksmith, spires, archipelago, prism, ripple and helix -regression (--only host) exit 0, one at a time
- [X] T-R03G0910-043 (lead) Earlier package manifests: `--name helix-package`, `ripple-package`, `prism-package`,
  `archipelago-package`, `spires-package`, `locksmith-package`, `fountain-package` (each `python3
  scripts/check_package_manifest.py --experience r03-g0N.<game>`) exit 0 with no rewrite, and `--name
  phase-prism-package` exit 0 as written in T-013. Assert: `git diff` of these eight manifests since T-002 touches
  only Phase Prism's two sha256 lines. Needs: T-013, T-014. — Verified 2026-12-22: helix-, ripple-, prism-, archipelago-, spires-, locksmith-, fountain- and phase-prism-package exit 0 with no rewrite (git status of docs/apps clean); git diff d4e13686f..HEAD of the eight manifests touches only Phase Prism's two sha256 lines (its two adopted scenario files)
- [X] T-R03G0910-044 (lead) `--name ci-local-a` (`R3 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'`), `--name ci-local-b` (`R3 --filter
  'HarmonicHelix|PrismSymphony|RippleClockwork'`) and `--name ci-local-c` (`R3 --filter 'PhasePrism|PolarWaveglass'`)
  exit 0, each in its own foreground call; `--name vc-host-all` (`swift test --package-path Packages/VisualCore`)
  exit 0; `--name api-final` (`python3 scripts/check_public_api.py`) and `--name api-documented-final` (`python3
  scripts/check_documented_api.py --sources Packages/VisualCore/Sources`) exit 0 on the final tree (SC-R03G0910-007).
  Needs: T-027, T-014, T-010. — Verified 2026-12-22: ci-local-a, -b, -c exit 0 (each in its own run, Swift Testing all passed); vc-host-all exit 0; api-final and api-documented-final exit 0 on the final tree
- [X] T-R03G0910-045 (lead) VisualCore changed (D1 … D3): the seven-step reference regression in two chunks, `--name
  reference-1` (`python3 scripts/release_check.py --only reference-engine-xcframework
  reference-build-projectm-ios-sim reference-clean`) and `--name reference-2` (`--only
  reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`) exit 0. Needs: T-010. — Verified 2026-12-22: reference-1 (engine xcframework, projectM iOS sim build, clean) and reference-2 (ANGLE rendering iOS 27/26, projectM reference iOS 27/26) exit 0
- [X] T-R03G0910-046 (lead) App rerun only if an app-linked source changed after T-034 (no rerun on an unchanged
  tree): `--name app-build-for-testing-2`, `app-unit-2`, `app-ui-2` as T-034 on sim-27.2 (iOS 26 app runs wait for
  X-R03-G09); otherwise record "unchanged since T-034" with the `git diff <commit>..HEAD -- Packages Apps
  project.yml` comparison in the tick. Needs: T-037. — Verified 2026-12-22: unchanged since T-034 — git diff 5e48511dd..HEAD -- Packages Apps project.yml is empty, and the working tree changes only Packages/VisualCore/README.md (documentation, not linked); no app rerun
- [X] T-R03G0910-047 (lead) Documents: `README.md` R03-G09 row and date (R03-G09-10: a registered premium candidate
  until X-R03-G09, 141 scenarios, the package manifest with its file count and 19 pins, device rows PW-D1 … PW-D8
  pending; lifts D1 … D5); `Packages/VisualCore/README.md` (D1, D2, D3 and their adopters); `docs/automatedtesting.md`
  R03-G09-10 lesson (D1 … D5 and their byte-identical or name-identical adoption, the app-test-target helpers D4
  and D5, the synthetic candidate moved to `r03-g10.standing-wave-garden`, the script-test time) and its
  Last-updated line; `--name docs` (`python3 scripts/validate_docs.py`) and `--name docs-steering` (`python3
  scripts/validate_autocreator.py`) exit 0 (FR-R03G0910-012). Needs: T-042 … T-045. — Verified 2026-12-22: README R03-G09 row (R03-G09-10 entry, packaging spec link) and totals (90 round-three game features); Packages/VisualCore/README.md D1 and D2/D3 with adopters; docs/automatedtesting.md R03-G09-10 lesson and Last-updated line; docs and docs-steering exit 0

## Phase 8: Device campaign (after ImplementationLock-100; not part of this gate's record)

Each [device] task waits for `python3 scripts/migration_ledger.py guard-device`, runs on device D1, D2, D3 in that
order (device D3 stays on iPadOS 26.5) with evidence ids DEV1-R03-G09, DEV2-R03-G09, DEV3-R03-G09, and records
results only in the device campaign, never in this gate.

- [ ] T-R03G0910-048 [device] PW-D1: launch, first frame and the premium lock on device D1, D2, D3.
- [ ] T-R03G0910-049 [device] PW-D2: frame time and memory per tier, the pw-095 scene included (covers
  T-R03G0904-020, T-R03G0905-020, T-R03G0909-043).
- [ ] T-R03G0910-050 [device] PW-D3: memory, thermal state and the 30-minute stress session on device D3 only
  (covers T-R03G0905-020, T-R03G0909-043).
- [ ] T-R03G0910-051 [device] PW-D4: touch latency, the dials' sweep feel, VoiceOver and the hardware keyboard
  (covers T-R03G0906-029).
- [ ] T-R03G0910-052 [device] PW-D5: tutorial with VoiceOver and Dynamic Type at the largest size in the level
  list, manual and non-gating (covers T-R03G0907-024, T-R03G0906-029).
- [ ] T-R03G0910-053 [device] PW-D6: progress across a real termination and relaunch mid-level; airplane-mode play
  to level 100 (covers T-R03G0908-023).
- [ ] T-R03G0910-054 [device] PW-D7: the playthrough of levels 1–3 and watching a kept solution (covers
  T-R03G0908-023).
- [ ] T-R03G0910-055 [device] PW-D8: bead, gate and shard clues with Differentiate Without Color, Reduce Flashing,
  Reduce Motion, the portrait first view on the phone and the look on device screens (covers T-R03G0907-024,
  T-R03G0905-020).
- [ ] T-R03G0910-056 [owner] Signing team, certificates and profiles, device trust and unlock, and every handling
  step of PW-D1 … PW-D8: recorded as BLOCKED_OWNER_ACTION with exact steps when the campaign starts; never done
  by the lead or an agent.

## Phase 9: Convergence and record

- [X] T-R03G0910-057 (lead) `/speckit-converge`, then `/speckit-implement` on what it appended, again until nothing
  is appended; before the record, `gh run list` shows the `ci` run of the last pushed commit (or a later one)
  completed `success` (fix any failure first). Needs: T-040, T-046, T-047. — Verified 2026-12-23: /speckit-converge appended nothing (manifest R03-G09-10.converge-manifest-2 and device rows converge-device-rows-2 exit=0; no app or Polar source change since T-047); hosted ci run 51358063848 on 2f02d8d40 completed success (ci-hosted-status-2) after reruns of jobs not acquired by a macOS runner
- [X] T-R03G0910-058 (lead) `--name catalog-check` (`python3 scripts/build_catalog.py --check`) exit 0 as the last
  closing check, after any `planning_index.py build`. Needs: T-057. — Verified 2026-12-23: R03-G09-10.catalog-check exit=0, the last closing check
- [X] T-R03G0910-059 (lead) Seal and record R03-G09-10 (`migration_ledger.py`), commit, `prepush_scan.py`, push to
  `origin main`; then `next`. Needs: T-058. — Verified 2026-12-23: R03-G09-10 sealed (107 passing checks) and recorded pass

## Dependencies

- T-001 → T-002, T-003, T-004 (baselines on the unchanged tree, before any install).
- D1 … D3: B (T-005, T-006) and C (T-007, T-008) in parallel → T-009 → T-010; B (T-011) and C (T-012) drafted
  against the contract → T-013 (installed alone) → T-014 (eight manifests identical).
- D4, D5: G (T-015 → T-016) and H (T-017 → T-018) drafted against the contract → T-019 (needs T-004's references).
- Checkpoint T-014 and T-019 before any Polar Waveglass install.
- US1/US2: T-020, T-021, T-022 drafted any time after their `Needs`; T-023 needs T-021's probe type; T-024 needs
  T-023; T-025 needs T-024; T-026 needs T-014, T-020, T-021, T-023; T-027 needs T-026, T-022; T-028 needs T-014;
  T-029 needs T-024 … T-028; T-030 needs T-027; T-031 → T-034; T-032 (needs T-015) and T-033 (needs T-017) →
  T-034 (also needs T-019, T-029, T-030; reruns the eight D4 adopters and UI-B with Polar registered); T-035
  needs T-027, T-031.
- US3: T-036 after the last Polar source change (T-029, T-034) → T-037. US4: T-038 any time → T-039 (needs T-036's
  release step and T-037). US5: T-040 after T-039.
- Polish: T-041 → T-042; T-043 after T-013, T-014; T-044, T-045 after Phase 2 and US2; T-046 after T-034, T-037;
  T-047
  after T-042 … T-045. Device and owner tasks wait for ImplementationLock-100 and block nothing here. T-040,
  T-046, T-047 → T-057 → T-058 → T-059.
- One writer per file: every shared file (`Package.swift`, `project.yml`, the registry, `AppModelTests.swift`,
  `RealCatalogTests.swift`, the catalog and its fixture copies, the scripts, the API baseline, every manifest and
  document) is the lead's; each agent's files are its alone; B and C never touch each other's Phase Prism file.

## Parallel examples

- Wave 1 (seven agents): B (T-005, T-006), C (T-007, T-008), D (T-020, T-021), E (T-022), F (T-038), G (T-015,
  T-032), H (T-017, T-033).
- Wave 2 after T-010 and wave 1's drafts (five agents): B (T-011), C (T-012), D (T-023), G (T-016), H (T-018);
  the lead installs B and C together as T-013 (one game, two files), G and H together as T-019.
- Wave 3 after D's presenter draft (two agents): E (T-024), F (T-025).
- US1: T-024 and T-025 drafted while T-026 builds; sim-27.2 and sim-26.5 runs of T-029 in parallel, memory alone.
- US2: T-022 drafted in wave 1 against D2/D3's contract; T-027 runs after T-014.
- US3/US4: T-038 drafted in wave 1; T-036 and T-039 are lead steps in sequence.
- Lead overlaps: T-003's simulator baselines, then T-004's app baselines, while wave 1 drafts; T-013's two
  runtimes in parallel; T-028 while T-026 compiles nothing new; T-031 while app tests build. Verify-style runs never
  overlap; no source edit while a run compiles the working tree; host runs never with a trailing `&`.

## Implementation strategy

Baselines first, on the unchanged tree: Phase Prism's manifest digest, scenario test texts and presenter probes on
both runtimes, and the eight games' app test names and counts. Then the package lifts D1 … D3 with their tests,
documented and baselined, and Phase Prism adopted alone and proven byte-identical; the eight manifests regenerated
with 0 bytes of difference; then the app lifts D4 and D5 with the eight adoptions proven by unchanged listings and
counts. MVP is US1 with US2: Polar's Scene files, its manifest (generated only after T-014), the presenter on both
simulators, then the candidate in the app. US3 and US4 close the packaging once every source is final; US5 and the
closing checks (script tests, regressions, CI halves, reference regression, documents) precede converge, the
catalog check last, seal and record. Device and owner tasks wait for ImplementationLock-100.
