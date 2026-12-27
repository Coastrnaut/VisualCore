# Implementation Plan: R03-G16-08 — Color Vaults: Persistence, privacy and offline paid completion

**Branch**: `r03-g16-08-persistence-privacy-and-offline-pai` (spec directory only; work on `main`) | **Date**:
2026-12-26 | **Spec**: [spec.md](spec.md) | **Research**: [research.md](research.md)

Built on 2026-12-26 and 2026-12-27; the records stand under the run-check names below. Numbers marked "model" come from
the stand-alone Python script `model/run_all.py` and are
predictions. Numbers marked "measured" come from recorded run-checks of earlier gates. VC stands for
`Packages/VisualCore/Sources`, R3 for `Packages/ExperiencesRound03`, CV for `R3/ColorVaults`.

## Summary

Color Vaults gets its saved state, its experience core and its offline completion proof on the shared puzzle save
family. Two rules are lifted first.

- **Lift L1:** the optional last tick (check, JSON writing, JSON reading). Polar Waveglass adopts it with equal bytes.
- **Lift L2:** two opt-in guide records, `guide.card` and `guide.step`, in the shared session and core parts. Only Color
  Vaults declares them here.
- **Core (pure):** `ColorVaultsSolutions.swift`; the play state, restore check and outcome parser in
  `ColorVaultsPlay.swift`.
- **Scene (pure):** `ColorVaultsSave.swift` and `ColorVaultsExperienceCore.swift`.
- **Experience (iOS):** one still test. No drawing, shader, presenter or app code changes.

Exact signatures: [contracts/lifts.md](contracts/lifts.md), [contracts/persistence.md](contracts/persistence.md).
States, fixtures and sizes: [data-model.md](data-model.md).

**Model result:** 131 PROBE lines, 0 failed checks, SHA-256 of `probe.txt`
`5fff5f5cd35ae9d0f27f6389334a993ec88f3b4bcb3694c43beb55a82b37b3fe`. Its encoder and digest code first reproduce five
committed Polar Waveglass saves and states digest for digest.

## Technical Context

**Language/Version**: Swift 6 with strict concurrency and typed throws. No GLSL change; no Swift/GLSL boundary is
touched.

**Primary Dependencies**: VisualCore only. `ColorVaultsScene` and `ColorVaultsSceneTests` gain the product
`VisualCorePersistence` (`R3/Package.swift`, the two targets of these names). No other edge changes.

**Storage**: one JSON payload (schema 2) of at most 65,536 bytes in the shared envelope. The shell writes it through
`SavedStateStore`.

**Testing**: SwiftPM on the host; `scripts/xcodebuild_package.py` on iOS 27.2 from an export. iOS 26.5 at X-R03-G16.

**Target Platform**: iOS and iPadOS through the one VisualCore app; macOS for host tests.

**Project Type**: a premium experience of one app; library targets only.

**Performance Goals**: save plus restore of the large built save under 1 second on the host, printed and never
asserted on CI. Polar Waveglass's worst case was 51,747 bytes and 60 ms (measured, R03-G09-08).

**Constraints**: no network, store, clock, random source or identifier. Integers, booleans, `null` and fixed texts only.
No physical device before ImplementationLock-100.

**Scale/Scope**: 100 levels, 14 states, 57 malformed saves, 6 migrations, 14 controls.

**Memory budget**: one catalog per process (cached), at most 100 kept solutions of 64 actions, one watched play, one
payload of 64 KiB while saving. No mesh, texture, program or framebuffer.

## Constitution Check

Version 2.21.0. No deviation; the last column was checked again after the contracts were written.

| Principle | Before research | After design |
|---|---|---|
| I Proven renderer only | pass: no renderer code | pass: stills use the existing lit drawing |
| II App-neutral public API | pass: lifts speak of ticks and guide facts, no game | pass: no game name in a signature |
| II-a Reference preserved and proven | pass: shared code changes, so the regression runs | pass: two chunks, fresh clone |
| III GPU lifecycle, thread ownership | pass: no GL object | pass: value types; still test on the main actor |
| IV Host-testable, test-first | pass: everything but the stills is pure | pass: tests of each window by another agent |
| V Implementation before devices | pass: host and simulator | pass: device rows prepared, disabled |
| VI Evidence over assertion | pass: run-checks; model labelled | pass: pins after two agreeing runs |
| VII Native, accessible UI | pass: no UI here | pass: guide records keep read cards and tutorial progress |
| VIII Public Apple APIs, privacy | pass: Foundation only | pass: closed key sets, source audit |
| IX Bounded untrusted input | pass: 64 KiB, strict JSON | pass: 57 malformed saves, order fixed, no trap |
| X Licensing and provenance | pass: own code | pass: no new asset or dependency |
| XI One app | pass: existing targets | pass: no target, scheme or identifier |
| XII One purchase, no advertising | pass: entitlement stays in the shell | pass: audit finds no store reference |
| XIII Code-driven visuals | pass: no asset | pass: stills come from the renderer |
| Reuse (project rule 13) | pass: two lifts instead of copies | pass: `///` docs, API baseline, tests, regression |

**Complexity Tracking**: none.

## Architecture

```text
 app shell (exists)                      this gate
 PurchaseController ── may open? ─┐
 SavedStateStore ── payload ──► ExperienceEngine ──► ColorVaultsExperienceCore (CV/Scene)
                                                        │ constants, vault.turn, recordsGuide
                                                        ▼
                                     PuzzleExperienceCore + PuzzleSession   (VC, lift L2)
                                                        │
                    ColorVaultsSave = PuzzleSave<ColorVaultsGame>           (VC form, L1 tick)
                                                        │
                    ColorVaultsPlay.restoreCheck · VaultSolutions           (CV/Core)
                                                        │
                    RingTurns.holds · PlayRestoreCheck · KeptSolutions      (VC, L1 check)
```

**Dependency graph** (no new edge inside VisualCore): `ColorVaultsCore` → Math, Simulation, Experience;
`ColorVaultsScene` → `ColorVaultsCore`, Experience, **Persistence (new)** and its existing products;
`ColorVaultsExperience` → unchanged.

**Call and data flow**

- *Act:* engine → `apply(_:)` → input check → `playAction` → `Game.perform` → trace, ladder, progress, kept list.
- *Save:* `snapshotPayload` → `PuzzleSave.encoded` → `playObject` with `tickValue` → canonical bytes; digest beside it.
- *Restore:* size → JSON → level → progress → locked → play object → `restoreCheck` → kept list → settings → replay →
  session with empty undo list → the engine compares the digest.

**Context lifecycle and isolation.** All new types are `Sendable` values without a GL context, actor or lock. The one
shared value is the immutable catalog behind `BundledCatalogCache`. The renderer reads only `VaultSetting`.

**Numeric stability.** Integers only. Shifts are checked before use as a subscript and never reduced. `movesSpent − 1`
is formed only for 0 … budget. JSON integers outside `Int` are refused by `StrictJSON.integer`.

**Fail-closed paths.** Every failure of a restore throws a typed refusal before a session exists. An unknown control is
refused by the input check. A missing catalog level gives nil, never a trap.

## Decisions

| # | Decision | Rejected | Where |
|---|---|---|---|
| 1 | Shared save, session and core; the game writes four things | an own save type | D1 |
| 2 | Three small functions for the optional tick | an overload of `countersInRange` | D2 |
| 3 | Guide records as opt-in controls after the tail | a setter; an argument of `tailControls` | D3 |
| 4 | Moves rule by `RingTurns.holds` | a range check (accepts impossible plays) | D4 |
| 5 | Outcome parser that checks order | a text round trip (accepts `2-1`) | D5 |
| 6 | Limit stays 65,536 bytes; bound asserted | a raised limit | D6 |
| 7 | Bad kept solution proven per layer | a changed test catalog | D7 |

## Project Structure

### Documentation (this feature)

```text
specs/r03-g16-08-persistence-privacy-and-offline-pai/
  spec.md  plan.md  research.md  data-model.md  quickstart.md  tasks.md (next step)
  contracts/lifts.md  contracts/persistence.md  checklists/
```

### Source Code (one writer per file)

Agents A to D write; the lead builds, tests, pins and commits. No agent tests its own source.

| File | Writer | Window |
|---|---|---|
| `VC/VisualCoreSimulation/PlayRestoreCheck.swift` (edit) | A | 1 |
| `VC/VisualCoreExperience/PuzzleSaveParts.swift` (edit) | A | 1 |
| `VC/VisualCoreExperience/PuzzleSession.swift`, `PuzzleCoreParts.swift`, `PuzzleExperienceCore.swift` (edits) | A | 1 |
| `Packages/VisualCore/Tests/VisualCoreSimulationTests/PlayRestoreCheckTests.swift` (edit) | B | 1 |
| `Packages/VisualCore/Tests/VisualCoreExperienceTests/PuzzleSavePartsTests.swift`, `PuzzleSessionTests.swift`, `PuzzleCorePartsTests.swift`, `PuzzleExperienceCoreTests.swift` (edits) | B | 1 |
| `docs/api/visualcore-public-api.txt` | lead | 1 |
| `R3/PolarWaveglass/Core/PolarWaveglassPlay.swift`, `R3/PolarWaveglass/Scene/PolarWaveglassSave.swift` (edits) | A | 2 |
| `docs/apps/polar-waveglass/package-manifest.json` | lead (tool) | 2 |
| `CV/Core/ColorVaultsSolutions.swift` (new), `CV/Core/ColorVaultsPlay.swift` (edit) | C | 3 |
| `CV/CoreTests/ColorVaultsSolutionsTests.swift`, `ColorVaultsPlayRestoreTests.swift`, `ColorVaultsPrivacyAuditTests.swift` (new) | D | 3 |
| `R3/Package.swift` (edit; shared with other gates) | lead | 4 |
| `CV/Scene/ColorVaultsSave.swift`, `CV/Scene/ColorVaultsExperienceCore.swift` (new) | C | 4 |
| `CV/SceneTests/ColorVaultsSaveTests.swift`, `CV/SceneTests/Fixtures/save-fixtures.json` (new) | B | 4 |
| `CV/SceneTests/ColorVaultsExperienceCoreTests.swift` (new) | A | 4 |
| `CV/ExperienceTests/ColorVaultsPersistenceStillTests.swift` (new) | D | 5 |
| `docs/apps/color-vaults/stills-persistence/ios27/` (four PNG files, `SHA256SUMS`) | lead | 5 |
| `README.md`, `docs/automatedtesting.md`, `tasks.md`, ledger, catalog | lead | 6 |

### What each test file must show

| File | Tests |
|---|---|
| `PlayRestoreCheckTests` | nil and integer ticks around 0, moves − 1 and moves, open and judged; `Int.max`, −1 |
| `PuzzleSavePartsTests` | null, 0, `Int.max` written and read back; missing, true, "0", 0.5, 1.0 → `damaged` |
| `PuzzleSessionTests`, `PuzzleCorePartsTests`, `PuzzleExperienceCoreTests` | the table of lifts.md; default list still 12; opted-in list 14 with the old one as prefix; an undeclared `guide.card` is unknown; ladder, trace and aided unchanged |
| `ColorVaultsSolutionsTests` | 100 witnesses verify; counterexample 3 fails; cv-001's witness holds on cv-023; undo after a failed check |
| `ColorVaultsPlayRestoreTests` | the moves walk on cv-003, cv-041, cv-081; every check in order; parser on all 40,800 boards; fingerprint bytes unchanged |
| `ColorVaultsPrivacyAuditTests` | every shipped source is clean; a seeded source fails; keys of the play state |
| `ColorVaultsSaveTests` | 14 pinned saves; 6 migrations; refused: schema 3, a damaged schema 1 progress, a schema 1 progress whose last level is locked; 57 malformed; the large built save and the upper bound; flipped bytes; time printed |
| `ColorVaultsExperienceCoreTests` | 14 pinned states and their restores; controls; codes; guide records; watching; 100-level completion; conformance; engine refusal |
| `ColorVaultsPersistenceStillTests` | two equal pairs |

## Commit order

One window is one commit with its tests; window 4 has two, the scene and then its pins. A push follows the visible pass
of `python3 scripts/prepush_scan.py`.

1. **Lift.** L1 and L2 with tests, `///` docs and API baseline. Rows 1 … 9.
2. **Adopt.** Polar Waveglass's two sources and its manifest in the same commit. Rows 10 … 17, then the reference
   regression (rows 18 … 22), which needs only windows 1 and 2.
3. **Core.** Solutions, play state, restore check. Rows 23 … 25.
4. **Scene.** `Package.swift`, save, experience core. First commit without pins; the pins
   follow after rows 27 and 28. Rows 26 … 33.
5. **Experience.** Still test, export, simulator pass, stills. Rows 34 … 39.
6. **Close.** Documents, script tests, converge until empty, seal, record, README row, catalog. Rows 40 … 46.

Agents may draft windows 3 to 5 while window 1 is tested, in files that the running build does not compile.

## Run-checks

Each row is `python3 scripts/migration_ledger.py run-check --gate R03-G16-08 --name <name> -- <argv>`, run from the
repository root. `<base>` is the commit before window 1. `<export>` is the `git archive` export, `<clone>` a fresh
clone, both given as relative paths. In the table `\|` stands for a plain `|`. A retry gets a new suffix. A filter that
matches nothing exits 0, so every test row must show its test count. Minutes are estimates from the measured runs of
R03-G09-08 and R03-G16-07 where those exist; each argv stays under 540 s. Rows 15, 22, 25, 38 and 39 compare with
`<base>`. When one shows a change that another gate committed, the failed run is kept, that commit is named, and the
row is repeated under a new suffix for each commit of this gate (`<commit>^ <commit>`).

| # | Name | Argv | Expectation | Min |
|---|---|---|---|---|
| 1 | `baseline-shared` | `git diff --exit-code --stat def7a1188 -- Packages/VisualCore Packages/VisualCoreRendering docs/api Packages/ExperiencesRound03/PolarWaveglass` | exit 0: shared code is as read for this plan; otherwise read the difference first | 1 |
| 2 | `baseline-cv` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests` | exit 0, 185 tests in 13 suites | 2 |
| 3 | `api-before` | `python3 scripts/check_public_api.py` | exit 0; 6,592 declarations, 0 undocumented | 1 |
| 4 | `lift-tick` | `timeout 540 swift test --package-path Packages/VisualCore --filter '(PlayRestoreCheck\|PuzzleSaveParts)Tests'` | exit 0; more than today's 34 tests | 1 |
| 5 | `lift-guide` | `timeout 540 swift test --package-path Packages/VisualCore --filter '(PuzzleSession\|PuzzleCoreParts\|PuzzleExperienceCore)Tests'` | exit 0; more than today's 55 tests | 1 |
| 6 | `vc-host` | `timeout 540 swift test --package-path Packages/VisualCore` | exit 0 (last 54 s) | 1 |
| 7 | `api-update` | `python3 scripts/check_public_api.py --update` | exit 0, 0 undocumented; about 5 or 6 lines more. `--update` accepts a removal too, so `git diff --numstat -- docs/api/visualcore-public-api.txt` must also show 0 deleted lines | 1 |
| 8 | `api-after` | `python3 scripts/check_public_api.py` | exit 0 against the updated baseline | 1 |
| 9 | `type-scan-vc` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | exit 0; no warning in a changed file. First remove the `VisualCoreSimulation*.build` and `VisualCoreExperience*.build` folders of this scratch path; count the new objects | 1 |
| 10 | `polar-host` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'PolarWaveglass(Solutions\|PlayRestore\|PrivacyAudit\|Play\|Save\|ExperienceCore)Tests'` | exit 0, all pins hold | 1 |
| 11 | `polar-save-pins` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassSaveTests.swift 361 374` | equal | 1 |
| 12 | `polar-state-pins` | `python3 scripts/compare_line_range.py <base> Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassExperienceCoreTests.swift 60 73` | equal | 1 |
| 13 | `polar-manifest-write` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass --write` | written, in the adoption commit | 1 |
| 14 | `polar-manifest-since` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass --since <base> --allow Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPlay.swift Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassSave.swift` | 2 allowed changes, curriculum and shader pins unchanged | 1 |
| 15 | `nine-unedited` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/HarmonicHelix Packages/ExperiencesRound03/RippleClockwork Packages/ExperiencesRound03/PrismSymphony Packages/ExperiencesRound03/HarmonicArchipelago Packages/ExperiencesRound03/ColorAlchemySpires Packages/ExperiencesRound03/BesselFountain Packages/ExperiencesRound03/GradientLocksmith Packages/ExperiencesRound03/PhasePrism Packages/ExperiencesRound03/PolarWaveglass ':(exclude)Packages/ExperiencesRound03/PolarWaveglass/Core/PolarWaveglassPlay.swift' ':(exclude)Packages/ExperiencesRound03/PolarWaveglass/Scene/PolarWaveglassSave.swift'` | exit 0, no output | 1 |
| 16 | `nine-not-opted-in` | `git grep -L recordsGuide -- 'Packages/ExperiencesRound03/*/Scene/*ExperienceCore.swift'` | prints exactly the nine cores (after window 4 still nine: Color Vaults is not listed) | 1 |
| 17a | `nine-host-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '(HarmonicHelix\|RippleClockwork\|PrismSymphony\|HarmonicArchipelago)(Save\|ExperienceCore\|PrivacyAudit)Tests'` | exit 0, 12 suites; control lists, bytes and digests pinned there | 2 |
| 17b | `nine-host-b` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '(ColorAlchemySpires\|BesselFountain\|GradientLocksmith\|PhasePrism\|PolarWaveglass)(Save\|ExperienceCore\|PrivacyAudit)Tests'` | exit 0, 15 suites | 2 |
| 18 | `clone-equal-vc` | `git diff --no-index --exit-code --stat Packages/VisualCore/Sources <clone>/Packages/VisualCore/Sources` | exit 0, no output | 1 |
| 19 | `clone-equal-vcr` | `git diff --no-index --exit-code --stat Packages/VisualCoreRendering/Sources <clone>/Packages/VisualCoreRendering/Sources` | exit 0, no output | 1 |
| 20 | `reference-1` | `python3 <clone>/scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | 3 steps pass (last 30 to 56 s) | 1 |
| 21 | `reference-2` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | 4 steps pass (last 51 to 81 s) | 2 |
| 22 | `vcr-unchanged` | `git diff --exit-code --stat <base> -- Packages/VisualCoreRendering External Vendor` | exit 0, no output | 1 |
| 23 | `cv-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'ColorVaults(Solutions\|PlayRestore\|PrivacyAudit)Tests'` | exit 0, 3 suites | 1 |
| 24 | `cv-core-earlier` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests` | exit 0; the 185 earlier tests and the new ones; fingerprint and progress pins hold | 2 |
| 25 | `cv-play-tests-unedited` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsPlayTests.swift Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsProgressTests.swift Packages/ExperiencesRound03/ColorVaults/CoreTests/ColorVaultsReplayTests.swift` | exit 0, no output | 1 |
| 26 | `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 | 1 |
| 27 | `cv-save-1` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'ColorVaults(Save\|ExperienceCore)Tests' --skip DigestPinsAreWellFormed` | exit 0; prints the PROBE lines of contracts/persistence.md; the printed time is below 1 second; the 28 digests are compared with the model | 1 |
| 28 | `cv-save-2` | as `cv-save-1` | exit 0; the same 28 digests | 1 |
| 29 | `cv-save-pinned` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'ColorVaults(Save\|ExperienceCore)Tests'` | exit 0 with the pins written in; no placeholder left | 1 |
| 30 | `type-scan-cv` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | exit 0; no warning in a Color Vaults or Polar Waveglass file; first remove their `ColorVaults*.build` and `PolarWaveglass*.build` folders of this scratch path | 1 |
| 31 | `cv-api` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/ColorVaults --baseline .build/r03g1608-cv-api.txt --update` | 0 undocumented | 1 |
| 32 | `ci-mirror-f` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaults` (filter re-read from `ci.yml`) | exit 0; below 432 s (last 119 s) | 3 |
| 33 | `cv-no-store-link` | `git grep --no-index -L -F -e VisualCoreStore -- Packages/ExperiencesRound03/Package.swift` | prints the file: no target of the package links the store | 1 |
| 34 | `sim-build-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing --result-name r03g1608-build-27` | exit 0 (last 98 s) | 2 |
| 35 | `persist-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsCoreTests/ColorVaultsSolutionsTests ColorVaultsCoreTests/ColorVaultsPlayRestoreTests ColorVaultsSceneTests/ColorVaultsSaveTests ColorVaultsSceneTests/ColorVaultsExperienceCoreTests ColorVaultsExperienceTests/ColorVaultsPersistenceStillTests --result-name r03g1608-persist-27` | exit 0; the pins of the host hold; the two still pairs are equal | 2 |
| 36 | `stills-27` | as `persist-27` with only `ColorVaultsExperienceTests/ColorVaultsPersistenceStillTests` and `--result-name r03g1608-stills-27`; `TEST_RUNNER_VC_WRITE_STILLS` is exported in the shell | exit 0; four PNG files with the hashes that `persist-27` printed | 1 |
| 37 | `stills-copy-equal-27` | `python3 scripts/compare_stills.py --a docs/apps/color-vaults/stills-persistence/ios27 --b <export>/docs/apps/color-vaults/stills-persistence/ios27 --ids persist-cv081-before persist-cv081-after persist-cv041-watch-last persist-cv041-witness --limit 0` | worst 0/255 over 4 stills; `SHA256SUMS: ok` | 1 |
| 38 | `earlier-stills` | `git diff --exit-code --stat <base> -- docs/apps/color-vaults/stills docs/apps/color-vaults/stills-lit docs/apps/color-vaults/stills-input docs/apps/color-vaults/stills-guide` | exit 0, no output | 1 |
| 39 | `cv-drawing-unchanged` | `git diff --exit-code --stat <base> -- Packages/ExperiencesRound03/ColorVaults/Experience Packages/ExperiencesRound03/ColorVaults/Core/Resources` | exit 0, no output | 1 |
| 40 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 1 |
| 41 | `steering` | `python3 scripts/validate_autocreator.py` | exit 0 | 1 |
| 42 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (run-check with `--timeout 900`) | exit 0, run alone (last 52 s) | 1 |
| 43 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` (as 42) | exit 0, run alone | 1 |
| 44 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` (as 42) | exit 0, run alone (last 344 s) | 6 |
| 45 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | the state as printed, open runs named; may be deferred (owner, 2026-12-26) | 1 |
| 46 | `catalog` | `python3 scripts/build_catalog.py --check` | exit 0; last, after any `planning_index.py build` | 1 |

**Pin rule.** Rows 27 and 28 must print the same 28 digests before any is written into a test. They are then compared
with data-model.md. A difference from the model is explained before the pins are written. Row 35 repeats the pins on
iOS 27.2.

**Simulator matrix.** iOS 27.2: rows 34 … 36. iOS 26.5: carried to X-R03-G16. Physical devices: none before
ImplementationLock-100. The device rows (suspend, terminate and relaunch on each device; flight mode) are written for
the later campaign and stay disabled.

## Later gates

- **R03-G16-10:** the presenter sends the guide records; all nine integrated games are repaired before X-R03-G16. Eight
  opt in with `recordsGuide`; Harmonic Helix has its own core and needs its own edit. It also writes the stored example
  of save schema 1.
- **X-R03-G16:** registers that example and makes the iOS 26.5 stills.

## Pre-mortem

It is January 2027 and the gate went wrong. The likely causes:

| # | What happened | Answer in this plan |
|---|---|---|
| 1 | The largest save passed 65,536 bytes and a finished game could not be restored. | Largest honest save 57,042 and bound 59,234 (model); the test asserts the bound and a built save of 56,642; the catalog is fixed; a larger one needs a schema change. |
| 2 | The CI job of group f ran out of time. | Last 119 s; the new tests are short; warning at 432 s, a new group above 459 s, measured in row 32. |
| 3 | A change of the shared session altered a digest of a shipped game. | Opt-in; rows 10 … 17 with pinned bytes, digests and control lists. |
| 4 | Polar Waveglass refused a save with another reason than before. | `tick` stands in the old place; its malformed fixtures run unedited. |
| 5 | The moves rule accepted a play nobody can play. | `RingTurns.holds`, compared with a full walk on three levels. |
| 6 | A changed outcome text was believed. | Parser with order checks; six malformed texts; the commit is judged again. |
| 7 | The undo after a failed check lost the kept solution. | `commitEntersHistory` false, with its own regression test. |
| 8 | A pin was taken from a wrong run, or from the model. | Two agreeing host runs, then iOS 27.2; the model only predicts. |
| 9 | The seen cards still came back after a relaunch. | State 14 proves the save; the presenter of R03-G16-10 must send the records, which is written down as owed. |
| 10 | The manifest of Polar Waveglass was stale and CI failed. | Rows 13 and 14; the manifest is in the adoption commit. |
| 11 | Long literals made the CI compiler time out. | Two type-check scans after removing the module folders; tests use loops and fixtures. |
| 12 | The simulator run hung on a file under the Documents folder. | Export outside it; time limit in the runner. |
| 13 | A second gate edited `Package.swift` at the same time. | The lead alone edits it, in window 4, after a look at the working tree. |
| 14 | Chromatic logic became visually complex: the restored vault looked different although its digest was equal. | Two byte-equal still pairs through the lit drawing; the drawing reads only the setting. |
| 15 | A bad kept solution blocked the whole save in the app. | Known rule of the engine, tested per layer; it needs a changed catalog, and the catalog is fixed. |
