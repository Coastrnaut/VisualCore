# Implementation Plan: R03-G16-09 — Color Vaults: Unit, integration, simulator and shader regression

**Branch**: `r03-g16-09-unit-integration-simulator-and-shad` (spec directory only; work on `main`) | **Date**:
2026-12-27 | **Spec**: [spec.md](spec.md) | **Research**: [research.md](research.md)

`VC` = `Packages/VisualCore/Sources`, `P` = `Packages/ExperiencesRound03`, `CV` = `P/ColorVaults`, `PW` =
`P/PolarWaveglass`. "Model" marks figures of a read-only Python script; they are predictions. Nothing of this plan was
built or run, except a type check of the contract sections named in contracts/regression.md.

**Corrected at tasks, 2026-12-27**: the adoption is proven on iOS and the reference regression runs before the simulator
pass, so the VisualCore window closes early (K1, K2); three builds have three names (K3); rows 20, 21 and 25 judge this
gate's own commits (K4); `<base>` also follows the repair commit of R03-G17-06 (K5); documents come before `docs` (K6).

**Amended at analyze, 2026-12-27** (A1 to A17, listed in spec.md): parity can fail on a wrong tier; the alteration test
covers a renamed key and one digit against all 15 texts; the replay drops the witness's own check; the VisualCore window
is claimed at step 1, not at step 0.

## Summary

- **Core**: `ColorVaultsRegression` replays and re-solves the 100 vaults and names each fault by level and part.
- **Scene**: `ColorVaultsGolden`, the 22 frames as data.
- **iOS tests**: frames and 15 shader texts, 33 more parity grids (46 in all, for 44 pairs), one session of 12
  checkpoints, 12 memory cycles.
- **Script**: `color_vaults_regression.py`, settings only.
- **Two lifts first** into VisualCoreTestSupport: the check after a stale action and the prepared core of a memory
  cycle. Color Vaults and Polar Waveglass call them.

Rules, levels, looks, shaders, input and saves do not change. Signatures:
[contracts/regression.md](contracts/regression.md). Data: [data-model.md](data-model.md).

## Technical Context

| Item | Value |
|---|---|
| Language | Swift 6 mode, GLSL ES 3.00 (read, not changed), Python 3 |
| Targets | iOS 26.0, macOS 15.0 for host tests |
| Tests | Swift Testing; XCTest in the edited parity suite |
| Dependencies | the package's own; no new product link |
| Storage | two JSON fixtures, 22 PNG files |
| Scale | 100 levels, 751 turns, 22 frames, 15 texts, 44 pairs, 12 checkpoints, 12 cycles |
| Limits | new host tests 30 s together; each simulator command 540 s; host mirror 432 s |

No open question is left.

## Architecture

```text
ColorVaultsCurriculum.json (read only)
        |
ColorVaultsCore ------ ColorVaultsRegression ------> RegressionCheck (VisualCoreExperience)
        |                        ^
        |                  CoreTests: 100 levels, alterations 1-7, 10
ColorVaultsScene ----- ColorVaultsGolden ----------> GoldenFrameSet (VisualCoreExperience)
        |                        ^
        |                  SceneTests: list, tiers, alterations 8, 9
ColorVaultsExperience (no source change)
        |
ExperienceTests (iOS): GoldenFrame | LookParity | Session | Memory
        |                    |            |          |
        v                    v            v          v
 GoldenFrameRender     ParityRun   PuzzleSessionScript  PuzzleMemoryCycles     (shared)
        |                                 |
 golden-frames.json, pins     session-transcript.json
        \_________________________________/
                         |
        color_vaults_regression.py -> experience_regression.py: one summary
```

Package graph: unchanged. ColorVaultsCore and ColorVaultsScene link VisualCoreExperience already
(`P/Package.swift:653`, `:677`).

### Call and data flow

1. **Vault**: entry → `ColorVaultsReplay.actions` (turns, then its check) → fresh play → setting; entry level → solver →
   witness; both compared with the stored entry → parts.
2. **Frame**: `GoldenFrame` → entry, setting, look → `ColorVaultsLitDrawing` → offscreen RGBA → SHA-256 → manifest.
3. **Text**: program class → expanded source → SHA-256 → pin table.
4. **Session**: pointer, key or accessibility event → input view → output → host → core → snapshot → view, panel,
   drawing → checkpoint.
5. **Pins**: written only by a run with the switch, in the export; copied back and committed by the lead.

## Decisions

| Id | Decision | Rejected |
|---|---|---|
| D1 | Checker on `RegressionCheck`, shaped as Polar Waveglass | `ColorVaultsReplay.verify`: no part names |
| D2 | A contrast difference is named `target` | an eighth part |
| D3 | Alterations with exact lists from the model; cv-029 for the second setting | a search at test time |
| D4 | `start` beside the shared 21-frame check | a new shared parameter |
| D5 | Swift Testing for new suites; no XCTest helper that asserts | leaks that pass unseen |
| D6 | Tier rotation in the suite's `prepare` closure | a change of VisualCoreRendering |
| D7 | No new test for the picture after a memory warning: the lit still suite has it | a second test of the same rule |
| D8 | Lift both repeated bodies | a ninth and a seventh copy |
| D9 | An own VisualCore commit with its own baseline update and reference run | a window shared with other gates |
| D10 | `<base>` and the write run come after R03-G17-06's adoption in Color Vaults and its repair commit | pins of a moving tree |
| D11 | Stills are drawn again in the check run | comparing a file with its copy |
| D12 | Shader pins are taken from a second, throwing expansion | the drawing's table, which hides a failed include |

Reasons: [research.md](research.md).

## Constitution Check

| Principle | Result before and after design |
|---|---|
| I Proven renderer only | pass: frames come from the existing GL ES path; no program changes |
| II App-neutral public API | pass: two test-support additions without a game's name; baseline in the same commit |
| II-a Preserve the reference | pass when proven: VisualCore changes, so all seven reference steps run (rows 23, 24) |
| III GPU lifecycle and threads | pass: main actor; every host is destroyed and its leaks are counted |
| IV Host-testable, test-first | pass: checker and frame list are pure; tests come before sources |
| V Implementation before devices | pass: device rows prepared and disabled |
| VI Evidence over assertion | pass: pins only from a recorded run; no iOS 26.5 result here; model figures are marked |
| VII Native, accessible UI | pass: labels and values are pinned in the transcript; audits wait for devices |
| VIII Public Apple APIs, privacy | pass: no network, account or personal data |
| IX Bounded untrusted input | pass: altered entries, saves and manifests are refused by name |
| X Licensing and provenance | pass: own code and own pictures |
| XI One app | pass: no target, no registration |
| XII One purchase, no advertising | pass: no store code |
| XIII Code-driven visuals, reuse | pass: no asset; copy check below, two bodies lifted |

After the design: no violation, no exception to track.

## Copy check

| Piece | Grep | Found | Result |
|---|---|---|---|
| catalog check, entry parts, replay | `enum RegressionCheck` | `VC/VisualCoreExperience/RegressionCheck.swift:20` | shared, used |
| stored witness | `static func witness(` | `CV/Core/ColorVaultsCurriculum.swift:518` | own, used |
| two-level copy, bands, part lists | `enum RegressionExpect` | `VC/VisualCoreTestSupport/RegressionExpect.swift:30`, `RegressionKeys.swift:37` | shared, used |
| frame list and render loop | `enum GoldenFrameSet`, `enum GoldenFrameRender` | shared | used |
| manifest, text pins, drawing problems | `enum GoldenManifest`, `enum ShaderSourcePins`, `struct GoldenDrawingState` | shared | used |
| pairs of class and tier | `static func tierCases<` | `ParityTierPairs.swift:70` | shared, used |
| save alterations | `enum PuzzleSaveAlteration` | `PuzzleSaveAlteration.swift:21` | shared, used |
| tiers outside digest and save | `enum TierChecks` | `RegressionExpect.swift:99` | shared, used |
| session steps 3 and 9 to 12 | `enum PuzzleSessionScript` | `PuzzleSessionScript.swift:100` | shared, used |
| check after a stale action | `static func staleProblems` | 5 functions, 3 inline forms | **lift** (D8) |
| prepared core of a memory cycle | `static func prepare(cycle:` | 6 equal bodies, 3 that start alike | **lift** (D8) |
| refusal report of a session host | `func reportRefusal` | 9 games, game-typed | not lifted: O3 allows two |
| announcement log | `class PolarGuideLog` | game-typed | not copied: `SceneOutputLog<String>` |
| drawing of an entry | `static func drawing(` | `ColorVaultsLitStillTests.swift:224` | own, used |
| touch sweep | `static func sweep(` | `ColorVaultsInputTests.swift:198` | own, used |
| witnesses through the core | `theHundredWitnessesCompleteTheGameOffline` | `ColorVaultsExperienceCoreTests.swift:542` | exists; not repeated |

## Files

One writer per file. "Lead" also owns every shared file.

| File | Change | Writer |
|---|---|---|
| `VC/VisualCoreTestSupport/PuzzleSessionScript.swift` | add `staleProblems` | A |
| `VC/VisualCoreTestSupport/PuzzleMemoryCore.swift` | new | A |
| `Packages/VisualCore/Tests/VisualCoreTestSupportTests/PuzzleSessionStaleTests.swift` | new, 3 tests | A |
| `Packages/VisualCore/Tests/VisualCoreTestSupportTests/PuzzleMemoryCoreTests.swift` | new, 3 tests on `TallyCore` and a four-tier core over `TallyGame` | A |
| `docs/api/visualcore-public-api.txt`, `Packages/VisualCore/README.md` | baseline; one row | lead |
| `PW/ExperienceTests/PolarWaveglassSessionTests.swift`, `PolarWaveglassMemoryTests.swift` | the two bodies call the lifts | B |
| `docs/apps/polar-waveglass/package-manifest.json` | written by its tool | lead |
| `CV/Core/ColorVaultsRegression.swift` | new | C |
| `CV/CoreTests/ColorVaultsRegressionTests.swift` | new, 13 tests | C |
| `CV/Scene/ColorVaultsGolden.swift` | new | D |
| `CV/SceneTests/ColorVaultsGoldenTests.swift` | new, 6 tests | D |
| `CV/ExperienceTests/ColorVaultsGoldenFrameTests.swift` | new, 4 tests, 15 pins | E |
| `CV/ExperienceTests/ColorVaultsLookParityTests.swift` | tiers; 2 more tests | F |
| `CV/ExperienceTests/ColorVaultsHighlightParityTests.swift` | header comment, line 17 only | F |
| `CV/ExperienceTests/ColorVaultsSessionTests.swift` | new, 1 test | G |
| `CV/ExperienceTests/ColorVaultsMemoryTests.swift` | new, 1 test | H |
| `CV/ExperienceTests/Fixtures/golden-frames.json`, `session-transcript.json` | new, empty first, then from the run | lead |
| `P/Package.swift` | one line, below | lead |
| `scripts/color_vaults_regression.py` | new | I |
| `scripts/test_scripts.py` | one class, handed over by I | lead |
| `docs/apps/color-vaults/stills-golden/ios27/` | 22 PNG files, `SHA256SUMS` | lead |
| `README.md`, `docs/automatedtesting.md`, planning index, catalog | status, lessons, regenerated | lead |

`P/Package.swift`, target `ColorVaultsExperienceTests` (its `path` is line 743):

```swift
                    path: "ColorVaults/ExperienceTests",
                    // R03-G16-09: the golden manifest and the session transcript.
                    resources: [.copy("Fixtures")]),
```

SwiftPM refuses a resource path that does not exist, so both fixtures are in the same commit. First content:
`{"frames": {}, "schema": 1}` and `{"checkpoints": [], "schema": 1}`. The iOS suites fail on them by name; host tests do
not read them.

### Tests

- **ColorVaultsRegressionTests** (13): five bands of 20 levels without a failure (one test, five arguments);
  `digestIsPinned`; parts and item names; 751 turns; an untouched pair; dropped turn; reversed route with cv-061,
  cv-081, cv-100 and the one-turn control; budget with the control at 5; move count; second setting; target; contrast;
  digest.
- **ColorVaultsGoldenTests** (6): list and order; four tiers equal four looks; tiers on `mid-cv-081`; cv-001's witness
  played at each tier gives one digest and one save; the flipped key byte and the restore that throws; the reversed last
  turn of cv-021.
- **Script class** `ColorVaultsRegressionTests(GameRegressionScriptCase, unittest.TestCase)`: `TOOL`
  "color_vaults_regression", `NAME` "color-vaults", `MODULE` "ColorVaults", `HOST_FAILING` "digestIsPinned", `SUITES`;
  no `PRESENTER`, no `EXPERIENCE`; seven `test_…` methods of its own, one for each `check_…` body of the shared class.
  The shared class has no test method, so constants alone would run nothing. Its name puts it in group `[A-L]`.

### Lists that must learn of the new files

| List | Now | Later |
|---|---|---|
| `P/Package.swift` | resources line | – |
| `scripts/test_scripts.py` | the script class | candidate and linked-product lists at R03-G16-10 |
| `.github/workflows/ci.yml` | nothing: group f filters `ColorVaults` | – |
| `scripts/check_package_manifest.py` `EXPERIENCES` | nothing | R03-G16-10 |
| `scripts/release_check.py`, device rows | nothing | R03-G16-10, X-R03-G16 |
| planning index, catalog | regenerate with the spec directory | at the record |

## Boundaries and safety

- **Swift and GLSL**: no uniform, include or program changes. The parity fragments call `cv_shadeLinear` as today; only
  the look given to `ColorVaultsShaders.setLookUniforms` differs by tier. The CPU side is `VaultShading.color`.
- **GL context life**: golden frames share one host; each replaced drawing must hold 0 parts. Session: one host per
  half, destroyed before the restore and at the end. Memory: one host per drawing and cycle, made only after the last
  one is gone.
- **CPU isolation**: Core and Scene files import no UIKit and no renderer; they run on the host.
- **Numbers**: the checker uses integers. Parity compares bytes with a bound of 2. Frame digests are compared in debug
  builds and on one runtime only.
- **Fail-closed paths**: contracts/regression.md, last section.
- **Memory of the tests**: 22 frames of at most 4 MB of pixels, one at a time; 12 checkpoint frames of 64 KB.
- **Device automation**: prepared as text only: frame time and memory at each tier on D1 to D3 (SC-008), 16 MB rule
  replaced by the campaign's bound. Disabled until ImplementationLock-100.

## Rulings of the lead (2026-12-27)

- **Lifts (D8)**: both bodies are lifted, in this gate's own VisualCore commit with its own reference regression (D9).
- **Order (D10)**: `<base>` is taken and the write run is made after two commits of R03-G17-06: the VisualCore commit
  with the adoption in Color Vaults (`ColorVaultsPicking.swift`, `ColorVaultsInputMap.swift`, the call of its lift L5
  and one test), and the repair commit, which edits Polar Waveglass's input map, one of its suites and its package
  manifest. Steps 1 to 4 may be drafted before.
- **K1 to K7** of the tasks step are accepted as proposed (2026-12-27).
- **Contrast (D2)**: a contrast difference is named `target`; the tenth alteration proves it.

## Order of work

| Step | What | Commit |
|---|---|---|
| 0 | R03-G17-06's tasks T-R03G1706-009, -010, -011 and -020 are done (ticked on 2026-12-27; its ledger record is not needed). No uncommitted edit of another gate in `CV`, `PW`, `P/Package.swift`, `VC` or `Packages/VisualCoreRendering`, because the runs compile the working tree; note `<base>`; the two baseline rows | – |
| 1 | Claim the VisualCore window: no other gate has a VisualCore change open. Lifts with tests, baseline, README row | yes, not pushed |
| 2 | Polar Waveglass adopts; its manifest is rewritten | yes, not pushed |
| 2a | Export of that commit, ANGLE frameworks; `sim-build-27-lift` and `pw-27` | – |
| 2b | Reference regression, rows 23 and 24; push after the visible scan; the VisualCore window closes | – |
| 3 | Checker and golden list: tests first, then the source; script and its class (C, D, I in parallel) | yes |
| 4 | iOS suites, empty fixtures, `Package.swift` (E, F, G, H in parallel; the lead joins) | yes, not pushed |
| 5 | Export of HEAD, ANGLE frameworks, `sim-build-27-draft`. Only when it is green may step 4 be pushed | – |
| 6 | Write run in `<export>` | – |
| 7 | Copy back JSON, PNG and pins; `SHA256SUMS`; look at the 22 pictures | yes |
| 8 | Fresh export of that commit; still folder removed; `sim-build-27`; rows 14 to 18 with the pin switch unset; then rows 19 to 21 at once | – |
| 9 | README and testing document, then `docs`; script tests, steering, `api`; push after the visible scan | yes |
| 10 | `since-export`; index; `catalog` last; record and the README row | yes |

Steps 1 to 2b are this gate's own VisualCore change (research D9); no other gate has one open then. Step 3 does not
depend on them; steps 4 G and H do. Before each simulator row the lead reads `<export>/.export-head`, compares it with
the commit that the row is meant to prove, and runs `pgrep -fl xcodebuild`.

If the pushed CI job must stay green between steps 4 and 7: it does. CI runs only the host suites of this package, where
the iOS files are empty.

## Checks

Each row runs as
`python3 scripts/migration_ledger.py run-check --gate R03-G16-09 --name <name> --timeout 540 -- <argv>`; the
script-test rows take `--timeout 900`. `P`, `S` = `ExperiencesRound03-Package`, `E` = `ColorVaultsExperienceTests` and
`X` = `python3 <export>/scripts/xcodebuild_package.py --package P --scheme S --destination sim-27.2` are written out
in the recorded argv. A rerun takes `-r2` in the check name and in `--result-name`.

| # | Name | argv | Expected | s |
|---|---|---|---|---|
| 1 | `api-before` | `python3 scripts/check_public_api.py` | exit 0; count noted (6,686 at e16220b3d) | 1 |
| 2 | `cv-before` | `timeout 540 swift test --package-path P --filter ColorVaults` | 371 tests in 28 suites today, 372 expected with the test of R03-G17-06; the count at `<base>` is noted | 104 |
| 3 | `vc-host` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreTestSupportTests` | exit 0; 6 new tests | 10…70 |
| 4 | `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources` | exit 0 | 13 |
| 5 | `api-update` | `python3 scripts/check_public_api.py --update` | only the lift lines added; `git diff` read | 1 |
| 6 | `pw-manifest-write` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass --write` | exit 0; two test hashes change | 1 |
| 7 | `pw-manifest` | `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` | exit 0 | 1 |
| 8 | `cv-regression` | `timeout 540 swift test --package-path P --filter 'ColorVaults(Regression\|Golden)Tests'` | 19 tests in 2 suites; new part below 30 s | 15…40 |
| 9 | `type-scan-cv` | `timeout 540 swift build --package-path P --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in a Color Vaults file; its objects were compiled | 20…100 |
| 10 | `cv-api` | `python3 scripts/check_public_api.py --packages P/ColorVaults --baseline .build/r03g1609-cv-api.txt --update` | 0 undocumented | 1 |
| 11 | `ci-mirror-f` | `timeout 540 swift test --package-path P --filter ColorVaults` | 19 tests and 2 suites more than row 2 (391 in 30 expected); below 432 s | 110…135 |
| 12a | `sim-build-27-lift` | `X --action build-for-testing` | exit 0 on the commit of step 2 | 80…200 |
| 12b | `sim-build-27-draft` | `X --action build-for-testing` | exit 0 on the commit of step 4 | 80…200 |
| 12 | `sim-build-27` | `X --action build-for-testing` | exit 0 on the commit of step 7 | 80…200 |
| 13 | `pw-27` | `X --action test --only-testing PolarWaveglassExperienceTests/PolarWaveglassSessionTests PolarWaveglassExperienceTests/PolarWaveglassMemoryTests --result-name r03g1609-pw-27` | 2 tests; pinned transcript unchanged | 60 |
| 14 | `golden-27` | `X --action test --only-testing E/ColorVaultsGoldenFrameTests E/ColorVaultsLookParityTests --result-name r03g1609-golden-27` | 4 and 8 tests; 22 frames, 15 texts, 46 grids for 44 pairs | 40…70 |
| 15 | `golden-copy-equal-27` | `python3 scripts/compare_stills.py --a docs/apps/color-vaults/stills-golden/ios27 --b <export>/docs/apps/color-vaults/stills-golden/ios27 --limit 0` | worst 0/255 over 22; `SHA256SUMS: ok` for the committed folder (the drawn one has no such file) | 5 |
| 16 | `session-27` | `X --action test --only-testing E/ColorVaultsSessionTests --result-name r03g1609-session-27` | 1 test, 12 checkpoints | 35 |
| 17 | `memory-27` | `X --action test --only-testing E/ColorVaultsMemoryTests --result-name r03g1609-memory-27` | 1 test; 12 readings, each at most 16 MB from cycle 1 | 35 |
| 18 | `suites-27` | `X --action test --only-testing ColorVaultsCoreTests ColorVaultsSceneTests E --result-name r03g1609-suites-27` | 0 failures | 150…300 |
| 19 | `earlier-stills` | `git diff --exit-code --stat <base> -- docs/apps/color-vaults/stills docs/apps/color-vaults/stills-lit docs/apps/color-vaults/stills-input docs/apps/color-vaults/stills-guide docs/apps/color-vaults/stills-persistence` | no output | 1 |
| 20 | `game-unchanged` | `git diff --exit-code --stat <base> -- P/ColorVaults/Experience P/ColorVaults/Core/Resources External` | no output | 1 |
| 20b | `core-scene-unchanged` | `git diff --exit-code --stat --diff-filter=a <base> -- P/ColorVaults/Core P/ColorVaults/Scene` | no output: files were added, none was changed or removed | 1 |
| 21 | `vc-lift-only` | `git log --name-only --oneline --grep=R03-G16-09 <base>..HEAD -- Packages/VisualCore Packages/VisualCoreRendering` | this gate's own commits list exactly the five files of the lifts: two sources, two test files and the README; none in VisualCoreRendering | 1 |
| 22 | `local-command` | `python3 scripts/color_vaults_regression.py --only host` | exit 0; one summary | 110…135 |
| 23 | `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | exit 0 | 25…110 |
| 24 | `reference-2-x` | `python3 <clone>/scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | exit 0 | 30…105 |
| 25 | `api` | `python3 scripts/check_public_api.py` | exit 0; the lines that row 5 added are still there; lines of a later gate are quoted | 1 |
| 26 | `script-tests-1` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | exit 0; 7 more tests | 50…260 |
| 27 | `script-tests-2` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | exit 0 | 25 |
| 28 | `script-tests-3` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | exit 0 | 330…380 |
| 29 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 1 |
| 30 | `steering` | `python3 scripts/validate_autocreator.py` | exit 0 | 3 |
| 31 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | stated as printed; the gate does not wait | 1 |
| 31b | `since-export` | `git diff --exit-code --stat --diff-filter=a <export-head> -- Packages/VisualCore/Sources Packages/VisualCore/Package.swift Packages/VisualCoreRendering/Sources Packages/VisualCoreRendering/Package.swift P/ColorVaults` | no output; otherwise rows 12 to 18 run again from a new export | 1 |
| 32 | `catalog` | `python3 scripts/build_catalog.py --check` | exit 0; the last row | 1 |

- **Exit 0 alone proves nothing** in rows 8, 9, 11, 13, 14, 16, 17, 18 and 26: a filter that matches no test also ends
  well. The lead reads the test count. Row 15 proves something only after the still folder was removed (research D11).
  Row 21 always exits 0; its file list is read.
- **Own commits (K4).** Every commit of this gate names R03-G16-09 in its subject, so row 21 finds it. A commit of
  another gate that names it in its text is told apart by its subject and quoted. Rows 19, 20 and 20b stay against
  `<base>`, because their paths are Color Vaults' own or nobody's: a foreign change there is a finding, not an
  exception.
- **Switches**, exported in the shell and never in an argv: row 14 `TEST_RUNNER_VC_WRITE_STILLS`; row 17
  `TEST_RUNNER_COLOR_VAULTS_MEMORY_ISOLATED=1`; `TEST_RUNNER_VC_WRITE_GOLDENS` is unset in all rows.
- **The still switch is unset again after row 14.** Five older suites read it as well (Still, LitStill, Input, Guide,
  PersistenceStill). In row 18 it would mix their pictures into the golden folder, and the Input suite would skip its
  digest comparison. Row 15 also fails on a file name that only one folder has.
- **`<export-head>`** is the commit in `<export>/.export-head` of the check run. `--diff-filter=a` leaves added files
  out, so new shared files of another gate do not matter; a changed one does. `P/Package.swift` is left out of row 31b,
  because every gate of the round edits it; the lead reads its diff for the Color Vaults targets in the same task.
- **The write run** is `write-27`: the argv of row 14 with E/ColorVaultsSessionTests added and `--result-name
  r03g1609-write-27`. It fails on purpose and is no evidence of a pass.
- **`suites-27` near 540 s**: split into `suites-27-a` (Core and Scene) and `suites-27-b` (E).
- **Script tests** run alone: no run-check and no tick beside them.
- **Simulator matrix**: iOS 27.2 here. iOS 26.5 at X-R03-G16, except the reference regression, which has its own steps.
  Devices: none.
- **CI**: group f runs `--filter ColorVaults` on the host, so it gains 19 tests. Runners are about three times slower;
  the new tests assert no time. CI runs none of the iOS suites.

## Traceability

| Requirement | Tests | Rows |
|---|---|---|
| FR-001, 002; SC-001 | bands, digest, 751 turns, parts | 8, 11 |
| FR-003; SC-002 | alterations 1 to 10 | 8 |
| FR-004, 005, 006; SC-003 | golden suite, list test | 8, 14, 15 |
| FR-007; SC-004 | class grids, pair count | 14 |
| FR-008 | tier tests | 8 |
| FR-009; SC-005 | session | 16 |
| FR-010; SC-006 | memory | 17 |
| FR-011 | script class, local command, unset switch | 14, 16, 22, 26 |
| FR-012; SC-007 | whole pass, unchanged files, lifts | 1 to 7, 10, 11, 12a, 13, 18 to 21, 23 to 25, 31b |

## Pre-mortem

It is January 2027 and the gate went wrong.

| # | What happened | Early test |
|---|---|---|
| 1 | The chromatic logic became visually complex: a wrong warning colour passed, because every pinned vault was solved. | The frame `start` and the grids `warn`, `pointerClosed`, `beaconDim` at each tier; the lead looks at `start` first. |
| 2 | Leaks passed unseen, because an XCTest helper asserted inside a Swift Testing test. | Research D5: one deliberate failure in the export; no use of `finish`. |
| 3 | The still comparison compared files with themselves. | The still folder is removed before row 14; row 15 fails if row 14 wrote nothing. |
| 4 | The pins were written from a tree that another gate then changed. | Step 0; `.export-head`; all check rows run on a fresh export; row 31b before the record. |
| 4b | A shared include was renamed, the table fell back to the raw text, and a write run pinned it. | D12: the pin source throws; no pinned text holds `#include` or `#error`. |
| 5 | A model figure was wrong and the test was bent to it. | Row 8 runs before any iOS work; a difference is explained in research.md before a pin changes. |
| 6 | The lift changed a message and Polar Waveglass's session no longer matched. | Host tests pin the four texts; row 13. |
| 7 | Two gates regenerated the API baseline at once. | Research D9: one gate at a time; row 5 is read line by line. |
| 8 | The footprint bound failed in the full pass. | The bound needs the isolated switch; row 18 runs without it. |

## Risks and hand-overs

**To R03-G16-10** (lock and packaging):

- the package manifest row: 15 pin names in table `pins`, the golden and session fixtures, the scenario manifest;
- presenter, fault and presenter-memory suites; `extra_runs`, `memory_suites` and `experience` in the script; removal of
  `parts`; `PRESENTER` and `EXPERIENCE` in its test class;
- a check sentence spoken once (today the input model and the panel have different words, and only the panel names the
  clash); the guide records of R03-G16-08; four quality tiers declared; the candidate lists, device rows and UI test;
- if the presenter changes what is announced, the transcript is written again on purpose, in that gate.

**To X-R03-G16**: every iOS 26.5 run; `stills-golden/ios26`, at most 2/255 from `ios27`; the parts sim26 and stills of
the command; the app link, probes and the available flag.

**To R03-G17-09** (Photon Orchard regression): call `PuzzleSessionScript.staleProblems` and `PuzzleMemoryCore.open`
from the start; reuse the pattern of one unsolved frame beside the shared set and the tier rotation of the memory
cycles. If it also needs the rotation, that has a second caller and is lifted there.

**To a later clean-up**: seven more games can adopt the first lift and five the second.

**To the device campaign**: SC-008.
