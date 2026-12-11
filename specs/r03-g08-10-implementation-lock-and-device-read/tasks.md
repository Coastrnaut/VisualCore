# Tasks: R03-G08-10 — Phase Prism: Implementation lock and device-ready production packaging

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/api.md](contracts/api.md), [quickstart.md](quickstart.md), [checklists/packaging.md](checklists/packaging.md)

**Date**: 2026-12-11

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-10 --name <check> -- <command>`, with
  relative paths only in the argv, one argv per check (no shell; an environment switch goes in as `env NAME=1 …`)
  and a new name for each run (a rerun takes a numbered suffix, `-2`, and the failed run stays on record). The check
  names are plan.md §Compile and test plan's, plus the per-step names this file adds where one plan name covers two
  commands. Abbreviations:
  - `PKG` = `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
    ExperiencesRound03-Package --action test`;
  - `PKG-R` = `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
    VisualCoreRendering-Package --action test`;
  - `APP` = `python3 scripts/xcodebuild_app.py --scheme VisualCore --runtime 27.2 --kind phone --max-seconds 540`;
  - `R3` = `swift test --package-path Packages/ExperiencesRound03`;
  - `SEVEN` = the filter `HarmonicHelixScenario|RippleClockworkScenario|PrismSymphonyScenario|
    HarmonicArchipelagoScenario|ColorAlchemySpiresScenario|GradientLocksmithScenario|BesselFountainScenario` (one
    string, no space);
  - `GLP` = `GradientLocksmithExperienceTests/GradientLocksmithPresenterTests
    GradientLocksmithExperienceTests/GradientLocksmithFaultTests`; `BFP` likewise for Bessel Fountain.
- **Commits:** commit after each task with explicit paths and no trailers (never `git commit -a`, never a tick that
  commits the whole tree); pushes at gate boundaries or about every 30 minutes, each after
  `python3 scripts/prepush_scan.py` passes; the API baseline goes in the same push as C1 … C5; `gh run list` between
  steps, never a watch on a queued run.
- **Order:** tests before the code they prove; agents draft both against contracts/api.md in parallel. The lifts
  C1 … C5, B2's call of C5 and the two adoptions are installed, proven and committed before any Phase Prism file is
  installed (Phase 2 before Phase 3). The Phase Prism scenario manifest is generated only after the seven earlier
  manifests are proven byte-identical (T-019). The package manifests are written after the last source change.
- **Ownership (one writer per file; shared files lead-only; plan.md §Source code, file ownership and agents):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `project.yml`,
    `Apps/VisualCore/App/ExperienceRegistry.swift`, `Apps/VisualCore/Tests/Unit/AppModelTests.swift`,
    `Catalog/registrations.json`, `Catalog/experiences.json` (through `build_catalog.py`), the fixture copies
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/Fixtures/Catalog/experiences.json` and `registrations.json`,
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/RealCatalogTests.swift`,
    `Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Pairs.swift` (B2 calls C5, four lines),
    `Packages/VisualCore/Tests/VisualCoreTestSupportTests/ArchivedScenarioChecksTests.swift` (`private` dropped from
    `CounterCore`, `CounterBase`, `CounterGame`, so the C1/C2 tests reuse the test game; analysis A11), every
    generated `scenario-manifest.json` and `docs/apps/*/package-manifest.json`, `scripts/check_package_manifest.py`,
    `scripts/release_check.py`, `scripts/phase_prism_regression.py`, `scripts/test_scripts.py`,
    `docs/api/visualcore-public-api.txt`, `README.md`, `Packages/VisualCore/README.md`,
    `Packages/VisualCoreRendering/README.md`, `docs/automatedtesting.md`, this file, the ledger, every build, run and
    commit.
  - Agent A (C1, C2): `Packages/VisualCore/Sources/VisualCoreTestSupport/ArchivedScenarioChecks+Rows.swift`,
    `Packages/VisualCore/Tests/VisualCoreTestSupportTests/ArchivedScenarioChecksRowsTests.swift` (both new).
  - Agent B (C3): `Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost/PresenterChecks+Win.swift`,
    `Packages/VisualCoreRendering/Tests/VisualCoreExperienceHostTests/PresenterChecksWinTests.swift` (both new; the
    tests reuse `KitPresenter` of `ExperienceShellKitTests.swift` over the sample core and
    `ExperienceShellKitWinTests.witness`; no test puzzle core is declared: analysis A2).
  - Agent C (C4, C5): `Packages/VisualCore/Sources/VisualCoreExperience/ScenarioScript+Order.swift`,
    `Packages/VisualCore/Tests/VisualCoreExperienceTests/ScenarioScriptOrderTests.swift` (both new).
  - Agent E: `PhasePrism/Scene/PhasePrismScenarios.swift`, `PhasePrism/Scene/PhasePrismSchemaExample.swift`,
    `PhasePrism/Scene/PhasePrismExperienceCore+QualityTier.swift`, `PhasePrism/Core/PhasePrismTutorial+Text.swift`.
  - Agent F: `PhasePrism/SceneTests/PhasePrismScenarioTests.swift`.
  - Agent G: `PhasePrism/Experience/PhasePrismPresenter.swift`, `PhasePrism/Experience/PhasePrismExperience.swift`.
  - Agent H: `PhasePrism/ExperienceTests/PhasePrismPresenterTests.swift` (with the suite
    `PhasePrismPresenterMemoryTests`), `PhasePrism/ExperienceTests/PhasePrismShellTest.swift`.
  - Agent I: `PhasePrism/ExperienceTests/PhasePrismFaultTests.swift`.
  - Agent J: `docs/apps/phase-prism/device-rows.json`, `docs/apps/phase-prism/device-campaign.md`.
  - Agent K: `Apps/VisualCore/Tests/Unit/PhasePrismCandidateTests.swift`,
    `Apps/VisualCore/Tests/UI/PhasePrism/PhasePrismUITests.swift`.
  - Agent L (C1, C3, C4 adoption): `GradientLocksmith/Scene/GradientLocksmithScenarios.swift`,
    `GradientLocksmith/SceneTests/GradientLocksmithScenarioTests.swift`,
    `GradientLocksmith/ExperienceTests/GradientLocksmithPresenterTests.swift`.
  - Agent M (C1 … C4 adoption): `BesselFountain/Scene/BesselFountainScenarios.swift`,
    `BesselFountain/SceneTests/BesselFountainScenarioTests.swift`,
    `BesselFountain/ExperienceTests/BesselFountainPresenterTests.swift`.
  - Agents draft whole files in `scratchpad/g0810/<letter>/` only: no build, no test, no commit, no edit of the
    repository tree, no fold of an extension into an existing shared file. Snippets for lead-owned files (a script
    test class, a registry block) are handed over as separate files. At most ten agents at once. The lead installs
    every draft, scans it for e-mail-like strings, UUIDs and absolute paths, and retests it before a task is ticked
    (an agent's report is not evidence).
- **Fixtures and seeds:** seed 0 for every scenario and test (pp-001 opening, R03-G08-08); the curriculum
  `PhasePrism/Core/Resources/PhasePrismCurriculum.json` (digest
  `eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279`) and its certified witnesses
  (`moves: [PrismMove]`; pp-001's is `chamber.0 +1`, budget 5); the 80 archived seeds of rows R03-G08-S001 … S080
  (round3.md lines 9482 … 9561) and the fault cases F001 … F050 (lines 9566 … 9615) verbatim; shared-kit tests use
  literal inputs and test-only games. No clock, no random source, no open-ended generation, no soak run.
- **Earlier games' bytes:** the seven earlier scenario manifests stay byte-identical; GL and BF change only their
  three adopted files each, and their package manifests only those files' hashes; CAS changes no file (C5 reaches it
  through B2 in VisualCore); HH, RC, PS and HA change nothing.
- **Tags:** [P] parallel (different files, no dependency); [US#] user story; [device] waits for
  ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`); [owner] is recorded as
  BLOCKED_OWNER_ACTION by the device campaign, never done here.
- **Paths:** `PhasePrism/…`, `GradientLocksmith/…`, `BesselFountain/…` and the other game folders are under
  `Packages/ExperiencesRound03/`.
- **GL suites:** every new `ExperienceTests` file is wrapped in `#if os(iOS)` and declares
  `@Suite(.serialized) @MainActor`, as the existing Phase Prism suites do.
- **Task fields:** each task names its file, expected behaviour, falsifiable assertion, fixture or seed, run-check
  name, agent and prerequisites (`Needs:`).

## Phase 1: Setup

- [X] T-R03G0810-001 (lead) Duplicate rule (spec "Rejecting this feature as a duplicate"): `git grep -n
  phase-prism -- Catalog/registrations.json Apps/VisualCore/App project.yml` finds nothing and
  `ExperienceRegistry.candidates` is `[]`. Check: `--name duplicate-check` (`test ! -e
  Packages/ExperiencesRound03/PhasePrism/Experience/PhasePrismPresenter.swift -a ! -e
  Packages/ExperiencesRound03/PhasePrism/scenario-manifest.json -a ! -e docs/apps/phase-prism/package-manifest.json
  -a ! -e docs/apps/phase-prism/device-rows.json`) exit 0. Reuse check: no `compatibilityRows`, `rejectionCarries`,
  `witnessWin`, `stablySorted` or `firstUnsolvedPair` declaration exists (`git grep`); `--name api-before`
  (`python3 scripts/check_public_api.py`) exit 0. Assert: the grep output is empty; on any hit stop and write the
  audit of the existing pieces instead. Also assert `python3 scripts/migration_ledger.py status` shows R03-G08-09
  recorded pass (spec "Prior completions"; it was ready, not recorded, on 2026-12-11; analysis A16). Needs: nothing. — Verified 2026-12-11: duplicate-check exit 0; no phase-prism in registrations, app or project.yml; ExperienceRegistry.candidates is []; no declaration of the five lifts; api-before exit 0; R03-G08-09 recorded pass (5778e42b7)
- [X] T-R03G0810-002 (lead) Baseline on the unchanged tree, before any edit (the probe and manifest references of
  every later "unchanged" assertion): `--name baseline` (`swift build --build-tests --package-path
  Packages/ExperiencesRound03`) exit 0; `--name scenarios-before` (`R3 --filter SEVEN`) exit 0; while agents draft,
  in parallel, `--name adopters-before-sim27` (`PKG --destination sim-27.2 --result-name g0810-adopters-before-sim27
  --only-testing GLP BFP`) and `--name adopters-before-sim26` (`sim-26.5`, `g0810-adopters-before-sim26`) exit 0.
  Assert: their `PROBE` lines are kept, sorted, as T-015's and T-016's references; `git status --short` is empty
  after the runs (no manifest rewritten). Do not rerun on an unchanged commit. Needs: T-001. — Verified 2026-12-11: baseline exit 0; scenarios-before exit 0; adopters-before-sim27 and -sim26 exit 0 (27 + 27 tests each, 7 PROBE lines kept as references); no manifest rewritten

## Phase 2: Foundational — lifts C1 … C5, B2's call, two adoptions (blocks every Phase Prism install)

**Purpose**: research R2. Phase Prism's scenario tests use C1 and C2, its presenter tests C3, its scenarios C4 and C5.

- [X] T-R03G0810-003 [P] (agent A) `ArchivedScenarioChecksRowsTests.swift` (new; write first), Swift Testing, a
  literal `ScenarioManifest` built in the test (loops, not nested closure literals: CI type-check), the checks reached
  as `ArchivedScenarioChecks<CounterGame>` (the existing test game, made internal by T-009; analysis A11): for
  `compatibilityRows(_:condition:moveControls:noun:commitLast:)` a manifest with six "iOS compatibility" rows passing
  gives `(6, [])`; one case per issue text, word for word: "<name> missing", "<name> outcome level-failed",
  "<name> turn refused: <result>", "<name> has no turn", "<name> ends on lock.turn, not play.commit" and "<name>
  commit refused: <result>" (the last two only with `commitLast` true); a set of two move controls counts entries of
  either; for `rejectionCarries(_:required:leftOut:scenario:)` a carried set gives `[]`, and each of "rejection lacks
  <code>", "<code> is carried; drop its left-out reason: <reason>", "<code> left out without a reason", "rejection
  accepts an action", "rejection missing" appears exactly when planted. Fails if a missing scenario passes, a text
  changes or a problem is reported twice. Fixture: literals only. Check: `shared-host` (T-009). Needs: T-001. — Verified 2026-12-11: shared-host exit 0 (ArchivedScenarioChecksRowsTests 14 and ScenarioScriptOrderTests 15 with the existing suites: 28 + 30 tests)
- [X] T-R03G0810-004 [P] (agent A) `ArchivedScenarioChecks+Rows.swift` (new): `extension ArchivedScenarioChecks` with
  `compatibilityRows` and `rejectionCarries` exactly as contracts/api.md C1/C2 (default `condition` "iOS
  compatibility", default `scenario` "rejection"); file header naming R03-G08-10 T-R03G0810-004 (agent A), research
  R2 and the replaced ranges (GL ScenarioTests 109–135, BF 152–185 and 130–147); `///` on both with cost and
  determinism; the guard `DEBUG || VISUALCORE_AUTOMATION` as its neighbours. Expected: T-003 passes. Check:
  `shared-host` (T-009). Needs: T-001. — Verified 2026-12-11: shared-host exit 0 (ArchivedScenarioChecksRowsTests 14 and ScenarioScriptOrderTests 15 with the existing suites: 28 + 30 tests)
- [X] T-R03G0810-005 [P] (agent B) `PresenterChecksWinTests.swift` (new; write first) on `KitPresenter` and the
  sample core of `ExperienceShellKitTests.swift` (no test puzzle core; analysis A2): the witness is
  `ExperienceShellKitWinTests.witness(1)` (twelve `move` controls) plus `play.commit`; the test's `win` sends the
  moves without the commit through `kit.send` (the sample declares no `play.commit`); its `probeValues` closure gives
  `level` "sample-1" and `solved` "true" exactly when the marker stands on the target. Then
  `PresenterChecks.witnessWin(kit, openingID:moves:witness:win:probeValues:)`: the passing call records nothing and
  returns the witness; a witness without the commit records "the witness ends with the commit"; a one-control witness
  records "the witness <moves>: 1"; a win that misses the target records "solved: false"; opening id "sample-2"
  records "level: sample-1"; a throwing `witness` rethrows before any shell or host exists. Seed 0; small off-screen
  frames; no sleep, no clock. Check: `shared-rendering` (T-010). Needs: T-001. — Verified 2026-12-11: shared-rendering exit 0 on iOS 27.2 (PresenterChecksWinTests, 6 tests)
- [X] T-R03G0810-006 [P] (agent B) `PresenterChecks+Win.swift` (new): `extension PresenterChecks` with
  `@discardableResult witnessWin` exactly as contracts/api.md C3 (witness read first, probe values through the
  `probeValues` closure, no core constraint; records through `kit.expect`; closes with label "win"); header naming
  T-R03G0810-006 (agent B) and GL PresenterTests 203–216, BF 218–233; `///` with cost and determinism. Expected: T-005
  passes. Check: `shared-rendering` (T-010). Needs: T-001. — Verified 2026-12-11: shared-rendering exit 0 on iOS 27.2 (PresenterChecksWinTests, 6 tests)
- [X] T-R03G0810-007 [P] (agent C) `ScenarioScriptOrderTests.swift` (new; write first): `stablySorted(_:by:)` on a
  list with ties keeps equal keys in input order; a shorter prefix key sorts first; the output is a permutation (same
  multiset, same count); with GL's key `[wheel]` and BF's key `[slot, mode]` on literal lists with ties it equals the
  output of a copy of `wheelOrderTurns` / `slotDialOrderSteps` written in the test; Phase Prism's key
  `[kind (harmonic 0, phase 1), index]` puts harmonics first. `firstUnsolvedPair(_:solvesAfter:)`: skips a nil
  (move not applying) and a true, returns the first false; nil when none qualifies; an empty list gives nil. Fails if
  a sort is unstable or a nil is taken as unsolved. Literal inputs. Check: `shared-host` (T-009). Needs: T-001. — Verified 2026-12-11: shared-host exit 0 (ArchivedScenarioChecksRowsTests 14 and ScenarioScriptOrderTests 15 with the existing suites: 28 + 30 tests)
- [X] T-R03G0810-008 [P] (agent C) `ScenarioScript+Order.swift` (new): `extension ScenarioScript` with the static
  `stablySorted` and `firstUnsolvedPair` exactly as contracts/api.md C4/C5; pure, no script state; header naming
  T-R03G0810-008 (agent C), GL Scenarios 312–322, BF 379–393 and B2's pick; `///` on both. Expected: T-007 passes.
  Check: `shared-host` (T-009). Needs: T-001. — Verified 2026-12-11: shared-host exit 0 (ArchivedScenarioChecksRowsTests 14 and ScenarioScriptOrderTests 15 with the existing suites: 28 + 30 tests)
- [X] T-R03G0810-009 (lead) Install T-003, T-004, T-007, T-008; drop `private` from `CounterCore`, `CounterBase`
  and `CounterGame` in `ArchivedScenarioChecksTests.swift` (nothing else; analysis A11); edit B2's
  `failOnFirstUnsolvedPair` in `ScenarioScript+Pairs.swift` (lines 40–46) to call `firstUnsolvedPair(pairs,
  solvesAfter:)`; signature, `require` calls, entries and steps unchanged. `--name shared-host` (`swift test
  --package-path Packages/VisualCore --filter 'ArchivedScenarioChecks|ScenarioScriptOrder|ScenarioScriptPairs'`) exit 0
  with the new suites and the existing `ScenarioScriptPairsTests` listed among the passed. Needs: T-003, T-004, T-007,
  T-008. — Verified 2026-12-11: installed; private dropped from CounterCore, CounterBase, CounterGame only; B2 calls firstUnsolvedPair (lines 40-42); shared-host exit 0
- [X] T-R03G0810-010 (lead) Install T-005, T-006; `--name shared-rendering` (`PKG-R --destination sim-27.2
  --result-name g0810-rendering-win --only-testing VisualCoreExperienceHostTests/PresenterChecksWinTests`) exit 0
  with every case of T-005 passing. Needs: T-005, T-006. — Verified 2026-12-11: shared-rendering exit 0
- [X] T-R03G0810-011 (lead) B2 adopters unchanged in output (B2's callers are Spires, Locksmith and Fountain,
  `BesselFountainScenarios.swift:561`; analysis A10): `--name adopt-spires-manifest-write` (`env
  UPDATE_SCENARIO_MANIFEST=1 R3 --filter
  'ColorAlchemySpiresScenario|GradientLocksmithScenario|BesselFountainScenario'`) exit 0, then `--name
  adopt-spires-manifest` (`git diff --exit-code -- Packages/ExperiencesRound03/ColorAlchemySpires/scenario-manifest.json
  Packages/ExperiencesRound03/GradientLocksmith/scenario-manifest.json
  Packages/ExperiencesRound03/BesselFountain/scenario-manifest.json`) exit 0. Assert: 0 bytes differ. Needs: T-009. — Verified 2026-12-11: adopt-spires-manifest-write exit 0, adopt-spires-manifest (git diff) exit 0: Spires, Locksmith and Fountain manifests 0 bytes differ
- [X] T-R03G0810-012 (lead) API and docs of the lifts: `python3 scripts/check_public_api.py --update`, then `--name
  api-baseline` (`python3 scripts/check_public_api.py`) exit 0, with only the C1 … C5 lines added to
  `docs/api/visualcore-public-api.txt` (`git diff` adds lines only); `--name api-documented` (`python3
  scripts/check_documented_api.py --sources Packages/VisualCore/Sources`) and `--name api-documented-rendering`
  (`--sources Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost`) exit 0; `--name vc-host` (`swift test
  --package-path Packages/VisualCore`) exit 0, in its own foreground call. Needs: T-009, T-010. — Verified 2026-12-11: check_public_api --update added only the five C1 ... C5 lines; api-baseline, api-documented, api-documented-rendering (VisualCoreExperienceHost) and vc-host exit 0
- [X] T-R03G0810-013 [P] (agent L) Gradient Locksmith adopts C1, C3, C4: in `GradientLocksmithScenarioTests.swift`
  lines 109–135 become a `compatibilityRows(manifest, moveControls: ["lock.turn"], noun: "turn", commitLast: false)`
  call (the `#expect(rows == 6, …)` stays); in `GradientLocksmithPresenterTests.swift`
  `levelOneIsWonByItsCertifiedWitness` (203–216) calls `witnessWin(kit, openingID:moves: "turns at least one
  wheel", …, probeValues: GradientLocksmithPresenter.probeValues)`; in `GradientLocksmithScenarios.swift`
  `wheelOrderTurns` (312–322) becomes `stablySorted(_:by: { [wheel] })`. Assert (lead reads the diff): every `@Test`
  name, `#expect` text, issue text and `PROBE` format is byte-equal (`grep -n '@Test\|#expect\|PROBE'` lists equal
  before and after); no Core, Save, shader or golden file changes. Check: T-015. Needs: T-004, T-006, T-008 (signatures;
  drafted against the contract). — Verified 2026-12-11: GL adopts C1 (noun turn, commitLast false), C3 (moves 'turns at least one wheel'), C4; @Test names and issue texts byte-equal (five #expect texts now recorded by C3 with the same words); checks T-015
- [X] T-R03G0810-014 [P] (agent M) Bessel Fountain adopts C1 … C4: `BesselFountainScenarioTests.swift` 152–185
  becomes `compatibilityRows(…, moveControls: ["fountain.step"], noun: "step", commitLast: true)` and 130–147
  `rejectionCarries(manifest, required:leftOut:)` with BF's own lists (the `#require` on presence becomes the problem
  "rejection missing", the only message that changes); `BesselFountainPresenterTests.swift` 218–233 calls
  `witnessWin(… moves: "steps at least one dial", …, probeValues: BesselFountainPresenter.probeValues)` and keeps the
  first-control `#expect` on the returned controls; `BesselFountainScenarios.swift` `slotDialOrderSteps` (379–393)
  becomes `stablySorted(_:by: { [slot, mode] })`. Same assertions and limits as T-013. Check: T-016. Needs: T-004,
  T-006, T-008. — Verified 2026-12-11: BF adopts C1 (noun step, commitLast true), C2, C3 (moves 'steps at least one dial', first-control #expect kept), C4; only change of text: a missing rejection scenario is the problem 'rejection missing'; checks T-016
- [X] T-R03G0810-015 (lead) Install T-013 alone. `--name adopt-locksmith-host` (`env UPDATE_SCENARIO_MANIFEST=1 R3
  --filter GradientLocksmith`) exit 0; `--name adopt-locksmith-manifest` (`git diff --exit-code --
  Packages/ExperiencesRound03/GradientLocksmith/scenario-manifest.json`) exit 0; in parallel `--name
  adopt-locksmith-sim27` (`PKG --destination sim-27.2 --result-name g0810-adopt-locksmith-sim27 --only-testing GLP`)
  and `--name adopt-locksmith-sim26` (`sim-26.5`) exit 0 with `PROBE` lines equal, as sorted sets, to GL's lines of
  `adopters-before-sim27` / `-sim26`; `--name adopt-locksmith-package-delta` (`python3
  scripts/check_package_manifest.py --experience r03-g06.gradient-locksmith --since HEAD --allow` the three files)
  exit 0; `--write` (`adopt-locksmith-package-write`), then `--name adopt-locksmith-package` (the check) exit 0.
  Assert: the manifest diff changes only the three files' sha256 (curriculum digest, 12 pins and scenario-manifest
  hash unchanged). Commit with the manifest. Needs: T-011, T-012, T-013. — Verified 2026-12-11: adopt-locksmith-host and -manifest exit 0 (0 bytes differ); adopt-locksmith-sim27 and -sim26 exit 0, 27 tests, PROBE lines a subset of the baseline with none new; package delta exit 0 (3 allowed, curriculum and 12 pins unchanged), write, check exit 0: only three sha256 changed
- [X] T-R03G0810-016 (lead) Install T-014 alone: the same six steps for Bessel Fountain (`adopt-fountain-host`
  with `--filter BesselFountain`, `adopt-fountain-manifest`, `adopt-fountain-sim27` / `-sim26` with `BFP` against
  BF's before lines, `adopt-fountain-package-delta`, `adopt-fountain-package-write`, `adopt-fountain-package` for
  `r03-g07.bessel-fountain`). Assert: the 16 pins, curriculum digest and scenario-manifest hash unchanged; only the
  three adopted files' hashes differ. Commit with the manifest. Needs: T-015, T-014. — Verified 2026-12-11: adopt-fountain-host and -manifest exit 0 (0 bytes differ); adopt-fountain-sim27 and -sim26 exit 0, 27 tests, 4 PROBE lines each, none outside the baseline; package delta (3 allowed, pins unchanged), write, check exit 0
- [X] T-R03G0810-017 (lead) All seven earlier manifests: `--name earlier-manifests-write` (`env
  UPDATE_SCENARIO_MANIFEST=1 R3 --filter SEVEN`) exit 0, then `--name earlier-manifests` (`git diff --exit-code --
  Packages/ExperiencesRound03/*/scenario-manifest.json` with the seven paths written out) exit 0. Assert: 0 bytes
  differ (SC-R03G0810-006). Needs: T-016. — Verified 2026-12-11: earlier-manifests-write and earlier-manifests (git diff over the seven) exit 0: 0 bytes differ

**Checkpoint**: C1 … C5 shared, documented and baselined; B2 calls C5; Locksmith and Fountain adopted with identical
manifests and probes on both runtimes. Phase Prism's files may now be installed.

## Phase 3: User Story 1 — Phase Prism opens inside the one app (P1) 🎯 MVP

**Independent test**: a debug build with `-vcCandidates -uitestEntitlement premium` opens Phase Prism to a rendered
first frame of pp-001 and solves it with its witness; without the entitlement it is refused; without
`-vcCandidates` it is absent and the available count is unchanged.

- [X] T-R03G0810-018 [P] [US1] (agent E) `PhasePrism/Scene/PhasePrismSchemaExample.swift`:
  `extension PhasePrismExperienceCore: SchemaOneExampling` with `exampleExperienceID` "r03-g08.phase-prism",
  `schemaOneExampleSeed` 0 and `schemaOnePayload` `PrismProgress.fresh.encoded()` (accepted by
  `PhasePrismSave.migrateOneToTwo`); `PhasePrism/Scene/PhasePrismExperienceCore+QualityTier.swift`
  (`extension PhasePrismExperienceCore: QualityTierReading {}`) and `PhasePrism/Core/PhasePrismTutorial+Text.swift`
  (`extension PrismTutorial: PuzzleTutorialText {}`; `Rules` inferred `PrismLevelRules`), each empty, no member, no
  digest or text change (FR-R03G0810-002, 003; research R4, R10). Assert: the example restores to a core whose digest
  equals a fresh preparation's at seed 0 (proved in T-029). Check: `package-deps` (T-022), `host-scenarios` (T-031).
  Needs: T-001. — Verified 2026-12-11: PhasePrismSchemaExample.swift, PhasePrismExperienceCore+QualityTier.swift, PhasePrismTutorial+Text.swift installed empty of members; package-deps exit 0; host-scenarios exit 0 (the schema-1 example restores to the fresh digest at seed 0); app-unit exit 0 (candidate schema example)
- [X] T-R03G0810-019 [P] [US1] (agent H) `PhasePrismShellTest.swift` (the kit, `openingID` "pp-001", `nudge`
  `prism.phase [0, 1]` and `back` `[0, -1]`, `witness(n)` from the entry's `moves` plus `play.commit`, `win`) and
  `PhasePrismPresenterTests.swift` (write first, on the kits): prepare seed 0, activate, one frame non-blank with the
  two backdrop probes "dark"; panel buttons choose chamber 1 and turn Phase + (digest changes as the core's);
  `PresenterChecks.moveAndBack`; the summary names level 1, its chambers, packets, target rings and traps and moves
  left; tiers 0 … 3 keep the digest (`drawTier(lookCount:)`); `PresenterChecks.forcedLitFallback` keeps the digest,
  switches to `PhasePrismGeometryDrawing` and declares no probe; deactivation and a memory warning leave zero live GL
  objects; `levelOneIsWonByItsCertifiedWitness` through C3 `witnessWin(… moves: "turns at least one dial", …,
  probeValues: PhasePrismPresenter.probeValues)` plus the first control `prism.phase [0, 1]`; suite
  `PhasePrismPresenterMemoryTests`: 12 open/close cycles through `PresenterChecks.memoryCycles`, growth under 2 MiB,
  bound applied only with `PHASE_PRISM_MEMORY_ISOLATED` (FR-R03G0810-004; SC-R03G0810-003). Fixture: seed 0, pp-001.
  Check: `sim27-presenter`, `sim26-presenter`, `memory` (T-024). Needs: T-010 (C3). — Verified 2026-12-11: PrismShellTest (kit with actionGap 1, lift C6, plan A20) and PhasePrismPresenterTests incl. PhasePrismPresenterMemoryTests; sim27-presenter-2 and sim26-presenter-2 exit 0 (29 presenter and fault tests each), memory exit 0 (growth -196584 < 2097152, isolated)
- [X] T-R03G0810-020 [P] [US1] (agent I) `PhasePrismFaultTests.swift` on `FaultChecks`: the shared bodies,
  `shaderFallbackAndRetry`, `twoFingerRelease`, `keyboardHandoff`, and one test per remaining GL-side fault kind of
  F001 … F050 (EGL context recreation, rapid pause/resume, memory warning mid-frame, rotation, tier change and the
  rest, as the archived cases name them), each named after its case ids, seed 0, on level (f − 1) mod 5 + 1, digest
  unchanged and the drawing recovered or a typed failure shown (FR-R03G0810-005). Assert: no test sleeps or reads a
  clock; every case id F001 … F050 appears in exactly one test name or its list. Check: `sim27-presenter`,
  `sim26-presenter` (T-024). Needs: T-019 (shell test types). — Verified 2026-12-11: PhasePrismFaultTests, every case id F001 ... F050 named once, all on pp-001 as Bessel Fountain's (plan A19), forwarder and pointer steps through C6; sim27-presenter-2 and sim26-presenter-2 exit 0
- [X] T-R03G0810-021 [P] [US1] (agent G) `PhasePrismPresenter.swift` per research R7 on the shared pieces unchanged
  (`LitEffectSlot<PhasePrismLitDrawing>` with B1's five frame steps and `requiresLitFrame` true, `WarmProgramSet`
  over the 18 programs of `PhasePrismShaders.programOrder` warmed in `setup`, `TierSnapshotCache`,
  `LevelSceneCacheSlot`, `PuzzleStatusMirror`, `PuzzlePanelScaffold` prefix "pp." with chamber and packet pickers as
  buttons and Phase −/+, Harmonic −/+, `PuzzleSummaryText` prefix "Phase Prism.",
  `GuideTutorialState<PrismTutorial>`, `PuzzleGuideWiring`, `PuzzleMessenger.sendMoves`, `PuzzleHintSearch`,
  `SingleViewHost.installInput` over `PhasePrismInputView`, refusal words from `PhasePrismInputMap.refusalText`;
  fallback to `PhasePrismGeometryDrawing` with no probe; every GL object released in `teardown` and `shedCaches`) and
  `PhasePrismExperience.swift` (`id` `r03-g08.phase-prism`, public `make(id:storage:reduceMotion:reduceFlashing:)
  -> any Experience`, internal `make` returning `ExperienceShell<PhasePrismPresenter>`) (FR-R03G0810-002, 004). No
  drawing, view, shader or core file changes. Check: T-024. Needs: T-012. — Verified 2026-12-11: PhasePrismPresenter.swift and PhasePrismExperience.swift installed unchanged from the draft; package-deps exit 0; first frame pp-001 with both backdrop probes, fallback declares no probe, memory warning 46 -> 16 live objects, zero after close
- [X] T-R03G0810-022 [US1] (lead) `Packages/ExperiencesRound03/Package.swift`: `PhasePrismExperience` and
  `PhasePrismExperienceTests` gain `.product(name: "VisualCoreExperienceHost", package: "VisualCoreRendering",
  condition: .when(platforms: [.iOS]))` (research R7; as `6fadcf2be`); no target or product added. Install T-018,
  T-030 (`PhasePrismScenarios.swift` holds `PhasePrismFrameProbes`, which the presenter's `probes` reads, as
  `BesselFountainPresenter.swift:578` does; analysis A12) and T-021. `--name package-deps` (`swift build
  --package-path Packages/ExperiencesRound03`) exit 0. Assert: the `Package.swift` diff touches only those two
  targets. Needs: T-017, T-018, T-021, T-030. — Verified 2026-12-11: Package.swift diff touches only PhasePrismExperience and PhasePrismExperienceTests (VisualCoreExperienceHost, iOS only); T-018, T-030 scenarios file and T-021 installed; package-deps exit 0
- [X] T-R03G0810-023 [US1] (lead) `scripts/phase_prism_regression.py` settings in Bessel Fountain's shape:
  `extra_runs=(("Presenter", "Fault"),)`, `memory_suites=("Memory", "PresenterMemory")`,
  `experience="r03-g08.phase-prism"`, the explicit `parts=` dropped (parts host, sim27, sim26, memory, stills,
  package), docstring naming R03-G08-10; `scripts/test_scripts.py` `PhasePrismRegressionTests` gains `EXPERIENCE`,
  `PRESENTER` (`PhasePrismExperienceTests/PhasePrismPresenterTests PhasePrismExperienceTests/PhasePrismFaultTests`),
  the package part and the two memory suites; `test_the_settings_have_no_presenter_run_and_no_package_part` becomes
  `test_the_settings_have_the_presenter_run_and_the_package_part` in Bessel Fountain's shape (parts with `package`,
  three simulator runs, the experience id, both memory suites, `TEST_RUNNER_PHASE_PRISM_MEMORY_ISOLATED=1`; analysis
  A4). Run before any simulator run that uses the settings (T-024). Check: `--name regression-settings` (`python3
  scripts/test_scripts.py PhasePrismRegressionTests`) exit 0; the full script tests run in T-038. Needs: T-017. — Verified 2026-12-11: settings in Bessel Fountain's shape (extra run Presenter+Fault, memory suites Memory+PresenterMemory, experience r03-g08.phase-prism, parts with package); test renamed; regression-settings exit 0 (8 tests)
- [X] T-R03G0810-024 [US1] (lead) Install T-019, T-020; in parallel `--name sim27-presenter` (`python3
  scripts/phase_prism_regression.py --only sim27`) and `--name sim26-presenter` (`--only sim26`) exit 0 (the
  presenter run included); then alone `--name memory` (`--only memory`, isolated) exit 0. Assert: 0 failures; the
  forced-fallback test declares no probe; zero live GL objects after each close; growth < 2,097,152 bytes over 12
  cycles; no golden still or pin changes (`git status --short` lists none) (SC-R03G0810-003). Needs: T-022, T-023,
  T-019, T-020. — Verified 2026-12-11: first attempt sim27-presenter / sim26-presenter exit 1 (23 staleTick failures: the kit sent several actions per engine step), fixed by lift C6 (plan A20, ExperienceShellKitGapTests 6 in shared-rendering-gap exit 0, earlier presenters unchanged: c6-earlier-sim27 exit 0, PROBE set equal); sim27-presenter-2 and sim26-presenter-2 exit 0 (4 + 210 + 140 + 29 tests), memory exit 0; no still or pin changed
- [X] T-R03G0810-025 [US1] (lead) Link and register: `project.yml` gains products `PhasePrismCore`,
  `PhasePrismScene`, `PhasePrismExperience` after the Bessel Fountain entries; `--name xcodegen` (`xcodegen
  generate`) exit 0; `ExperienceRegistry.swift`: the imports, `fileprivate static var phasePrism` (examples
  `[PhasePrismExperienceCore.schemaOneMigrationExample()]`, opening seed 0, the scenario manifest under `DEBUG ||
  VISUALCORE_AUTOMATION`) and `candidates = [phasePrism].compactMap { $0 }`, `all` unchanged; `AppModelTests.swift`
  line 138: the synthetic candidate id moves from `r03-g08.phase-prism` to `r03-g09.polar-waveglass` and the comment
  of lines 135–137 names R03-G09 and "R03-G01 … R03-G08 were or are real candidates" (research R1); the opening-seed
  set (lines 1279–1310) stays unchanged (X-R03-G08's follow-through adds Phase Prism; analysis A9); in the same commit
  `scripts/test_scripts.py`'s linked-products list (lines 1808–1816) gains `PhasePrismCore`, `PhasePrismScene`,
  `PhasePrismExperience` with the comment "Feature R03-G08-10: Phase Prism, a candidate until X-R03-G08", so no push
  between here and T-038 fails CI's script tests (analysis A14) (FR-R03G0810-001, 003). Assert: `git grep -n
  'r03-g08.phase-prism' Apps/VisualCore/Tests/Unit/AppModelTests.swift` finds nothing. Check: T-028. Needs: T-022, T-031
  (manifest). — Verified 2026-12-11: project.yml links PhasePrismCore/Scene/Experience after Bessel Fountain; xcodegen and xcodegen-2 exit 0; ExperienceRegistry candidate phasePrism (schema-1 example, seed 0, manifest under DEBUG || VISUALCORE_AUTOMATION), all unchanged; AppModelTests synthetic id r03-g09.polar-waveglass (git grep r03-g08.phase-prism finds nothing); linked-products list gains the three; app-build-for-testing and app-unit exit 0
- [X] T-R03G0810-026 [US1] (lead) `Catalog/registrations.json` entry (capabilities, `quality_tiers` `level-0` …
  `level-3`, palette hex colours from `PrismLookTable.standard`, content {`catalog_sha256` the curriculum digest,
  `levels` 100}, manifest path, `permissions` [], summary ≤ 300 characters); `python3 scripts/build_catalog.py`;
  the two fixture copies under `Packages/VisualCore/Tests/VisualCoreExperienceTests/Fixtures/Catalog/` updated to
  match; `RealCatalogTests.swift` registrations list (lines 215–229, not the integrated list of lines 60–79) gains
  `"r03-g08.phase-prism"` with the comment "R03-G08-10: a registered candidate until X-R03-G08." (R03-G07-10's
  wording, `605df945c`; analysis A15); `available` stays false (FR-R03G0810-006). `--name real-catalog` (`swift test
  --package-path Packages/VisualCore --filter Catalog`: RealCatalogTests, CatalogSearchTests and the fixture-catalog
  suites, as R03-G04-10 … R03-G06-10; analysis A7) exit 0. Assert: `Catalog/experiences.json` changes only the
  Phase Prism row's empty fields; `available` false. Needs: T-025. — Verified 2026-12-11: registration entry (5 capabilities <= 40 chars, level-0 ... level-3, palette of PrismLookTable.standard, catalog_sha256 eff12637..., 100 levels, manifest, permissions [], 261-char summary); build_catalog.py 100/50/50/57 available; fixtures byte-equal; RealCatalogTests list gains the id; real-catalog exit 0 (1 + 27 + 36 tests); available false (plan A21)
- [X] T-R03G0810-027 [P] [US1] (agent K) `PhasePrismCandidateTests.swift` (not in `all`; in `candidates` with a
  manifest and the schema-1 example, which restores to the fresh digest; `.refused(.notEntitled)` without the
  entitlement; available count unchanged without `-vcCandidates`) and `PhasePrism/PhasePrismUITests.swift` (launch
  `-vcCandidates -uitestEntitlement premium`, open Phase Prism by its accessibility identifier, wait for the
  first-frame probe, solve pp-001 with panel buttons only (Chamber 1, Phase +, Check), read "Solved", attach a
  screenshot; never a segmented picker or a timed drag) (FR-R03G0810-011; research R8). Check: `app-unit`, `app-ui`
  (T-028). Needs: T-001. — Verified 2026-12-11: PhasePrismCandidateTests and PhasePrismUITests installed; app-unit exit 0 (154 tests incl. 7 candidate tests); app-ui exit 0 (1 test: opens Phase Prism, solves pp-001 with Chamber 1, Phase +, Check, reads Solved)
- [X] T-R03G0810-028 [US1] (lead) Install T-027; `release_check.py`: `"n8": ["PhasePrismUITests"]` (key checked
  unused by grep) in `UI_CHUNKS` and `SERIAL_CHUNKS`; `xcodegen generate` again (new UI folder). `--name
  app-build-for-testing` (`APP --action build-for-testing --log-name pp-app-build`) exit 0; `--name app-unit` (`APP
  --action test-without-building --only-testing VisualCoreTests/PhasePrismCandidateTests
  VisualCoreTests/AppModelTests --log-name pp-app-unit`; the app has no CatalogSearchTests class, so naming one ran
  nothing: CatalogSearchTests runs in T-026's `real-catalog`; analysis A8) and `--name app-ui`
  (`--only-testing VisualCoreUITests/PhasePrismUITests --log-name pp-app-ui`) exit 0. Assert: the UI test ran (≥ 1
  test, not 0); the build-for-testing step's status read before the test errors (SC-R03G0810-001). Needs: T-024,
  T-025, T-026, T-027. — Verified 2026-12-11: release_check UI chunk n8 (unused before) in UI_CHUNKS and SERIAL_CHUNKS; xcodegen-2 exit 0; app-build-for-testing exit 0 (TEST BUILD SUCCEEDED); app-unit exit 0 (154 tests, 0 failures); app-ui exit 0 (1 test ran, 0 failures)

## Phase 4: User Story 2 — The verification runner can run Phase Prism's scenarios (P1)

**Independent test**: `verify_experiences.py --only r03-g08.phase-prism --dry-run` plans 141 scenarios with no
content shortfall; the host suite replays them twice.

- [X] T-R03G0810-029 [P] [US2] (agent F) `PhasePrismScenarioTests.swift` on `ArchivedScenarioChecks` (write first):
  141 scenarios with unique names in order (9 standard, `full-playthrough`, `hero`, `acceptance-01` … `-80`,
  `fault-01` … `-50`); titles from `PhasePrismScenarios.plan`; every entry's control among the 13 declared; every
  scenario replayed twice from seed 0 to its expected digests and outcome; `completion`, `full-playthrough` and the
  six iOS compatibility rows `level-solved` through C1 (`moveControls: ["prism.phase", "prism.harmonic"]`, noun
  "move", `commitLast: true`; `#expect(rows == 6)`); the Failure rows end open (no outcome) with the last entry
  refused `r03-g08.budgetExhausted`, never `level-failed`; `rejection` through C2 with required `harmonicLocked`,
  `badDirection`, `unknownControl`, `not-whole`, `nothingToUndo`, `nothingToRedo`, `locked`, `no-solution` (all
  `r03-g08.`-prefixed) and left out `fixedChamber`, `budgetExhausted`, `levelEnded`, `staleTick` with research R3a's
  reasons; manifest < 4 MiB; the committed file equals a regeneration, rewritten only with
  `UPDATE_SCENARIO_MANIFEST=1`; the schema-1 example restores to the fresh digest (SC-R03G0810-002). Check:
  `host-scenarios` (T-031). Needs: T-009 (C1, C2). — Verified 2026-12-11: PhasePrismScenarioTests installed from the draft unchanged; host-scenarios exit 0 (15 tests: 141 scenarios replayed twice, C1 six iOS rows, C2 rejection codes, Failure rows open on budgetExhausted, manifest < 4 MiB, schema-1 example restores)
- [X] T-R03G0810-030 [P] [US2] (agent E) `PhasePrismScenarios.swift` per contracts/api.md and research R3/R3a:
  `PhasePrismFrameProbes` (top-left and bottom-left backdrop, class "dark"); `plan` (R03-G08, "pp", the 80 seeds
  verbatim); `command` (`.chamber(c)` → `prism.phase [c, d]`, `.harmonic(packet: p)` → `prism.harmonic [p, d]`),
  `inverse`; nudge f (the first witness move) and nudge back f⁻¹; win via S1 `playWitness`; the iOS analog through
  C4 `stablySorted` by `[kind (harmonic 0, phase 1), index]` and B3 `orderedIfLegal` (else the witness order);
  sweep via B2 `sweepFirstPair`; the open-ended Failure (C5 `firstUnsolvedPair` over (f, f⁻¹), (f⁻¹, f), S2
  `sendAlternating` over the remaining budget, `play.commit` accepted and open, the pair's move once more); the
  rejection list of R3a; the injections `prism.phase [c, 2]`, `[c, 0.5]`, `[-1, 1]`, `[24, 1]`, `[n, 1]` and
  `prism.harmonic [m, 1]`; never `failOnFirstUnsolvedPair` or `spendAndFail` (FR-R03G0810-005). Installed by T-022
  (the presenter reads its `PhasePrismFrameProbes`; analysis A12). Check: T-022, T-031. Needs: T-009 (C4, C5, B2). — Verified 2026-12-11: PhasePrismScenarios.swift installed with T-022; host-scenarios exit 0; presenter probes read PhasePrismFrameProbes (sim27-presenter-2, sim26-presenter-2 exit 0)
- [X] T-R03G0810-031 [US2] (lead) Install T-029 after T-017 (T-030 is installed by T-022); generate
  `PhasePrism/scenario-manifest.json` with `env UPDATE_SCENARIO_MANIFEST=1 R3 --filter PhasePrismScenario`
  (`host-scenarios-write`); assert 141 scenarios, keys sorted, LF, < 4 MiB, no path or UUID; `git add` the new
  manifest (staged, so a diff can see it; analysis A13); `--name host-scenarios` (`R3 --filter PhasePrismScenario`)
  exit 0; `--name host-scenarios-rewrite` (the write again) exit 0; `--name host-scenarios-identical` (`git diff
  --exit-code -- Packages/ExperiencesRound03/PhasePrism/scenario-manifest.json`, working tree against the staged
  copy) exit 0. Then (after
  T-025) `--name runner-plan` (`python3 scripts/verify_experiences.py --only r03-g08.phase-prism --runtime 27
  --dry-run`) exit 0 listing 141 scenarios, and `--name content-audit` (`python3 scripts/verify_experiences.py
  --audits`) exit 0 (SC-R03G0810-002). Needs: T-017, T-018, T-029, T-030. — Verified 2026-12-11: host-scenarios-write exit 0 (141 scenarios, keys sorted, LF, 363819 bytes, no path or UUID), staged; host-scenarios, host-scenarios-rewrite, host-scenarios-identical exit 0; runner-plan exit 0 (Phase Prism planned with the runner's 9 scenarios; plan A21); content-audit exit 0

## Phase 5: User Story 3 — The package is accounted for by hash (P2)

**Independent test**: the check passes on the tree and fails a changed, a missing and an unlisted file by path.

- [X] T-R03G0810-032 [US3] (lead) `scripts/check_package_manifest.py`: one `EXPERIENCES` row `r03-g08.phase-prism`
  per research R5 (package `Packages/ExperiencesRound03/PhasePrism`, the scenario manifest, curriculum
  `Core/Resources/PhasePrismCurriculum.json`, `shader_source` `ExperienceTests/PhasePrismGoldenFrameTests.swift`,
  `shader_table` `pins`, the 20 names, output `docs/apps/phase-prism/package-manifest.json`) and its docstring; no
  regex change. `scripts/test_scripts.py` gains `PhasePrismPackageManifestCheckTests(RoundThreePackageManifestChecks)`
  (the real `pins` table gives 20 names; the local `let pins = GoldenManifest.alterationPins(…)` decoy is not read;
  dotted names read; the seven earlier rows keep their names; a changed byte, a deleted file, a new file and a pin
  mismatch each fail by path). `--name package-manifest-row` (`python3 scripts/test_scripts.py
  PhasePrismPackageManifestCheckTests`) exit 0 (FR-R03G0810-007, 008). Needs: T-017. — Verified 2026-12-11: check_package_manifest.py row r03-g08.phase-prism (pins table, 20 names); PhasePrismPackageManifestCheckTests; package-manifest-row exit 1 before the manifest existed (ordering), package-manifest-row-2 exit 0 (17 tests)
- [X] T-R03G0810-033 [US3] (lead) After the last Phase Prism source change: `--name package-manifest-write`
  (`python3 scripts/check_package_manifest.py --experience r03-g08.phase-prism --write`) exit 0; release-check step
  `package-manifest-r03-g08`; `--name package-manifest` (the check without `--write`) exit 0 reporting the file
  count (about 80), the curriculum digest and 20 pins; `--name regression-package` (`python3
  scripts/phase_prism_regression.py --only package`) exit 0 (SC-R03G0810-004). Needs: T-024, T-028, T-031, T-032. — Verified 2026-12-11: package-manifest-write exit 0 (83 files); release-check step package-manifest-r03-g08; package-manifest exit 0 (83 files, curriculum eff126375179, 20 shader pins); regression-package exit 0

## Phase 6: User Story 4 — The device campaign knows exactly what to run (P2)

**Independent test**: `check_device_rows.py --experience r03-g08.phase-prism` passes with 8 rows.

- [X] T-R03G0810-034 [P] [US4] (agent J) `docs/apps/phase-prism/device-rows.json` (schema 1 of feature 310; devices
  DEV1/2/3-R03-G08 on D1, D2, D3 in that order; rows PP-D1 … PP-D8 of Clarifications Q4 with `procedure`,
  `measurements`, `pass`, `gating`, `covers`, `owner_steps` (signing, trust and unlock as owner-only) and `status`
  "pending device campaign"; PP-D3's 30-minute stress session on D3 only; D3 never updated from iPadOS 26.5; scenarios
  the nine standard, `full-playthrough`, `hero`; coverage T-R03G0804-016, T-R03G0805-020, T-R03G0806-031,
  T-R03G0807-024, T-R03G0808-023, T-R03G0809-040 as data-model "Device row"; no `result`, no measured number) and
  `device-campaign.md` (FR-R03G0810-009). Check: `device-rows` (T-035). Needs: T-001. — Verified 2026-12-11: device-rows.json (DEV1/2/3-R03-G08, PP-D1 ... PP-D8 pending device campaign, no result or measured value, D3 stays on iPadOS 26.5) and device-campaign.md installed; device-rows exit 0
- [X] T-R03G0810-035 [US4] (lead) Install T-034; release-check step `device-rows-r03-g08`; `scripts/test_scripts.py`
  gains `PhasePrismDeviceRowsCheckTests(RoundThreeDeviceRowsChecks)` (real definition passes; a dropped covered
  task, a dropped row field, an unknown scenario, a `result` field and a measured value each fail by name);
  `--name device-rows` (`python3 scripts/check_device_rows.py --experience r03-g08.phase-prism`) exit 0 with 8 rows;
  `--name device-rows-tests` (`python3 scripts/test_scripts.py PhasePrismDeviceRowsCheckTests`) exit 0; `--name
  release-steps` (`python3 scripts/release_check.py --only package-manifest-r03-g08 device-rows-r03-g08`) exit 0
  (FR-R03G0810-010; SC-R03G0810-005). Needs: T-033, T-034. — Verified 2026-12-11: release-check step device-rows-r03-g08; PhasePrismDeviceRowsCheckTests; device-rows exit 0 (8 rows, 11 scenarios); device-rows-tests exit 0 (21 tests); release-steps exit 0 (2/2)

## Phase 7: User Story 5 — No device success is claimed (P3)

- [X] T-R03G0810-036 [US5] (lead) The R03-G08 device gates stay pending (`python3 scripts/migration_ledger.py
  status`); no file under `docs/apps/phase-prism/`, README or `docs/automatedtesting.md` states a device result (`git
  grep -nE '"result"|measured|passed on (D1|D2|D3|device)'` over them is empty); `--name no-device-claims` (`python3
  scripts/check_device_rows.py --experience r03-g08.phase-prism`) exit 0 (SC-R03G0810-008). Needs: T-035. — Verified 2026-12-11: ledger status shows R03-G08-10 ready and no R03-G08 device gate recorded; the grep finds nothing under docs/apps/phase-prism; in README.md and docs/automatedtesting.md it finds only 'measured' in earlier entries' host and simulator method text (README rows A11, A19, A24, R03-G04, R03-G05, docs lines 8, 75, 475), no device result; no-device-claims exit 0
- [ ] T-R03G0810-037 [device] After ImplementationLock-100 (`guard-device` passes): run PP-D1 … PP-D8 on D1, D2, D3
  in order (the stress session on D3 only; D3 stays on iPadOS 26.5); signing, trust, unlock and every handling step
  are [owner] and recorded as BLOCKED_OWNER_ACTION when not done; evidence ids DEV1-R03-G08, DEV2-R03-G08,
  DEV3-R03-G08. Not part of this gate's record.

## Phase 8: Polish and cross-cutting

- [X] T-R03G0810-038 (lead) `--name script-tests` (`python3 scripts/test_scripts.py`) exit 0, run alone (no
  run-check, tick or other writer of `.autonomy/migration` meanwhile; no agent `swift test`); the linked-products
  list already names the three products (edited with `project.yml` in T-025; analysis A14). Needs: T-023, T-025,
  T-032, T-035. — Verified 2026-12-11: script-tests exit 0 run alone (1342 tests, ledger tree unchanged 7d92d3a54cf642a2); the linked-products list names the three Phase Prism products
- [X] T-R03G0810-039 (lead) `--name phase-prism-regression` (`python3 scripts/phase_prism_regression.py`) exit 0 with
  host, sim27, sim26, memory, stills and package PASS (each simulator run < 540 s; split by `--only` if near); the
  seven earlier commands `--only host`: `--name fountain-regression`, `locksmith-regression`, `spires-regression`,
  `archipelago-regression`, `prism-regression`, `ripple-regression`, `helix-regression` exit 0, one at a time.
  Needs: T-033, T-038. — Verified 2026-12-11: Phase Prism parts each PASS as their own run-check: phase-prism-host, phase-prism-sim27 and phase-prism-sim26 (4 golden + 210 + 155 incl. PhasePrismScenarioTests + 29 presenter and fault tests; stills unchanged), memory, phase-prism-stills, regression-package; fountain-, locksmith-, spires-, archipelago-, prism-, ripple-, helix-regression --only host exit 0, one at a time
- [X] T-R03G0810-040 (lead) Earlier package manifests: `--name helix-package`, `ripple-package`, `prism-package`,
  `archipelago-package`, `spires-package` (each `python3 scripts/check_package_manifest.py --experience
  r03-g0N.<game>`) exit 0 with no rewrite; GL's and BF's pass as written in T-015 / T-016 (`locksmith-package`,
  `fountain-package`). Assert: `git diff` of these five manifests since T-002 is empty. Needs: T-017. — Verified 2026-12-11: helix-package, ripple-package, prism-package, archipelago-package, spires-package exit 0 with no rewrite; locksmith-package-2 and fountain-package-2 exit 0; git diff since d6b625740 touches only the Gradient Locksmith and Bessel Fountain manifests (T-015, T-016) and adds Phase Prism's
- [X] T-R03G0810-041 (lead) `--name ci-local-a` (`R3 --filter
  'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'`) and `--name ci-local-b` (`R3 --filter
  'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'`) exit 0, each in its own foreground call (never a
  trailing `&`); `--name vc-host-all` (`swift test --package-path Packages/VisualCore`) exit 0 (SC-R03G0810-007).
  Needs: T-031, T-017. — Verified 2026-12-11: ci-local-a exit 0, ci-local-b exit 0 (Phase Prism half incl. 122 + 92 swift-testing tests), vc-host-all exit 0 (738 + 45 + 115 tests, 0 failures), each its own run in one background chain, never a trailing &
- [X] T-R03G0810-042 (lead) VisualCore and VisualCoreRendering changed (C1 … C5): the seven-step reference regression
  in two chunks, `--name reference-1` (`python3 scripts/release_check.py --only reference-engine-xcframework
  reference-build-projectm-ios-sim reference-clean`) and `--name reference-2` (`--only
  reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`) exit 0. Needs: T-012. — Verified 2026-12-11: reference-1 exit 0 (3/3: engine xcframework, projectM iOS simulator build, clean) and reference-2 exit 0 (4/4: ANGLE rendering tests and projectM reference on iOS 27 and 26)
- [X] T-R03G0810-043 (lead) App rerun only if an app-linked source changed after T-028 (no rerun on an unchanged
  tree): `--name app-build-for-testing-2`, `app-unit-2`, `app-ui-2` as T-028 on sim-27.2 (iOS 26 app runs wait for
  X-R03-G08); otherwise record "unchanged since T-028" with the tree comparison in the tick. Needs: T-033. — Verified 2026-12-11: unchanged since T-028: git diff c8e420fd7..HEAD -- Packages Apps project.yml is empty (only the two package READMEs changed in the working tree, not compiled); no app rerun
- [X] T-R03G0810-044 (lead) Documents: `README.md` R03-G08 row and date (R03-G08-10: a registered premium candidate
  until X-R03-G08, 141 scenarios, package manifest, device rows PP-D1 … PP-D8 pending; lifts C1 … C5);
  `Packages/VisualCore/README.md` (C1, C2, C4, C5 and adopters) and `Packages/VisualCoreRendering/README.md` (C3);
  `docs/automatedtesting.md` lesson (the copy check's C1 … C5 and their byte-identical adoption; the open-ended
  Failure analog for a game with no `level-failed`; the `pins` table row; the synthetic candidate move) and its
  date; `--name docs` (`python3 scripts/validate_docs.py`) and `--name docs-steering` (`python3
  scripts/validate_autocreator.py`) exit 0 (FR-R03G0810-012). Needs: T-039 … T-042. — Verified 2026-12-11: README R03-G08 row (R03-G08-10 sentence: candidate, 29 presenter and fault tests, 141 scenarios, 83-file package manifest, 20 pins, PP-D1 ... PP-D8 pending, lifts C1 ... C6) and lock spec link; Packages/VisualCore/README.md (C1, C2, C4, C5) and Packages/VisualCoreRendering/README.md (C3, C6); docs/automatedtesting.md lesson and Last updated; docs exit 0 (560 dossiers), docs-steering exit 0
- [X] T-R03G0810-045 (lead) `/speckit-converge`, then `/speckit-implement` on what it appended, again until nothing
  is appended. Needs: T-044. — Verified 2026-12-11: converge round 1 appended T-048 ... T-050 (C6 evidence), implement round 2 ticked them, converge round 2 appended nothing (converged)
- [X] T-R03G0810-046 (lead) `--name catalog-check` (`python3 scripts/build_catalog.py --check`) exit 0 as the last
  closing check, after any `planning_index.py build`. Needs: T-045. — Verified 2026-12-11: catalog-check exit 0 (runtime catalog, 0 problems), the last closing check; no planning_index build since
- [X] T-R03G0810-047 (lead) `gh run list` shows the latest `ci` run of this gate's commits completed `success`
  (fix any failure first); seal and record R03-G08-10 (`migration_ledger.py`), commit, `prepush_scan.py`, push to
  `origin main`; then `next`. Needs: T-046. — Verified 2026-12-11: gh run list shows ci run 48775378664 on df51e627b (the gate's last commit) completed success; sealed and recorded

## Dependencies

- T-001 → T-002 → Phase 2. Agents A, B, C (T-003 … T-008) in parallel → T-009 (with B2's edit), T-010 → T-011,
  T-012. L, M (T-013, T-014) drafted against the contract → T-015 → T-016 → T-017 (checkpoint).
- US1: T-018 … T-021 drafted any time after their `Needs`; T-022 needs T-017, T-018, T-021, T-030; T-023 needs T-017;
  T-024 needs T-019, T-020, T-022, T-023; T-025 needs T-031's manifest; T-026 → T-028; T-027 → T-028.
- US2: T-029, T-030 drafted against the contract (T-030 installed by T-022); T-031 needs T-017 (seven manifests
  identical first), T-018, T-029, T-030; its runner steps need T-025.
- US3: T-032 after T-017; T-033 after the last source change (T-024, T-028, T-031). US4: T-034 any time; T-035
  needs T-033 (both release steps). US5: T-036 after T-035; T-037 waits for ImplementationLock-100.
- Polish: T-038 → T-039; T-040 … T-042 after Phase 2 and US2; T-043 after T-033; T-044 → T-045 → T-046 → T-047.
- One writer per file: every shared file (`Package.swift`, `project.yml`, the registry, `AppModelTests.swift`,
  `RealCatalogTests.swift`, the catalog and its fixture copies, `ScenarioScript+Pairs.swift`, the scripts, the API
  baseline, every manifest and document) is the lead's; each agent's files are its alone.

## Parallel examples

- Wave 1 (six agents): A (T-003, T-004), B (T-005, T-006), C (T-007, T-008), E (T-018, T-030), F (T-029),
  J (T-034).
- Wave 2 after T-012 (three agents): L (T-013), M (T-014), G (T-021); the lead installs L, then M, alone.
- Wave 3 after G's draft (three agents): H (T-019), I (T-020), K (T-027).
- Lead overlaps: T-002's simulator baselines while wave 1 drafts; T-015's sim-27.2 and sim-26.5 runs in parallel;
  T-032 while T-024's simulator runs compile nothing new; T-026 while app tests build. Verify-style runs never
  overlap; no source edit while a run compiles the working tree; host runs never with a trailing `&`.

## Implementation strategy

Shared pieces first: C1 … C5 with their tests, B2 on C5, then Locksmith and Fountain adopted one at a time and proven
byte-identical in manifests, probes and package hashes on both runtimes. Then MVP US1 (the presenter on simulators,
the candidate in the app), with US2's manifest generated just before the registry needs it. US3 and US4 close the
packaging once every source is final; US5 and the closing checks (script tests, regressions, CI halves, reference
regression, documents, converge, catalog check last) seal the gate.

## Phase 9: Convergence

- [X] T-R03G0810-048 (lead) Re-attest the public API after lift C6: `--name api-baseline-2` (`python3
  scripts/check_public_api.py`) and `--name api-documented-rendering-2` (`python3 scripts/check_documented_api.py
  --sources Packages/VisualCoreRendering/Sources/VisualCoreExperienceHost`) exit 0 on the current tree (the earlier
  attestations predate C6's four declarations) per FR-R03G0810-012, plan A20 (partial) — Verified 2026-12-11: api-baseline-2 exit 0 (6332 declarations, 0 undocumented, matches the baseline incl. C6) and api-documented-rendering-2 exit 0 on the current tree
- [X] T-R03G0810-049 (lead) Run the whole `VisualCoreExperienceHostTests` target after C6: `--name
  shared-rendering-all-sim27` and `--name shared-rendering-all-sim26` (`python3 scripts/xcodebuild_package.py
  --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --action test --destination
  sim-27.2|sim-26.5 --only-testing VisualCoreExperienceHostTests`) exit 0 with 0 failures per FR-R03G0810-012,
  SC-R03G0810-006 (partial) — Verified 2026-12-11: shared-rendering-all-sim27 and shared-rendering-all-sim26 exit 0 (VisualCoreExperienceHostTests whole: 195 XCTest + 47 swift-testing tests, 0 failures each)
- [X] T-R03G0810-050 (lead) Prove the five other earlier games unchanged under C6: `--name c6-others-sim27` (the
  presenter and fault suites of Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago and Color
  Alchemy Spires on sim-27.2) exit 0, each suite's test count equal to its last sealed run and its PROBE lines equal
  as sorted sets to a run of the same suites at the commit before C6 (`b9f29fe47`) or to the sealed logs where the
  suites and kits are unchanged since, per SC-R03G0810-006, plan A20 (partial) — Verified 2026-12-11: c6-others-sim27 exit 0 (presenter and fault suites of Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy Spires: 24/25/25/26/26 tests, 10 suites); the same suites at b9f29fe47 (packages extracted outside the repo, run unattested) give equal counts, suites and 13 PROBE lines; c6-others-compare exit 0 (diff of the two extracted summaries, 28 lines each)
