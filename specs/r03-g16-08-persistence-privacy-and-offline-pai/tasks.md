# Tasks: R03-G16-08 — Color Vaults: Persistence, privacy and offline paid completion

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/lifts.md](contracts/lifts.md), [contracts/persistence.md](contracts/persistence.md),
[quickstart.md](quickstart.md), [checklists/persistence.md](checklists/persistence.md) (35 of 35)

**Format**: `- [ ] T-R03G1608-NNN [P?] [USn?] (writer) title`, then Files, Work, Expected, Check, Requirements and
Depends on. `[P]` can be drafted in parallel with the other writers' open tasks (different files); `[USn]` names the
user story of spec.md; the writer is the lead or one agent A … D.

**No device and no owner tasks.** Termination and relaunch, and completion in airplane mode, on D1 → D2 → D3 belong to
the device campaign after ImplementationLock-100. No argv here names a physical destination. iOS 26.5 runs of this game
are X-R03-G16's; the two iOS 26 steps of row 21 belong to the shared reference regression.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G16-08 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Run-checks; each argv is copied from there, and rows 28 and 36 are written out.
  - One line is longer than 120 characters: the filter of row 17b is a single argument and is not broken.
  - Argument lists only: no shell wrapper, pipe or redirection. Relative paths only. The `|` in a quoted `--filter`
    value is alternation inside one argument; the plan's table writes it `\|`.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except rows 42 to 44 (`--timeout 900`).
  - **Retries:** a rerun takes the next free `-rN`, and a failed record stays. Rows 27 and 28 are `cv-save-1` and
    `cv-save-2`; if their digests differ, the next pair is `cv-save-3` and `cv-save-4`. `build-r2`,
    `nine-not-opted-in-r2` and `docs-r2` are planned names, so their reruns start at `-r3`. A rerun of rows 34 to 36
    gives its `--result-name` the same suffix.
- **A filter without a match also exits 0.** Each tick quotes the number of tests from the log:

  | Row | Tests | Row | Tests |
  |---|---|---|---|
  | 2 `baseline-cv` | 185 in 13 suites | 24 `cv-core-earlier` | 208 in 16 suites |
  | 4 `lift-tick` | 40 in 2 suites | 27, 28 `cv-save-1`, `-2` | 35 in 2 suites |
  | 5 `lift-guide` | 64 in 3 suites | 29 `cv-save-pinned` | 37 in 2 suites |
  | 10 `polar-host` | 79 in 6 suites | 32 `ci-mirror-f` | 208 core, 162 scene |
  | 17a, 17b `nine-host-a`, `-b` | 12 and 15 suites | 35 `persist-27` | 58 in 5 suites |
  | 23 `cv-core` | 23 in 3 suites | 36 `stills-27` | 2 |

  The counts follow from the lists of test names below and from today's files. Counts of other gates' files are read
  again before the run. A test added or removed at implement changes its number here first.
- **Other rows whose exit code proves little:** 7 (it accepts a removal: read the numstat), 9 and 30 (only a compiled
  file can warn: count the objects), 16 and 33 (read the printed paths), 27 and 28 (compare the digests, read the time),
  32 (read the seconds), 45 (it only lists runs).
- **Never start a run in parallel with the edit it depends on.** A run starts after the edit is saved and its own check
  is read; nothing under `Packages/` is edited while a run compiles the working tree. No host test runs beside a
  simulator run or the reference regression.
- **Ticks:** a box is ticked only after `exit=0` was read in the record, in a separate step. The tick names the date,
  the checks and every count as the log prints it. An agent's report is never evidence. No tick, run-check or ledger
  write happens while script tests of any gate run.
- **Placeholders:** `<base>` is the commit before W1 (the parent of the lift commit), `<export>` a `git archive HEAD`
  export outside the documents folder, `<clone>` a fresh clone there (point P3). The real relative paths stand only in
  the attested argv. When a `<base>` row (15, 22, 25, 38, 39) shows a change of another gate, the rule of plan.md
  §Run-checks holds.
- **Paths:** `VC` is `Packages/VisualCore/Sources`, `VCT` is `Packages/VisualCore/Tests`, `R3` is
  `Packages/ExperiencesRound03`, `CV` is `R3/ColorVaults`. Argvs are written in full.
- **Order:** tests are drafted before or together with the code they prove, from the contract. Drafting may run in
  parallel; installs never do (windows W1 to W5, one after the other).
- **Before each install** `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing, and
  `git status --short Packages` shows no foreign file that the build would read half done.
- **Commits**, in this order: lift, adopt, core, scene, pins, experience, stills, docs, close. Explicit paths, no
  trailers. `scripts/tick_task.py` commits the whole tree, so ticks go into the commit of their step by hand.
- **Pushes are no condition for any task:** push when allowed, after a visible pass of `prepush_scan.py`. The commits
  scene to experience stay local until row 34 has passed (point P2).
- **Later code commits** repeat: rows 4 to 9 and 18 to 21 when a VisualCore source changes; rows 10 to 14 when Polar
  Waveglass changes; rows 23, 24, 29, 30 and 32 when a Color Vaults source or test changes; rows 34 and 35 in a new
  export when row 35 compiles the file, and rows 36 and 37 when the still test or the drawing's input changes.
- **Rules for every file:** Swift 6 strict concurrency; `///` docs with range, cost and determinism; plain `catch`
  around typed throws; loops instead of nested literals in tests; no clock (but the printed save time), random source,
  absolute path, e-mail- or UUID-shaped literal; iOS code in `#if os(iOS)`; no searched tracking name in shipped code.

### Ownership (one writer per file, as in plan.md §Source Code)

| Writer | Files | Tasks |
|---|---|---|
| Lead | `R3/Package.swift`; `docs/api/visualcore-public-api.txt`; `docs/apps/polar-waveglass/package-manifest.json`; `docs/apps/color-vaults/stills-persistence/ios27/`; the pin values; `README.md`; `docs/automatedtesting.md`; this spec directory; every run and commit | T-001, T-002, T-007, T-009, T-010, T-029 … T-041 |
| Agent A | the five VisualCore sources of the lifts; Polar Waveglass's two sources; `CV/SceneTests/ColorVaultsExperienceCoreTests.swift` | T-005, T-006, T-008, T-016, T-017, T-022, T-026 |
| Agent B | the five VisualCore test files of the lifts; `CV/SceneTests/ColorVaultsSaveTests.swift`; `CV/SceneTests/Fixtures/save-fixtures.json` | T-003, T-004, T-014, T-020, T-021, T-024, T-027 |
| Agent C | `CV/Core/ColorVaultsSolutions.swift`; `CV/Core/ColorVaultsPlay.swift`; `CV/Scene/ColorVaultsSave.swift`; `CV/Scene/ColorVaultsExperienceCore.swift` | T-011, T-013, T-015, T-018 |
| Agent D | `CV/CoreTests/ColorVaultsPlayRestoreTests.swift`, `ColorVaultsSolutionsTests.swift`, `ColorVaultsPrivacyAuditTests.swift`; `CV/ExperienceTests/ColorVaultsPersistenceStillTests.swift` | T-012, T-019, T-023, T-025, T-028 |

- No agent tests its own source: B tests A's lifts, D and B and A test C's files. Test writers work from the contract
  and do not receive the source draft.
- Agents draft outside the repository, hand each file over separately, and never build, run tests, commit or push. After
  the install a file is the lead's.
- **Shared with other open gates:** `R3/Package.swift` (own hunk only, `git diff` read before each build);
  `Packages/VisualCore` with its API baseline (one lifting gate at a time); `README.md` and `docs/automatedtesting.md`
  (own hunks; `README.md` staged as a blob, never with `git add` or `git commit -a`).
- **Not touched:** `CV/Experience`, `CV/Core/Resources`, every other file of `CV/Core` and `CV/Scene`, every existing
  Color Vaults test file; all files of the nine integrated games but Polar Waveglass's two sources and its manifest;
  `Packages/VisualCoreRendering`; `VisualCorePersistence` and `VisualCoreStore`; `Apps/`; `project.yml`;
  `Catalog/registrations.json`; the earlier stills; `.github/workflows/ci.yml` (unless row 32 is above 432 s);
  `Vendor/angle`; `External/projectm-ios`. No `xcodegen generate` runs.

### Fixtures and pins (deterministic; nothing is random)

- The stored curriculum with its 100 witnesses; the six progress fixtures of R03-G16-07; `save-fixtures.json` with 14
  states, 4 bases, 6 migrations and 57 malformed saves. `CoreDriver` raises the tick by 1 for every action. Seeds 1, 2
  and 3 in the conformance test only prove that a seed changes nothing.
- **Pin rule:** the 28 digests start as `PIN`. The lead writes them only after rows 27 and 28 exited 0 on one tree and
  printed the same 28 lines. The model's values in data-model.md are predictions and are never copied in.
- **End-to-end scenario:** witness turns → experience core → payload → restore → same digest → still, on the host up to
  the digest and on the iOS 27.2 simulator to the PNG.


## Phase 1: Setup

- [X] T-R03G1608-001 (lead) Baselines, before any install.
  - Files: none.
  - Work: read `git status`, the open gates that touch `Packages/VisualCore`, and the group that holds `ColorVaults` in
    `.github/workflows/ci.yml`. Run the planning model again from a scratch copy (a shell step, no evidence).
  - Expected: row 1 prints nothing (at tasks time it does); row 2 has 185 tests in 13 suites; row 3 prints 6,592
    declarations, 0 undocumented. The model ends with `checks-failed=0`, 131 lines.
  - Check: `baseline-shared` (row 1): `git diff --exit-code --stat def7a1188 -- Packages/VisualCore
    Packages/VisualCoreRendering docs/api Packages/ExperiencesRound03/PolarWaveglass`.
  - Check: `baseline-cv` (row 2): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsCoreTests`.
  - Check: `api-before` (row 3): `python3 scripts/check_public_api.py`.
  - Requirements: none (setup).
  - Depends on: —. — Verified 2026-12-26: baseline-shared prints nothing; baseline-cv 185 tests in 13 suites; api-before
    6,592 declarations, 0 undocumented; the model from a scratch copy: 131 lines, checks-failed=0; ColorVaults stands in
    CI group 'ColorVaults'
- [X] T-R03G1608-002 (lead) Agent briefs and the frozen names.
  - Files: contracts/lifts.md, contracts/persistence.md (only a name that is missing there).
  - Work: each agent gets both contracts, data-model.md, its files, its test names and one list of the names that cross
    agents.
    - A owns the five VisualCore signatures and the two session cases of contracts/lifts.md; C owns every name of
      contracts/persistence.md, `VaultJudgement.unmatched(canonicalText:)` included.
    - B owns the test helper `ColorVaultsSaveStates` in `ColorVaultsSaveTests.swift`, which A's tests call: `static func
      state(_ name: String) async throws -> ColorVaultsNamedState` (fields `name`, `driver`, `isExtra`), `static let
      names: [String]` (the 14), `static func catalog() throws -> ColorVaultsCurriculum`, `static func editedSave(_
      name: String, sets: [(path: [String], value: Any)]) async throws -> Data` (point P5).
    - The driver is the shared `CoreDriver`; its call form is copied from `PolarWaveglassSaveTests.swift` into the
      brief.
  - Expected: every cross-agent name has one owner, one label form and one `throws` form. No run-check.
  - Requirements: none (setup).
  - Depends on: T-R03G1608-001. — Verified 2026-12-26: one brief for writers A to D with the frozen names, owners and
    limits; no name was missing in the contracts

## Phase 2: Foundational — the two lifts, Polar Waveglass and the action roles (windows W1 and W2)

Every story needs the lifts. The action roles of T-011 come here too, because the shared save cannot be compiled for
Color Vaults without them (point P1).

- [X] T-R03G1608-003 [P] (agent B) Tests of lift L1, the optional last tick.
  - Files: `VCT/VisualCoreSimulationTests/PlayRestoreCheckTests.swift`,
    `VCT/VisualCoreExperienceTests/PuzzleSavePartsTests.swift` (additions only).
  - Work: six new tests, written from contracts/lifts.md §L1.
    - `PlayRestoreCheckTests`: `anAbsentTickNeedsNoMovesAndAnOpenPlay`; `anOpenPlaysTickIsAtLeastItsMovesLessOne`;
      `aJudgedPlaysTickIsAtLeastItsMoves`; `extremeTicksAndMovesNeverTrap` (−1, `Int.max`, `Int.min`, negative moves).
    - `PuzzleSavePartsTests`: `anOptionalTickRoundTripsThroughJSON` (nil, 0, `Int.max`; nil gives `null`);
      `everyOtherTickValueIsDamaged` (missing, true, "0", 0.5, 1.0).
  - Expected: they do not compile before T-005 is installed and pass in T-007.
  - Requirements: FR-R03G1608-002, FR-R03G1608-012.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: installed in bf14fb4f7; lift-tick 13 + 27 = 40 tests, six of them
    new
- [X] T-R03G1608-004 [P] (agent B) Tests of lift L2, the guide records.
  - Files: `PuzzleSessionTests.swift`, `PuzzleCorePartsTests.swift`, `PuzzleExperienceCoreTests.swift` in
    `VCT/VisualCoreExperienceTests` (additions only).
  - Work: nine new tests, one for each line of the table in contracts/lifts.md §L2.
    - `PuzzleSessionTests`: `guideCardRecordsTheOpenLevelOnce`; `guideCardWithoutTutorialOrCardChangesNothing`;
      `guideStepOnlyGrows`; `guideRecordsAreRefusedWhileWatching`; `guideRecordsKeepLadderTraceAidedAndMoves`.
    - `PuzzleCorePartsTests`: `guideControlsAreTheCardThenTheStep`.
    - `PuzzleExperienceCoreTests`: `recordsGuideIsFalseByDefault` (the list stays the 12 of today);
      `anOptedInCoreAppendsTheTwoGuideControls` (14, today's list as prefix); `anUndeclaredGuideControlIsUnknown`
      (`action.unknown-control`, digest unchanged).
  - Expected: no existing test is edited; all pass in T-007.
  - Requirements: FR-R03G1608-006, FR-R03G1608-012.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: installed in bf14fb4f7; lift-guide 64 tests in 3 suites, nine of
    them new
- [X] T-R03G1608-005 [P] (agent A) Lift L1.
  - Files: `VC/VisualCoreSimulation/PlayRestoreCheck.swift`, `VC/VisualCoreExperience/PuzzleSaveParts.swift`.
  - Work: `tickIsPossible(_:movesSpent:isOpen:)`, `tickValue(_:)` and `tick(_:codes:)` exactly as in contracts/lifts.md
    §L1, with `///` docs.
    - Literal rule: nil only when `movesSpent` is 0 and the play is open; otherwise the tick is ≥ 0 and ≥ `movesSpent`
      − 1 (open) or ≥ `movesSpent` (judged). `movesSpent` below 0 gives false, checked before the subtraction.
  - Expected: the existing `countersInRange` and `status` are not changed; T-003's tests pass.
  - Requirements: FR-R03G1608-002, FR-R03G1608-012.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: installed in bf14fb4f7; lift-tick exit 0; countersInRange and
    status unchanged
- [X] T-R03G1608-006 [P] (agent A) Lift L2.
  - Files: `PuzzleSession.swift`, `PuzzleCoreParts.swift`, `PuzzleExperienceCore.swift` in `VC/VisualCoreExperience`.
  - Work: `guideControls(finishedStep:)`, the requirement `recordsGuide` with the default false, the `controls` default,
    and the two cases of `apply(control:values:move:)` as in contracts/lifts.md §L2.
    - Literal rules: `guide.card` has no value, `guide.step` is 0 … `finishedStep`; both stand after the tail; the
      stored step is the larger of the old and the new one; a card is recorded only while `settings.tutorial` is true;
      both are `<prefix>.watching` while watching; nothing to record is accepted.
    - The two file headers that list the controls are updated. The comment at `PuzzleSession.swift:79` that says the
      fingerprint covers the tick is corrected if it still stands.
  - Expected: no other line of the session changes; T-004's tests pass.
  - Requirements: FR-R03G1608-006, FR-R03G1608-012.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: installed in bf14fb4f7; lift-guide exit 0; the comment on the
    fingerprint is corrected
- [X] T-R03G1608-007 (lead) W1: install both lifts, update the API baseline, commit "lift".
  - Files: the ten files of T-003 to T-006; `docs/api/visualcore-public-api.txt`.
  - Work: install; rows 4, 5, 6; row 7; read `git diff --numstat -- docs/api/visualcore-public-api.txt`; row 8.
    - Before row 9 remove the `VisualCoreSimulation*.build` and `VisualCoreExperience*.build` folders of
      `.build/typecheck-vc`; afterwards count the new object files, since only a compiled file can warn.
    - One commit holds sources, tests and baseline. `<base>` is its parent; its hash is written into the tick.
  - Expected: row 4 has 40 tests (34 and 6), row 5 has 64 (55 and 9), all by the lists of T-003 and T-004; row 6 passes;
    row 7 adds about 5 or 6 lines and the numstat shows 0 deleted; row 9 shows no warning in the five sources.
  - Check: `lift-tick` (row 4): `timeout 540 swift test --package-path Packages/VisualCore --filter
    '(PlayRestoreCheck|PuzzleSaveParts)Tests'`.
  - Check: `lift-guide` (row 5): `timeout 540 swift test --package-path Packages/VisualCore --filter
    '(PuzzleSession|PuzzleCoreParts|PuzzleExperienceCore)Tests'`.
  - Check: `vc-host` (row 6): `timeout 540 swift test --package-path Packages/VisualCore`.
  - Check: `api-update` (row 7): `python3 scripts/check_public_api.py --update`.
  - Check: `api-after` (row 8): `python3 scripts/check_public_api.py`.
  - Check: `type-scan-vc` (row 9): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Requirements: FR-R03G1608-006, FR-R03G1608-012.
  - Depends on: T-R03G1608-003, T-R03G1608-004, T-R03G1608-005, T-R03G1608-006. — Verified 2026-12-27: lift bf14fb4f7
    (base 8c8dfb746); lift-tick 40, lift-guide 64, vc-host exit 0; api-update +5 lines, 0 deleted, api-after 6,597
    declarations, 0 undocumented; type-scan-vc from removed module folders, no slow expression
- [X] T-R03G1608-008 [P] (agent A) Polar Waveglass adopts L1.
  - Files: `R3/PolarWaveglass/Core/PolarWaveglassPlay.swift` (the block at `:441-448`),
    `R3/PolarWaveglass/Scene/PolarWaveglassSave.swift` (`:132`, `:155-162`).
  - Work: the three replacements of the table in contracts/lifts.md §L1, and the sentence of a `///` text or header that
    describes the private rule. The read of the tick stays between the `damaged` guards and the outcome's `invalidPlay`.
  - Expected: nothing else changes; no test, fixture, pin, control or code is edited.
  - Requirements: FR-R03G1608-012.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: installed in 03ce89613; the three contract replacements and their
    doc lines
- [X] T-R03G1608-009 (lead) W2: install the adoption, prove the nine games unchanged, commit "adopt".
  - Files: the two files of T-008; `docs/apps/polar-waveglass/package-manifest.json` (row 13 writes it).
  - Work: row 13 runs before the commit, so the manifest is in the same commit. Then rows 10 to 12 and 14 to 17b; rows
    17a and 17b run one after the other.
    - Row 16 prints nine paths and exits 0 for any number, so the paths are read.
  - Expected: row 10: 79 tests in 6 suites (9, 9, 4, 18, 14 and 25 by a count of `@Test` lines); rows 11 and 12 print
    "equal"; row 14 names 2 allowed changes; row 15 prints nothing; row 16 prints exactly the nine cores; row 17a has 12
    suites, row 17b 15.
  - Check: `polar-host` (row 10): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'PolarWaveglass(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`.
  - Check: `polar-save-pins` (row 11): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassSaveTests.swift 361 374`.
  - Check: `polar-state-pins` (row 12): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassExperienceCoreTests.swift 60 73`.
  - Check: `polar-manifest-write` (row 13): `python3 scripts/check_package_manifest.py --experience
    r03-g09.polar-waveglass --write`.
  - Check: `polar-manifest-since` (row 14): `python3 scripts/check_package_manifest.py --experience
    r03-g09.polar-waveglass --since <base> --allow
    Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPlay.swift
    Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassSave.swift`.
  - Check: `nine-unedited` (row 15): `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/HarmonicHelix
    Packages/ExperiencesRound03/RippleClockwork Packages/ExperiencesRound03/PrismSymphony
    Packages/ExperiencesRound03/HarmonicArchipelago Packages/ExperiencesRound03/ColorAlchemySpires
    Packages/ExperiencesRound03/BesselFountain Packages/ExperiencesRound03/GradientLocksmith
    Packages/ExperiencesRound03/PhasePrism Packages/ExperiencesRound03/PolarWaveglass
    ':(exclude)Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPlay.swift'
    ':(exclude)Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassSave.swift'`.
  - Check: `nine-not-opted-in` (row 16): `git grep -L recordsGuide --
    'Packages/ExperiencesRound03/*/Scene/*ExperienceCore.swift'`.
  - Check: `nine-host-a` (row 17a): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    '(HarmonicHelix|RippleClockwork|PrismSymphony|HarmonicArchipelago)(Save|ExperienceCore|PrivacyAudit)Tests'`.
  - Check: `nine-host-b` (row 17b): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    '(ColorAlchemySpires|BesselFountain|GradientLocksmith|PhasePrism|PolarWaveglass)(Save|ExperienceCore|PrivacyAudit)Tests'`.
  - Requirements: FR-R03G1608-012, SC-R03G1608-005.
  - Depends on: T-R03G1608-007, T-R03G1608-008. — Verified 2026-12-27: adopt 03ce89613; polar-host 40 + 39 = 79 tests in
    6 suites; both pin ranges equal 8c8dfb746; polar-manifest-since 2 allowed changes; nine-unedited empty;
    nine-not-opted-in the nine cores; nine-host-a 12 suites, nine-host-b 15 suites
- [X] T-R03G1608-010 (lead) The reference regression, in two chunks from a fresh clone.
  - Files: `<clone>` only.
  - Work: make the clone outside the documents folder after the commits of T-007 and T-009, with the submodule's build
    output (point P3). Rows 18 and 19 run directly before row 20; row 21 follows alone, without a host test beside it.
    - The records with the clone's real path go through `python3 scripts/prepush_scan.py` at once.
  - Expected: rows 18, 19 and 22 print nothing; row 20 passes 3 steps, row 21 passes 4. Then: push when allowed, after a
    visible pass of `prepush_scan.py`.
  - Check: `clone-equal-vc` (row 18): `git diff --no-index --exit-code --stat Packages/VisualCore/Sources
    <clone>/Packages/VisualCore/Sources`.
  - Check: `clone-equal-vcr` (row 19): `git diff --no-index --exit-code --stat Packages/VisualCoreRendering/Sources
    <clone>/Packages/VisualCoreRendering/Sources`.
  - Check: `reference-1` (row 20): `python3 <clone>/scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `reference-2` (row 21): `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27
    reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`.
  - Check: `vcr-unchanged` (row 22): `git diff --exit-code --stat <base> -- Packages/VisualCoreRendering External
    Vendor`.
  - Requirements: FR-R03G1608-012.
  - Depends on: T-R03G1608-009. — Verified 2026-12-27: fresh clone of 659371582; clone-equal-vc and clone-equal-vcr
    empty; reference-1 3/3 and reference-2 4/4 steps pass
- [X] T-R03G1608-011 [P] (agent C) Action roles and kept solutions of Color Vaults.
  - Files: `CV/Core/ColorVaultsSolutions.swift` (new).
  - Work: `ColorVaultsAction: TraceableAction`, `VaultKeptSolution`, `VaultTrace`, `VaultSolutions` as in
    contracts/persistence.md.
    - Literal rules: a turn is a move, the other four actions are themselves; `commitEntersHistory` is false; a solution
      verifies when it has 1 … 64 actions, all are accepted on a fresh play of its level, and the play ends `solved`
      with the stated moves.
  - Expected: it compiles in T-029.
  - Requirements: FR-R03G1608-005.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: cv-core exit 0, 23 tests in 3 suites (core 489ad57b1); the ten
    solution tests pass

## Phase 3: US1 — Come back to the same vault (P1), the first usable increment

**Goal:** a save and a restore give the same game. **Independent test:** 14 states are built by playing, saved,
restored and compared by digest.

- [X] T-R03G1608-012 [P] [US1] (agent D) Tests of the play restore.
  - Files: `CV/CoreTests/ColorVaultsPlayRestoreTests.swift` (new).
  - Work: the suite `ColorVaultsPlayRestoreTests` with nine tests, from contracts/persistence.md §`restoreCheck` and
    data-model.md.
    - `restoreAcceptsThePlayStates`: the play parts of the 14 states, by recipes on plain plays; `play.state` of the
      restored play equals the state.
    - `restoredPlaysGoOn`: a restored play accepts its next turn, refuses undo as `nothingToUndo`, accepts a restart.
    - `everyCheckRefusesInOrder`: foreign level fingerprint; shift count, 12, −1, outer vault 1, cv-021 gate 2 at 7;
      moves 8 of 7, −1, 2 and 4 at shift 3; the five tick cases; then the outcome. A state with two faults gives the
      earlier verdict.
    - `movesRuleEqualsTheWalk`: cv-003 (84 pairs, 27 reachable), cv-041 (1,872 and 540), cv-081 (25,920 and 5,623),
      breadth first.
    - `acceptedNeighboursRestore`: shift 11; cv-081's goal with 12 and 14 moves; cv-002 `solved` with 8; cv-001's start
      with 4; a first turn at tick 0.
    - `counterexamplesAreRefused`: cv-042 `solved` after g1 +1 ×2 is `.statusMismatch`; cv-001 at shift 3 with 4 moves
      is `.invalidPlay`; `impossible` is `.statusMismatch` on all 100 levels.
    - `outcomeTextInvertsOnEveryBoard`: 40,800 boards, 0 unread; `unknownOutcomeTextsAreRefused`: `won`, `01`, `2-1`,
      `4,1`, a missing colon, three empty lists; `stateFingerprintEqualsThePlays`: equal, and unchanged by the last
      tick.
  - Expected: nine tests; loops instead of nested literals.
  - Requirements: FR-R03G1608-002, FR-R03G1608-004; SC-R03G1608-003.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: cv-core exit 0, 23 tests in 3 suites (core 489ad57b1); nine
    restore tests
- [X] T-R03G1608-013 [P] [US1] (agent C) The play state, the parser, the restore check.
  - Files: `CV/Core/ColorVaultsPlay.swift` (edit).
  - Work: `VaultPlayState`, `state`, `restoreCheck(level:state:)`, `init?(level:restoring:)`,
    `Outcome.init?(canonicalText:)`, `VaultJudgement.unmatched(canonicalText:)`; `fingerprint` forwards to the state's.
    - `shifts`: one per chamber, 0 … 11, never reduced; chamber 0 is 0; pinned gates at their start
      (`ColorVaultsPuzzle.isBoard`), before any subscript.
    - `moves`: 0 … budget, ≥ d, moves − d even, by `RingTurns.holds` over the turnable gates with size 12 and
      `RingTurns.distance`.
    - `lastTick`: nil only at 0 moves and `open`; else ≥ 0 and ≥ moves − 1 (open) or ≥ moves (judged), by
      `PlayRestoreCheck.tickIsPossible`.
    - `outcome`: `open`, `solved`, `impossible` or `failedCommit:unmatched:A:B:C` with 5 parts, canonical integers,
      strictly ascending lists, `lower-higher` pairs with lower < higher, not all three empty; then `open` or exactly
      what a commit gives.
  - Expected: no existing line of `apply` changes, and the fingerprint keeps its bytes (the pins of
    `ColorVaultsPlayTests` and `ColorVaultsReplayTests`).
  - Requirements: FR-R03G1608-002, FR-R03G1608-004.
  - Depends on: T-R03G1608-002, T-R03G1608-005. — Verified 2026-12-27: cv-core exit 0, 23 tests in 3 suites (core
    489ad57b1); cv-core-earlier 208 tests in 16 suites; cv-play-tests-unedited empty
- [X] T-R03G1608-014 [P] [US1] (agent B) The save fixtures, the state builder and the first save tests.
  - Files: `CV/SceneTests/Fixtures/save-fixtures.json` (new), `CV/SceneTests/ColorVaultsSaveTests.swift` (new).
  - Work: the fixture's `saves`: the 14 states with the recipes of data-model.md §The 14 states (`run`, `open`,
    `witness` with `count`, or a control with its values) and their facts; four bases marked extra: `cv-001-solved`,
    `cv-002-start`, `cv-021-start`, `cv-081-start`. The field `stray` is left out, since no recipe uses it (point P10).
    - `ColorVaultsSaveStates` builds them once by playing; a fixture never states a setting that the builder copies.
    - Tests: `theFixtureIsWellFormed`; `theStatesHoldTheirFixtureFacts`; `theStatesRoundTripByteForByte` (decode,
      encode, equal bytes; prints 14 `PROBE save-digest`; compared with the pin when there is one);
      `theSaveDigestPinsAreWellFormed`; `refusalCodesAreStable` (the 8 `r03-g16.save.` codes).
  - Expected: the pins start as the placeholder `PIN`; only `theSaveDigestPinsAreWellFormed` fails on it.
  - Requirements: FR-R03G1608-001, FR-R03G1608-004, FR-R03G1608-008; SC-R03G1608-001.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0; 14 states, 4
    bases, 6 migrations and 57 malformed saves in the fixture
- [X] T-R03G1608-015 [US1] (agent C) The saved state.
  - Files: `CV/Scene/ColorVaultsSave.swift` (new).
  - Work: `VaultCodes`, `VaultSaveRefusal`, `VaultCatalogCache`, `ColorVaultsGame`, `ColorVaultsSave`, `VaultWatching`
    as in contracts/persistence.md. `maxSaveBytes` is not declared, so 65,536 holds.
    - `level` is a catalog id that the progress opens; `play.aided` is a boolean; the keys of `play` are exactly
      `aided`, `lastTick`, `moves`, `outcome`, `shifts`.
    - `shifts` through `PuzzleSaveParts.integers`, `lastTick` through `PuzzleSaveParts.tick` and `tickValue`; a wrong
      type is `damaged`; an unknown outcome text is `invalidPlay`; then `restoreCheck`.
    - `progress` (`cards`, `last`, `schema` 1, `solved`, `tutorialStep`, `unaided`), `kept` (strictly ascending by
      level, each level solved, 1 … 64 actions, each replays) and `settings` (`clues` system / on / off, `tutorial`
      boolean) are checked by the shared `PuzzleSave`; this file adds no rule of its own for them.
  - Expected: no migration, digest, envelope or session code in the file.
  - Requirements: FR-R03G1608-001, FR-R03G1608-002, FR-R03G1608-003, FR-R03G1608-008, FR-R03G1608-011, FR-R03G1608-012.
  - Depends on: T-R03G1608-011, T-R03G1608-013. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0;
    14 save digests equal the model's
- [X] T-R03G1608-016 [P] [US1] (agent A) Tests of the experience core: restore, controls, refusals.
  - Files: `CV/SceneTests/ColorVaultsExperienceCoreTests.swift` (new).
  - Work: `theStatesRestoreToTheSameDigest` (14 states, each restored twice, 13 different digests since states 1 and 2
    are equal; prints 14 `PROBE state-digest`); `theStateDigestPinsAreWellFormed`; `conformanceOnSeedsOneToThree`;
    `theControlsTheDomainAndTheSchema` (the 14 ids in order, `guide.step` 0 … 4, domain, schema 2, 4 tiers).
    - `undoAfterARestoreIsRefusedAndARestartAccepted`; `aFreshSaveRestoredAcceptsItsFirstActionAtTickZero`;
      `restoredEndedSpentAndFailedSavesFollowThePlayRules` (states 11, 6 and 7); `aHintedPlayStaysAidedThroughARestore`.
    - `resetEqualsAFreshPrepareAndKeepsTheTier`; `theSettingsChangeTheSaveButNeverTheDigest`;
      `invalidRequestsAreRefusedWithTheDigestUnchanged` (one case per code of FR-R03G1608-008 outside the save codes and
      watching); `aPendingTurnIsNotInTheSave` (point P6).
  - Expected: twelve tests.
  - Requirements: FR-R03G1608-001, FR-R03G1608-004, FR-R03G1608-008, FR-R03G1608-012; SC-R03G1608-001.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0; 12 tests of
    restore, controls and refusals
- [X] T-R03G1608-017 [US1] (agent A) Tests of the guide records.
  - Files: `CV/SceneTests/ColorVaultsExperienceCoreTests.swift`.
  - Work: `aRecordedCardAndStepSurviveARestore` (state 14: card cv-021, step 3, tutorial off, marks on);
    `guideRecordsWithNothingToRecordChangeNothing` (tutorial off, a level without a card, a card twice, a lower step:
    accepted, digest unchanged).
  - Expected: two more tests, 14 in the file.
  - Requirements: FR-R03G1608-006; SC-R03G1608-007.
  - Depends on: T-R03G1608-016. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0; two tests of the
    guide records
- [X] T-R03G1608-018 [US1] (agent C) The experience core.
  - Files: `CV/Scene/ColorVaultsExperienceCore.swift` (new).
  - Work: the constants, `vault.turn`, `recordsGuide` true, the tier clamped to 0 … 3, as in contracts/persistence.md.
    - Literal rules: gate 1 … 11, direction −1 … 1, levels 1 … 100; `vault.turn` [k, d] becomes `.turn(gate: "g<k>",
      direction: d, tick:)`; the play refuses a gate the level lacks, a pinned gate and direction 0.
  - Expected: no state and no rule of its own beside the session and the tier.
  - Requirements: FR-R03G1608-001, FR-R03G1608-004, FR-R03G1608-006, FR-R03G1608-008, FR-R03G1608-012.
  - Depends on: T-R03G1608-006, T-R03G1608-015. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0;
    14 state digests equal the model's
- [X] T-R03G1608-019 [P] [US1] (agent D) The restore pair of stills.
  - Files: `CV/ExperienceTests/ColorVaultsPersistenceStillTests.swift` (new).
  - Work: `restoredMidLevelEqualsTheSavedFrame`: cv-081 after its first 3 witness turns, drawn before the save and after
    the restore through `ColorVaultsLitDrawing`: 390 × 844, authored first view, tier 0, beat 0, marks off, factor 1, no
    selection. Fingerprints are compared before the pixels. Names `persist-cv081-before`, `persist-cv081-after`; prints
    `PROBE persist-still`. The code stands in `#if os(iOS)`.
  - Expected: 0 differing bytes in T-034.
  - Requirements: FR-R03G1608-004; SC-R03G1608-008.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: `restoredMidLevelEqualsTheSavedFrame` passed on iOS 27.2
    (`persist-27`, `stills-27`): both pictures have SHA-256 2f45750d…, 0 differing bytes.

## Phase 4: US2 — Old saves still open (P1)

**Goal:** no update costs a level. **Independent test:** six schema 1 progresses migrate with every fact. The migration
itself is shared code, so this story adds tests and no source.

- [X] T-R03G1608-020 [US2] (agent B) Migration tests.
  - Files: `CV/SceneTests/Fixtures/save-fixtures.json` (`migrations`), `CV/SceneTests/ColorVaultsSaveTests.swift`.
  - Work: the six progresses of `CV/CoreTests/Fixtures/progress-fixtures.json`, copied as text with their SHA-256.
    - `schemaOneProgressMigratesToSchemaTwo`: level `last` or cv-001 at its start, same progress bytes, defaults,
      nothing kept, not aided.
    - `newerAndDamagedSchemasAreRefused`: schema 3 is `MigrationError.newerVersion(3)`; a damaged progress fails the
      step.
    - `aSchemaOneProgressOnALockedLevelIsRefused`: `last` cv-050 with nothing solved passes the step, then the save is
      `lockedLevel`.
  - Expected: three more tests, 8 in the file.
  - Requirements: FR-R03G1608-003; SC-R03G1608-002, SC-R03G1608-003.
  - Depends on: T-R03G1608-014. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0; six migrations
- [X] T-R03G1608-021 [US2] (agent B) Malformed saves.
  - Files: the same two files (`malformed`).
  - Work: the 57 rows of data-model.md §Malformed saves, each with its base, edits and refusal; the numbers per refusal
    are asserted: 19, 1, 2, 1, 22, 5, 5 and 2.
    - `malformedSavesAreRefusedWithTheirReasons`; `acceptedNeighboursDecode`; `theSizeLimitIsCheckedOnRawBytes` (65,536
      accepted, 65,537 `tooLarge` before parsing); `flippedBytesNeverCrash` (`PuzzleSaveAlteration`).
  - Expected: four more tests, 12 in the file; none crashes.
  - Requirements: FR-R03G1608-002, FR-R03G1608-008, FR-R03G1608-011; SC-R03G1608-003.
  - Depends on: T-R03G1608-020. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0; 57 malformed
    saves refused with their codes

## Phase 5: US4 — Complete the paid game offline (P1)

**Goal:** level 1 to level 100 with bundled data only. **Independent test:** the 100 witnesses through the core.

- [X] T-R03G1608-022 [US4] (agent A) The completion test.
  - Files: `CV/SceneTests/ColorVaultsExperienceCoreTests.swift`.
  - Work: `theHundredWitnessesCompleteTheGameOffline`: `CoreDriver`'s witness run; every level solves within its budget;
    100 solved, 100 kept, all 100 replay; the level list reads "Every vault is open"; prints `PROBE completion
    solved=100 kept=100 replayed=100`.
  - Expected: one more test, 15 in the file. Airplane mode on a device belongs to the device campaign.
  - Requirements: FR-R03G1608-005, FR-R03G1608-009; SC-R03G1608-004.
  - Depends on: T-R03G1608-017. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0; PROBE completion
    solved=100 kept=100 replayed=100

## Phase 6: US5 — Nothing about the player leaves the device (P1)

**Goal:** the save holds game facts only. **Independent test:** the fields of all saves and the scan of all sources.

- [X] T-R03G1608-023 [P] [US5] (agent D) The privacy audit.
  - Files: `CV/CoreTests/ColorVaultsPrivacyAuditTests.swift` (new).
  - Work: on the shared `SourcePrivacyAudit`: `everyGameSourceIsClean` (Core, Scene, Experience; the number of files is
    asserted above 0 and printed); `seededSourceFails`; `savedPartsHoldNoTimeIdentifierOrLocale`;
    `testFoldersAreNotScanned`. The searched names stay in test targets.
  - Expected: four tests. The scene files exist only after T-029, so row 32 is the scan that counts (point P7).
  - Requirements: FR-R03G1608-009, FR-R03G1608-010; SC-R03G1608-005.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: cv-core exit 0, 23 tests in 3 suites (core 489ad57b1); four audit
    tests
- [X] T-R03G1608-024 [US5] (agent B) The closed form and the sizes.
  - Files: `CV/SceneTests/ColorVaultsSaveTests.swift`.
  - Work: `savesHoldOnlyTheFieldsOfTheForm`: the key sets of all 14 saves at every depth, and none above 65,536 bytes.
    - `theBuiltSaveAndTheBoundFit`: the kept list of each witness preceded by −1, +1 pairs on the highest turnable gate
      up to the budget; every solution replays; the save encodes, decodes and restores; the bound is computed from the
      catalog and the JSON text of an action. Prints `PROBE save-size` and `PROBE save-time`; the time is never
      asserted.
  - Expected: two more tests, 14 in the file; model: 56,642 and 59,234 bytes, limit 65,536.
  - Requirements: FR-R03G1608-001, FR-R03G1608-011; SC-R03G1608-006.
  - Depends on: T-R03G1608-021. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0; PROBE save-size
    built=56642 bound=59234 limit=65536

## Phase 7: US3 — Best solutions are kept and can be watched (P2)

**Goal:** the best solve stays and can be watched. **Independent test:** cv-002 the long and the short way, then Watch.

- [X] T-R03G1608-025 [P] [US3] (agent D) Tests of the kept solutions.
  - Files: `CV/CoreTests/ColorVaultsSolutionsTests.swift` (new).
  - Work: ten tests: `traceKindsAndRenumbering`; `traceKeepsTheEffectiveTurns`;
    `failedCheckThenUndoKeepsTheTurnsThatCounted` (cv-001: 4 turns, failed check, undo, commit keeps 3 turns);
    `noSolutionAcrossARestore`; `fewerMovesReplaceAndATieKeepsTheOld` (cv-002: 8 down, then 4 up, then 6, then another
    4).
    - `aForeignWitnessIsDroppedWithCountOne` (cv-002's under cv-001); `aForeignWitnessThatSolvesIsKept` (cv-001's under
      cv-023); `brokenAndOverlongSolutionsAreDropped` (0 and 65 actions, wrong moves, no commit, a level twice);
      `keptActionsEncodeAsTheActionsOwnJSON`; `everyCatalogWitnessVerifies` (100).
  - Expected: ten tests.
  - Requirements: FR-R03G1608-005; SC-R03G1608-004.
  - Depends on: T-R03G1608-002. — Verified 2026-12-27: cv-core exit 0, 23 tests in 3 suites (core 489ad57b1); ten tests
- [X] T-R03G1608-026 [US3] (agent A) Tests of watching and of the layers of a bad solution.
  - Files: `CV/SceneTests/ColorVaultsExperienceCoreTests.swift`.
  - Work: `watchingStepsToTheSolveAndStopRestoresThePlay` (cv-001, cv-041, cv-096: "Step p of n" with n 4, 10 and 15;
    digest unchanged); `watchingRefusesPlayLevelHintAndGuideRequests` (the two settings stay accepted; no solution and
    past the end give `.no-solution` and `.watch-end`); `aSecondStartReplacesTheWatchedSolution`;
    `aSaveWhileWatchingHoldsThePlayLeft`.
    - `aRestoreDropsAKeptSolutionThatNoLongerSolves` (dropped 1, the level stays solved);
      `theEngineRefusesASnapshotWhoseSolutionWasDropped` (`snapshot.state-mismatch`, the bad session built with the
      public `PuzzleSession` initializer); `aPartRestoredSolveIsRecordedWithoutASolution` (a restart before, or an open
      after, lets the next solve be kept).
  - Expected: seven more tests, 22 in the file.
  - Requirements: FR-R03G1608-005, FR-R03G1608-007, FR-R03G1608-008; SC-R03G1608-007.
  - Depends on: T-R03G1608-022. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0; seven tests
- [X] T-R03G1608-027 [US3] (agent B) The faults of a kept entry when reconciling.
  - Files: `CV/SceneTests/ColorVaultsSaveTests.swift`.
  - Work: `keptFaultsAreDroppedOnReconcile`: an unsolved level, a level twice, 0 and 65 actions, negative moves and a
    failed replay are dropped and counted; a malformed entry is `damaged` in both readings.
  - Expected: one more test, 15 in the file.
  - Requirements: FR-R03G1608-005.
  - Depends on: T-R03G1608-024. — Verified 2026-12-27: cv-save-1, cv-save-2 and cv-save-pinned exit 0; the kept faults
    are dropped and counted
- [X] T-R03G1608-028 [US3] (agent D) The watching pair of stills.
  - Files: `CV/ExperienceTests/ColorVaultsPersistenceStillTests.swift`.
  - Work: `watchingTheLastStepEqualsTheWitnessFrame`: cv-041's kept solution stepped 10 times against its solved vault
    drawn from a plain play, same view and settings as T-019. Names `persist-cv041-watch-last`, `persist-cv041-witness`.
  - Expected: two tests in the file; 0 differing bytes in T-034.
  - Requirements: FR-R03G1608-007; SC-R03G1608-008.
  - Depends on: T-R03G1608-019. — Verified 2026-12-27: `watchingTheLastStepEqualsTheWitnessFrame` passed on iOS 27.2:
    both pictures have SHA-256 56e4c28c…, 0 differing bytes.

## Phase 8: Installation and proof (windows W3 to W5)

A Swift target compiles only as a whole, so the drafts of the stories are installed together here, one window after the
other.

- [X] T-R03G1608-029 (lead) W3: install the core, commit "core".
  - Files: `CV/Core/ColorVaultsSolutions.swift`, `CV/Core/ColorVaultsPlay.swift`, the three files of T-012, T-023 and
    T-025.
  - Work: install all five at once; rows 23, 24, 25.
  - Expected: row 23 has 23 tests in 3 suites (10, 9 and 4); row 24 has 208 in 16 (185 and 23); row 25 prints nothing.
  - Check: `cv-core` (row 23): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'ColorVaults(Solutions|PlayRestore|PrivacyAudit)Tests'`.
  - Check: `cv-core-earlier` (row 24): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaultsCoreTests`.
  - Check: `cv-play-tests-unedited` (row 25): `git diff --exit-code --stat <base> --
    Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsPlayTests.swift
    Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsProgressTests.swift
    Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsReplayTests.swift`.
  - Requirements: FR-R03G1608-002, FR-R03G1608-004, FR-R03G1608-005, FR-R03G1608-010.
  - Depends on: T-R03G1608-007, T-R03G1608-011, T-R03G1608-012, T-R03G1608-013, T-R03G1608-023, T-R03G1608-025. —
    Verified 2026-12-27: commit 489ad57b1; cv-core 23 in 3 suites, cv-core-earlier 208 in 16, cv-play-tests-unedited
    empty
- [X] T-R03G1608-030 (lead) W4: install the scene, two agreeing runs, commit "scene".
  - Files: `R3/Package.swift` (`VisualCorePersistence` for `ColorVaultsScene` and `ColorVaultsSceneTests`, own hunk
    only); `CV/Scene/ColorVaultsSave.swift`, `CV/Scene/ColorVaultsExperienceCore.swift`; the two test files and the
    fixture of T-014 and T-016.
  - Work: row 26; then rows 27 and 28 on one tree, one after the other. The 28 digest lines of both logs are compared
    with each other, then with data-model.md; a difference is explained in research.md before anything is pinned.
    - This commit still holds the placeholder and stays local (point P2).
  - Expected: rows 27 and 28 have 35 tests each (37 less the two pin tests); the same 14 save and 14 state digests;
    built save and bound at most 65,536 bytes; the printed time below 1 second.
  - Check: `build` (row 26): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
  - Check: `cv-save-1` (row 27): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'ColorVaults(Save|ExperienceCore)Tests' --skip DigestPinsAreWellFormed`.
  - Check: `cv-save-2` (row 28): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'ColorVaults(Save|ExperienceCore)Tests' --skip DigestPinsAreWellFormed`.
  - Requirements: FR-R03G1608-001, FR-R03G1608-002, FR-R03G1608-003, FR-R03G1608-004, FR-R03G1608-005, FR-R03G1608-006,
    FR-R03G1608-007, FR-R03G1608-008, FR-R03G1608-009, FR-R03G1608-011; SC-R03G1608-001, SC-R03G1608-002,
    SC-R03G1608-003, SC-R03G1608-004, SC-R03G1608-006, SC-R03G1608-007.
  - Depends on: T-R03G1608-018, T-R03G1608-026, T-R03G1608-027, T-R03G1608-029. — Verified 2026-12-27: commit d0aad615d;
    build exit 0; cv-save-1 and cv-save-2 35 tests each; the 28 digest lines agree and equal data-model.md
- [X] T-R03G1608-031 (lead) Pin the 28 digests, commit "pins".
  - Files: `CV/SceneTests/ColorVaultsSaveTests.swift`, `CV/SceneTests/ColorVaultsExperienceCoreTests.swift` (the two pin
    tables only).
  - Work: write the printed values, never the model's text; row 29.
  - Expected: 37 tests in 2 suites; no `PIN` value is left in the two tables.
  - Check: `cv-save-pinned` (row 29): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'ColorVaults(Save|ExperienceCore)Tests'`.
  - Requirements: FR-R03G1608-004; SC-R03G1608-001.
  - Depends on: T-R03G1608-030. — Verified 2026-12-27: commit adf1ae7b2; cv-save-pinned 37 tests in 2 suites; no PIN
    value left in the two tables
- [X] T-R03G1608-032 (lead) Scans, API, CI mirror.
  - Files: none (a slow expression goes back to its writer).
  - Work: before row 30 remove the `ColorVaults*.build` and `PolarWaveglass*.build` folders of `.build-typecheck`; count
    the new object files. The filter of row 32 is read again from `ci.yml`.
    - `nine-not-opted-in-r2` (the argv of row 16) runs after the scene commit, because `git grep` reads tracked files.
  - Expected: no slow expression in a file of the two games; 0 undocumented; row 32 has the 208 core tests and 162 scene
    tests (125 in R03-G16-07's record and 37) and takes less than 432 s; row 33 prints the file; the repeat of row 16
    still prints nine paths, without Color Vaults.
  - Check: `type-scan-cv` (row 30): `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests
    --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `cv-api` (row 31): `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults
    --baseline .build/r03g1608-cv-api.txt --update`.
  - Check: `ci-mirror-f` (row 32): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    ColorVaults`.
  - Check: `cv-no-store-link` (row 33): `git grep --no-index -L -F -e VisualCoreStore --
    Packages/ExperiencesRound03/Package.swift`.
  - Requirements: FR-R03G1608-009, FR-R03G1608-010, FR-R03G1608-012; SC-R03G1608-005.
  - Depends on: T-R03G1608-031. — Verified 2026-12-27: `type-scan-cv` exited 0 but compiled no Color Vaults file
    (folders removed at a wrong path), so it is no proof; `type-scan-cv-r2` compiled 68 new Color Vaults objects and
    names no expression over 100 ms. `cv-api` 601 declarations, 0 undocumented; `ci-mirror-f` 162 + 208 tests in under
    120 s; `cv-no-store-link` prints the file; `nine-not-opted-in-r2` prints nine cores without Color Vaults.
- [X] T-R03G1608-033 (lead) W5: install the still tests, commit "experience", build for iOS 27.2.
  - Files: `CV/ExperienceTests/ColorVaultsPersistenceStillTests.swift`; `<export>`.
  - Work: install; `build-r2` (the argv of row 26); row 39; commit. Then make `<export>` with `git archive HEAD` outside
    the documents folder, clone the ANGLE frameworks into it, and run row 34 with no host test beside it.
  - Expected: exit 0; the file is empty on macOS, so row 34 is its first compile. An error is fixed, committed and
    exported again before anything else.
  - Check: `cv-drawing-unchanged` (row 39): `git diff --exit-code --stat <base> --
    Packages/ExperiencesRound03/ColorVaults/Experience Packages/ExperiencesRound03/ColorVaults/Core/Resources`.
  - Check: `sim-build-27` (row 34): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing
    --result-name r03g1608-build-27`.
  - Requirements: FR-R03G1608-012; SC-R03G1608-008.
  - Depends on: T-R03G1608-019, T-R03G1608-028, T-R03G1608-032. — Verified 2026-12-27: `build-r2`,
    `cv-drawing-unchanged` (empty), commit 2521e66eb, export of that commit, `sim-build-27` exit 0.
- [X] T-R03G1608-034 (lead) The iOS 27.2 pass.
  - Files: none.
  - Work: row 35 from the same export.
  - Expected: 58 tests (10, 9, 15, 22 and 2); the 28 pins hold unedited; both still pairs have 0 differing bytes; four
    `PROBE persist-still` lines. A digest that differs from the host is traced, never pinned per platform.
  - Check: `persist-27` (row 35): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    ColorVaultsCoreTests/ColorVaultsSolutionsTests ColorVaultsCoreTests/ColorVaultsPlayRestoreTests
    ColorVaultsSceneTests/ColorVaultsSaveTests ColorVaultsSceneTests/ColorVaultsExperienceCoreTests
    ColorVaultsExperienceTests/ColorVaultsPersistenceStillTests --result-name r03g1608-persist-27`.
  - Requirements: SC-R03G1608-001, SC-R03G1608-008.
  - Depends on: T-R03G1608-033. — Verified 2026-12-27: `persist-27` exit 0, 58 tests in 5 suites (19 core, 37 scene, 2
    still); the 28 pins hold; four `PROBE persist-still` lines.
- [X] T-R03G1608-035 (lead) The four stills, commit "stills".
  - Files: `docs/apps/color-vaults/stills-persistence/ios27/` (four PNG files, `SHA256SUMS`).
  - Work: row 36 with `TEST_RUNNER_VC_WRITE_STILLS` in the shell environment only, naming that folder inside `<export>`;
    copy the files; write `SHA256SUMS`; look at the four pictures; rows 37 and 38.
  - Expected: the hashes equal those that row 35 printed; row 37 prints worst 0/255 and `SHA256SUMS: ok`; row 38 prints
    nothing. Then: push when allowed, after a visible pass of `prepush_scan.py`.
  - Check: `stills-27` (row 36): `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
    --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
    ColorVaultsExperienceTests/ColorVaultsPersistenceStillTests --result-name r03g1608-stills-27`.
  - Check: `stills-copy-equal-27` (row 37): `python3 scripts/compare_stills.py --a
    docs/apps/color-vaults/stills-persistence/ios27 --b <export>/docs/apps/color-vaults/stills-persistence/ios27 --ids
    persist-cv081-before persist-cv081-after persist-cv041-watch-last persist-cv041-witness --limit 0`.
  - Check: `earlier-stills` (row 38): `git diff --exit-code --stat <base> -- docs/apps/color-vaults/stills
    docs/apps/color-vaults/stills-lit docs/apps/color-vaults/stills-input docs/apps/color-vaults/stills-guide`.
  - Requirements: SC-R03G1608-008.
  - Depends on: T-R03G1608-034. — Verified 2026-12-27: `stills-27` wrote four pictures with the hashes of `persist-27`;
    `stills-copy-equal-27` worst 0/255, SHA256SUMS ok; `earlier-stills` empty. Seen by the lead: the pairs are equal,
    vaults, gates and arcs are whole. The push follows a visible scan.

## Phase 9: Polish and close

- [X] T-R03G1608-036 (lead) Documents, with counts as the logs print them.
  - Files: `README.md` (own hunk, staged as a blob), `docs/automatedtesting.md`.
  - Work: the README row of R03-G16 with its date; the testing notes with commands, pin rule, export route and lessons.
    Counts are copied from records.
  - Expected: both exit 0; commit "docs".
  - Check: `docs` (row 40): `python3 scripts/validate_docs.py`.
  - Check: `steering` (row 41): `python3 scripts/validate_autocreator.py`.
  - Requirements: none (documents).
  - Depends on: T-R03G1608-035. — Verified 2026-12-27: `docs` and `steering` exit 0; README row R03-G16 and
    docs/automatedtesting.md carry the counts of the records.
- [X] T-R03G1608-037 (lead) The script tests, alone and one after the other.
  - Files: none.
  - Work: no build, run-check, tick, ledger write or agent write runs meanwhile, in this or another gate. Each takes
    `--timeout 900`.
  - Expected: OK three times, each with a test count above 0.
  - Check: `script-tests-a` (row 42): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 43): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 44): `python3 scripts/test_scripts.py -k 'tool_tests_*'`.
  - Requirements: none (repository tools).
  - Depends on: T-R03G1608-036. — Verified 2026-12-27: the attested runs of this closing batch are cited: R03-G20-04
    `script-tests-a`, `-b`, `-c`, exit 0 at 3e606d687, 557 + 508 + 356 tests; `scripts` and `Tools` are unchanged since
    (docs/automatedtesting.md).
- [X] T-R03G1608-038 (lead) The CI read, deferred if need be.
  - Files: none.
  - Work: work never waits for CI. If the run is not finished, the tick says that the read is deferred by the owner
    ruling of 2026-12-26 and gives the state seen.
  - Expected: the state with its open runs; no claim of a green run that was not read.
  - Check: `ci-read` (row 45): `gh run list --workflow ci.yml --branch main --limit 3`.
  - Requirements: none (CI).
  - Depends on: T-R03G1608-037. — Verified 2026-12-27: CI read deferred by the owner's ruling of 2026-12-26: the commits of this gate are not pushed yet; the last ci run of main, 52036946061, is still pending and does not hold them. Failures will be fixed when a run is read.
- [X] T-R03G1608-039 (lead) Reconcile the documents with the code.
  - Files: this spec directory.
  - Work: measured bytes, seconds, counts and the API delta replace the model figures where a record exists; deviations
    become dated amendments.
    - Hand-overs written down: to R03-G16-10 the presenter that sends the guide records, the repair in all nine games
      with its two tests per game, Harmonic Helix's own edit, the stored example of save schema 1; to X-R03-G16 its
      registration and the iOS 26.5 stills; to the device campaign termination and relaunch and airplane-mode completion
      on D1 → D2 → D3.
  - Expected: `docs-r2` (the argv of row 40) exits 0 when a document changed.
  - Requirements: FR-R03G1608-006.
  - Depends on: T-R03G1608-038. — Verified 2026-12-27: `docs-r2` exit 0; the built save has 56,642 bytes and the bound
    59,234, as in the model; hand-overs are written below.
- [X] T-R03G1608-040 (lead) Converge rounds.
  - Files: as the appended tasks name them.
  - Work: `/speckit-converge`, then `/speckit-implement` for what it appended, each through its skill, until nothing is
    appended. A later code commit repeats the rows named in "Later code commits".
  - Expected: the last converge run appends no task.
  - Requirements: every requirement, assessed again.
  - Depends on: T-R03G1608-039. — Verified 2026-12-27: round 3 by an independent reviewer appended one task, done through the implement skill; round 4, assessed by the lead, appended nothing.
- [X] T-R03G1608-041 (lead) The close.
  - Files: `README.md` (as in T-036); the ledger, through its script only.
  - Work: all 47 rows have an exit-0 record; no `PIN` is left; `planning_index.py build`; row 46 last. Then `seal`,
    `record --result pass`, the README row, a commit, push when allowed after a visible pass of `prepush_scan.py`, and
    `migration_ledger.py next`.
  - Expected: row 46 exits 0 after the last edit.
  - Check: `catalog` (row 46): `python3 scripts/build_catalog.py --check`.
  - Requirements: none (close).
  - Depends on: T-R03G1608-040. — Verified 2026-12-27: ci-read-r2, catalog exit=0 (catalog last); 58 passing, 1 failed attempts; record R03-G16-08 pass; README row "R03-G16-08 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies and execution order

- **Windows:** W1 (T-007) → W2 (T-009) → regression (T-010); W1 → W3 (T-029) → W4 (T-030) → pins (T-031) → scans
  (T-032) → W5 (T-033) → simulator (T-034) → stills (T-035) → close (T-036 … T-041). W3 needs W2 only for the order of
  the commits; its code needs W1.
- **Stories:** US1 needs both lifts and T-011. US2, US4 and US5 use US1's files and add only tests. US3 needs T-011 and
  US1's core. No story needs a later one to be drafted; all are installed in W3 to W5.
- **One file, one line of tasks:** `ColorVaultsSaveTests.swift` T-014 → T-020 → T-021 → T-024 → T-027;
  `ColorVaultsExperienceCoreTests.swift` T-016 → T-017 → T-022 → T-026; the still test T-019 → T-028.

### Parallel example

After T-002 four writers start at once:

| Writer | First | Then |
|---|---|---|
| A | T-005, T-006 | T-008, T-016, T-017, T-022, T-026 |
| B | T-003, T-004 | T-014, T-020, T-021, T-024, T-027 |
| C | T-011, T-013 | T-015, T-018 |
| D | T-012, T-025 | T-023, T-019, T-028 |

The lead installs W1 as soon as T-003 to T-006 are in; the later drafts go on meanwhile, outside the working tree.

### Implementation strategy

1. **First increment:** T-001 to T-019, then W3 and W4: a game that comes back to the same vault.
2. **Then** the tests of US2, US4, US5 and US3. If one is late, W3 or W4 waits; no window opens with a missing file.
3. **Stop rules:** a digest of an earlier game changes; the bound does not fit into 65,536 bytes; the two agreeing runs
   differ from the model without an explanation; a VisualCore file outside the five is needed. The plan is amended
   first.

## Coverage

| Requirement | Tests | Rows |
|---|---|---|
| FR-R03G1608-001 | `theStatesRoundTripByteForByte`, `savesHoldOnlyTheFieldsOfTheForm` | 27 … 29, 35 |
| FR-R03G1608-002 | `everyCheckRefusesInOrder`, `movesRuleEqualsTheWalk`, `malformedSavesAreRefusedWithTheirReasons`; L1's six tests | 4, 23, 27 |
| FR-R03G1608-003 | `schemaOneProgressMigratesToSchemaTwo`, `newerAndDamagedSchemasAreRefused` | 27 |
| FR-R03G1608-004 | `theStatesRestoreToTheSameDigest`, `stateFingerprintEqualsThePlays`, `theSettingsChangeTheSaveButNeverTheDigest` | 23, 27 … 29, 35 |
| FR-R03G1608-005 | `ColorVaultsSolutionsTests`, `aRestoreDropsAKeptSolutionThatNoLongerSolves`, `theEngineRefusesASnapshotWhoseSolutionWasDropped`, `keptFaultsAreDroppedOnReconcile` | 23, 27 |
| FR-R03G1608-006 | L2's nine tests, `aRecordedCardAndStepSurviveARestore`, `guideRecordsWithNothingToRecordChangeNothing` | 5, 16, 27 |
| FR-R03G1608-007 | `watchingStepsToTheSolveAndStopRestoresThePlay`, `watchingRefusesPlayLevelHintAndGuideRequests`, `aSecondStartReplacesTheWatchedSolution` | 27, 35 |
| FR-R03G1608-008 | `invalidRequestsAreRefusedWithTheDigestUnchanged`, `refusalCodesAreStable`, `watchingRefusesPlayLevelHintAndGuideRequests` | 27 |
| FR-R03G1608-009 | `theHundredWitnessesCompleteTheGameOffline`, `everyGameSourceIsClean` | 27, 32, 33 |
| FR-R03G1608-010 | `everyGameSourceIsClean`, `seededSourceFails`, `testFoldersAreNotScanned` | 23, 32 |
| FR-R03G1608-011 | `theSizeLimitIsCheckedOnRawBytes`, `theBuiltSaveAndTheBoundFit` | 27 |
| FR-R03G1608-012 | `resetEqualsAFreshPrepareAndKeepsTheTier`; the nine games' suites | 6 … 22, 25, 38, 39 |

| Success criterion | Tests or rows |
|---|---|
| SC-R03G1608-001 | `theStatesRestoreToTheSameDigest`, `theStatesRoundTripByteForByte`; rows 29 and 35 |
| SC-R03G1608-002 | `schemaOneProgressMigratesToSchemaTwo` |
| SC-R03G1608-003 | `malformedSavesAreRefusedWithTheirReasons`, `newerAndDamagedSchemasAreRefused`, `flippedBytesNeverCrash` |
| SC-R03G1608-004 | `theHundredWitnessesCompleteTheGameOffline`, `everyCatalogWitnessVerifies` |
| SC-R03G1608-005 | `everyGameSourceIsClean`, `seededSourceFails`; rows 17a, 17b, 32 |
| SC-R03G1608-006 | `theBuiltSaveAndTheBoundFit`; the time read in rows 27 and 28 |
| SC-R03G1608-007 | `watchingStepsToTheSolveAndStopRestoresThePlay`, `aRecordedCardAndStepSurviveARestore` |
| SC-R03G1608-008 | `restoredMidLevelEqualsTheSavedFrame`, `watchingTheLastStepEqualsTheWitnessFrame`; rows 35 … 37 |

| Scenario | Tests or rows |
|---|---|
| US1-1, US1-2 | `theStatesRestoreToTheSameDigest` |
| US1-3 | `undoAfterARestoreIsRefusedAndARestartAccepted` |
| US1-4 | `aFreshSaveRestoredAcceptsItsFirstActionAtTickZero` |
| US1-5 | `aPendingTurnIsNotInTheSave` |
| US1-6 | `resetEqualsAFreshPrepareAndKeepsTheTier`; the removal of the file is the shell's (existing `SavedStateStore.remove`) |
| US2-1 | `schemaOneProgressMigratesToSchemaTwo` |
| US2-2 | `newerAndDamagedSchemasAreRefused`; the message and Reset are the shell's |
| US2-3 | `malformedSavesAreRefusedWithTheirReasons`, `flippedBytesNeverCrash` |
| US3-1 | `fewerMovesReplaceAndATieKeepsTheOld` |
| US3-2, US3-3 | `watchingStepsToTheSolveAndStopRestoresThePlay` |
| US3-4 | `failedCheckThenUndoKeepsTheTurnsThatCounted` |
| US3-5 | `aPartRestoredSolveIsRecordedWithoutASolution` |
| US4-1, US4-2 | `theHundredWitnessesCompleteTheGameOffline` |
| US4-3 | `everyGameSourceIsClean`; row 33 |
| US5-1 | `savesHoldOnlyTheFieldsOfTheForm` |
| US5-2 | `savedPartsHoldNoTimeIdentifierOrLocale`, `savesHoldOnlyTheFieldsOfTheForm` |

| Edge case | Tests or rows |
|---|---|
| solved, out-of-moves and failed-check save | `restoredEndedSpentAndFailedSavesFollowThePlayRules` |
| shift 11 and 12; outer vault; pinned gate; too near | `everyCheckRefusesInOrder`, `acceptedNeighboursRestore`, `malformedSavesAreRefusedWithTheirReasons` |
| the long way | `acceptedNeighboursRestore`, `acceptedNeighboursDecode` |
| no tick; tick too low | `everyCheckRefusesInOrder`, `anAbsentTickNeedsNoMovesAndAnOpenPlay`, `aJudgedPlaysTickIsAtLeastItsMoves` |
| impossible | `counterexamplesAreRefused` |
| judgement text not canonical | `unknownOutcomeTextsAreRefused` |
| locked level; schema 1 on a locked level | `malformedSavesAreRefusedWithTheirReasons`; `aSchemaOneProgressOnALockedLevelIsRefused` |
| size | `theSizeLimitIsCheckedOnRawBytes` |
| suspended while watching | `aSaveWhileWatchingHoldsThePlayLeft` |
| another level's solution that also solves | `aForeignWitnessThatSolvesIsKept` |
| hint level 3, then a relaunch | `aHintedPlayStaysAidedThroughARestore` |
| damaged schema 1 progress | `newerAndDamagedSchemasAreRefused`; the quarantine is the shell's |
| tutorial off | `guideRecordsWithNothingToRecordChangeNothing`, `guideCardWithoutTutorialOrCardChangesNothing` |
| entitlement missing later | no test here: the shell decides before the game exists (`AppModel.open`); see point P8 |

| Rows of the plan | Names | Task |
|---|---|---|
| 1, 2, 3 | `baseline-shared`, `baseline-cv`, `api-before` | T-001 |
| 4, 5, 6, 7, 8, 9 | `lift-tick`, `lift-guide`, `vc-host`, `api-update`, `api-after`, `type-scan-vc` | T-007 |
| 10, 11, 12, 13, 14, 15, 16, 17a, 17b | `polar-host`, `polar-save-pins`, `polar-state-pins`, `polar-manifest-write`, `polar-manifest-since`, `nine-unedited`, `nine-not-opted-in`, `nine-host-a`, `nine-host-b` | T-009 |
| 18, 19, 20, 21, 22 | `clone-equal-vc`, `clone-equal-vcr`, `reference-1`, `reference-2`, `vcr-unchanged` | T-010 |
| 23, 24, 25 | `cv-core`, `cv-core-earlier`, `cv-play-tests-unedited` | T-029 |
| 26, 27, 28 | `build`, `cv-save-1`, `cv-save-2` | T-030 |
| 29 | `cv-save-pinned` | T-031 |
| 30, 31, 32, 33 | `type-scan-cv`, `cv-api`, `ci-mirror-f`, `cv-no-store-link` | T-032 |
| 34, 39 | `sim-build-27`, `cv-drawing-unchanged` | T-033 |
| 35 | `persist-27` | T-034 |
| 36, 37, 38 | `stills-27`, `stills-copy-equal-27`, `earlier-stills` | T-035 |
| 40, 41 | `docs`, `steering` | T-036 |
| 42, 43, 44 | `script-tests-a`, `script-tests-b`, `script-tests-c` | T-037 |
| 45 | `ci-read` | T-038 |
| 46 | `catalog` | T-041 |

Repeated argvs under planned names: `build-r2` (T-033), `nine-not-opted-in-r2` (T-032), `docs-r2` (T-039).

## Points for the lead

**Ruling of 2026-12-26 (lead): all eleven points are decided as recommended.** The analyze step carries P10 and P11 into
data-model.md and plan.md.

- **P1: Story order and compile order differ.** US3 is the last story (P2), but the shared `PuzzleGame` cannot be met
  without its action roles and kept solutions. *Recommendation:* as here, `ColorVaultsSolutions.swift` is foundation
  (T-011), its tests stay in US3, and W3 to W5 stand in a phase of their own.
- **P2: The scene commit is red by design.** plan.md wants a first scene commit without pins, but
  `theSaveDigestPinsAreWellFormed` and its twin then fail, and the still test has not been compiled for iOS.
  *Recommendation:* keep the commit, since both agreeing runs need a named tree, but push nothing from the scene commit
  until row 34 has passed. The checkout is shared, so other gates hold their pushes for that time too.
- **P3: What "fresh clone" means.** The plan does not say how the clone is made, and a plain `git clone` leaves out
  ignored build output. R03-G22-04 uses an APFS clone of the working tree with the submodule's build output.
  *Recommendation:* the same, made anew after the adoption commit, with rows 18 and 19 as its proof.
- **P4: Rows 11, 12, 14 and 15 are read against `<base>`, row 1 against `def7a1188`.** Row 1 prints nothing today, so
  both name the same shared code. *Recommendation:* keep row 1 as it is; if another gate lands a shared change before
  W1, read it, name it, and check the line numbers of both contracts again.
- **P5: A uses B's state builder.** The plan gives the fixture and the save tests to B, but A's core tests need the
  same 14 states. *Recommendation:* freeze `ColorVaultsSaveStates` in T-002, as Polar Waveglass shares
  `PolarSaveStates`; a second builder would be a copy.
- **P6: US1-5 has no test in the plan.** A preview lives in `ColorVaultsInteraction`, not in the core.
  *Recommendation:* `aPendingTurnIsNotInTheSave` in T-016: begin a sweep on the core's play, read the preview, and
  compare the payload with the one before the sweep. The presenter's part is R03-G16-10's.
- **P7: The audit runs once before the scene files exist.** Row 23 is in W3. *Recommendation:* keep it there and quote
  the number of scanned files in both ticks; row 32 must show more files than row 23.
- **P8: The entitlement edge case has no test.** This gate adds no app code. *Recommendation:* hand it to X-R03-G16,
  which registers the game: without the entitlement `open` returns false and the state file keeps its bytes.
- **P9: Rows 28 and 36 are abbreviated in the plan.** *Recommendation:* take the argvs written out in T-030 and T-035 as
  the attested form.
- **P10: The field `stray`.** data-model.md lists it in the fixture's form, but no Color Vaults recipe needs a stray
  step. *Recommendation:* leave it out (T-014) and take the word out of data-model.md at analyze.
- **P11: Window 4 has two commits.** plan.md says "one window is one commit" and then splits the scene from its pins.
  *Recommendation:* the split holds; one sentence in plan.md §Commit order names the exception.

## Hand-over (T-R03G1608-039, T-R03G1608-047)

- **R03-G16-10** (before X-R03-G16): the presenter sends `guide.card` and `guide.step`, because no shipped source calls
  `LevelProgress.markCardSeen` or `setTutorialStep` today and the tutorial and cards return after a relaunch. The same
  gate repairs the nine integrated round-three games, with two tests per game (a seen card and a finished step survive
  a restore); Harmonic Helix needs an edit of its own, since it does not use the shared session. It also stores one
  example of a schema 1 save and declares the `QualityTierReading` conformance.
- **X-R03-G16**: registration; without the entitlement `open` returns false and the state file keeps its bytes (P8);
  the iOS 26.5 run of `persist-27` and its four stills within 2/255.
- **Device campaign, D1 then D2 then D3**: terminate and relaunch in the middle of cv-081; complete a level in airplane
  mode.
- **The next gate that changes `PuzzleSaveAlteration` in VisualCore**: lift the JSON-edit helper (`edited`, `object`)
  that ten round-three save tests repeat, with Color Vaults as first caller, and forward the other nine.

## Phase 10: Convergence

Round 1 (2026-12-27, an independent reader; code against spec, plan, tasks and constitution): no gap in shipped code;
seven low gaps in tests and documents.

- [X] T-R03G1608-042 (lead) Take both refusal paths through the engine in `ColorVaultsExperienceCoreTests.swift`: a
  schema 3 snapshot gives `snapshot.newer-schema`, a malformed payload `snapshot.corrupt` with its typed reason in the
  text, and the digest is unchanged, per FR-R03G1608-008 (partial). — Verified 2026-12-27: `persist-27-r2` and
  `ci-mirror-f-r2` exit 0; both refusals go through the engine, the digest stays.
- [X] T-R03G1608-043 (lead) Let `theBuiltSaveAndTheBoundFit` in `ColorVaultsSaveTests.swift` prove that no board of the
  catalog has a longer play object than the one it uses, per FR-R03G1608-011 (partial). — Verified 2026-12-27:
  `ci-mirror-f-r2` exit 0; `theBuiltSaveAndTheBoundFit` reads 40,800 boards and finds no longer play object.
- [X] T-R03G1608-044 (lead) Correct `docs/automatedtesting.md` (what is timed and its range; eight games unedited, Polar
  Waveglass in its two sources) and the date of the `README.md` row, per T-R03G1608-036 (contradicts). — Verified
  2026-12-27: both documents corrected; `validate_docs.py` exit 0.
- [X] T-R03G1608-045 (lead) Correct the form of the malformed fixture entries in `data-model.md`, the call
  `ColorVaultsPuzzle(level:).isBoard(_:)` in `contracts/persistence.md` and the status line of `plan.md`, per
  T-R03G1608-039 (contradicts). — Verified 2026-12-27: data-model.md, contracts/persistence.md and plan.md corrected.
- [X] T-R03G1608-046 (lead) Replace the own `Driver` of `ColorVaultsPersistenceStillTests.swift` by the shared
  `CoreDriver`, per FR-R03G1608-012 (contradicts). — Verified 2026-12-27: the still test uses `CoreDriver`;
  `persist-27-r2` exit 0.
- [X] T-R03G1608-047 (lead) Write down the hand-over of the JSON-edit helper that ten round-three save tests repeat: the
  next gate that changes `PuzzleSaveAlteration` in VisualCore lifts it, per FR-R03G1608-012 (contradicts). — Verified
  2026-12-27: the hand-over stands above, with the first caller named.
- [X] T-R03G1608-048 (lead) Repeat the rows of the edited tests: `cv-save-pinned-r2`, `ci-mirror-f-r2`, and from a new
  export `sim-build-27-r2`, `persist-27-r2`, per "Later code commits" (partial). — Verified 2026-12-27:
  `cv-save-pinned-r2` 38 tests, `ci-mirror-f-r2` 371 tests, `sim-build-27-r2` and `persist-27-r2` (59 tests) exit 0 at
  commit cf1a840b9.

## Phase 11: Convergence

- [X] T-R03G1608-049 (lead) Repeat the type scan as `type-scan-cv-r3` after removing the `ColorVaults*.build` folders of
  `.build-typecheck`, and quote new object files and warnings, per "Later code commits" and plan row 30 (partial). —
  Verified 2026-12-27: `type-scan-cv-r3` exit 0: 12 folders removed, 70 new object files, one warning (a captured `var`
  in `ColorVaultsSceneTests`, older than this gate); fixed in de7479271; `type-scan-cv-r4`
  (70 objects, 0 Color Vaults warnings) and `ci-mirror-f-r3` (163 + 208 tests) exit 0 on that tree.
- [X] T-R03G1608-050 (lead) Bring the test counts and the host time range of the README row and docs/automatedtesting.md
  to the state after convergence (61 on the host, 59 on iOS 27.2, 39 … 91 ms), per T-R03G1608-036 and -044
  (contradicts). — Verified 2026-12-27: README row and test document say 61 and 59 tests and 39 … 91 ms, as in
  `cv-core`, `cv-save-pinned-r2` and `persist-27-r2`.

## Phase 12: Convergence

- [X] T-R03G1608-051 (lead) Repeat rows 23, 24, 29, 30 and 32 on the tree with de7479271 as `cv-core-r2`,
  `cv-core-earlier-r2`, `cv-save-pinned-r3`, `type-scan-cv-r4` (0 Color Vaults warnings) and `ci-mirror-f-r3`, and name
  the records in the tick of T-R03G1608-049, per "Later code commits" and plan row 30 (partial). — Verified 2026-12-27:
  all five exit 0 on the tree with de7479271: 23, 208 and 38 tests, the scan with 70 new objects and 0 Color Vaults
  warnings, the mirror with 163 + 208 = 371 tests; T-R03G1608-049 names the records.
