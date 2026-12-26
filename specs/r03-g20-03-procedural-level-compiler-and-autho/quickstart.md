# Quickstart: R03-G20-03 (plan; commands run at implement, measured values of 2026-12-26 added)

All commands from the repository root, relative paths only, each under 540 s, never two host runs at once.

1. Lift window: `pgrep -fl xcodebuild`; `git status --short Packages/VisualCore docs/api` empty (F13); install the
   four lift files;
   `timeout 540 swift test --package-path Packages/VisualCore --filter 'GridSymmetryStepTests|ShuttleStepStartsTests'`
   (expect "Test run with 6 tests in 2 suites passed"); `python3 scripts/check_public_api.py --update`, review the
   diff to exactly the two lines of `contracts/lifts.md`; `python3 scripts/check_public_api.py` ("public
   declarations: 6522; undocumented: 0": 6,520 since 64756e575, + 2). Measured: both as expected (b7ab43820).
2. Reference regression, each alone: `python3 scripts/release_check.py --only reference-engine-xcframework
   reference-build-projectm-ios-sim reference-clean`, then `python3 scripts/release_check.py --only
   reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
   projectm-reference-ios26`. Measured: 3 of 3 and 4 of 4 steps, exit 0.
3. Build (after the `{}` bootstrap and the `Package.swift` resource line): `timeout 540 swift build
   --package-path Packages/ExperiencesRound03 --build-tests`.
4. Full probe first (counts only, no stored catalog read): `env VC_PROBE_FULL=1 timeout 540 swift test
   --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthProbeTests`; the CI-mode probe (the same
   argv without `env VC_PROBE_FULL=1`, expecting `PROBE band 0 …` to `PROBE band 4 …`, band indices) runs after
   step 5. Measured: `probe-full` 3 tests in 1 suite (8 probe cases, band index 4 in four ranges of 250), every count
   equal to the model's; `probe` 3 tests in 1 suite (6 cases), every compiled slot equal to its stored entry.
5. Write: `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   TimeLockLabyrinthProbeTests/writeCurriculum` (expect `PROBE curriculum-digest <hex>` and
   `PROBE curriculum-model-digest equal`). Measured: digest
   1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1, `equal`, `PROBE resource-bytes 75751`, the
   whole compile 22.4 s (band index 4 20.1 s).
6. Two host runs under RECORD: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   TimeLockLabyrinthCoreTests --skip TimeLockLabyrinthCurriculumPinSetTests`, twice on the same tree; same digest
   both times; then pin, run `pin-set` and the whole target once more without the skip (F1). Measured: "172 tests
   in 12 suites" twice with one digest; `pin` 24 tests in 1 suite; `pin-set` "1 test in 1 suite"; `host-core-r3`
   "173 tests in 13 suites" (36.8 s).
7. Simulators in parallel: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthCoreTests
   --result-name r03g2003-core-27` and the same with `sim-26.5` / `r03g2003-core-26`; confirm a non-zero
   `TimeLockLabyrinthCurriculumTests` count in each log. Measured: "173 tests in 13 suites" on each (57.9 s and
   40.7 s), the pinned digest printed.
8. Mirror: group c filter copied from `.github/workflows/ci.yml:316`; at most 459 s (a stop at 540 s counts as
   above), else plan §CI fallback (group a, else e, else f). Measured: 350.2 s with the 8-game filter (Pendulum
   Timeglass in group e since R03-G19-04); no fallback.
