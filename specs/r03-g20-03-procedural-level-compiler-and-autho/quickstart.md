# Quickstart: R03-G20-03 (plan; commands run at implement)

All commands from the repository root, relative paths only, each under 540 s, never two host runs at once.

1. Lift window: `pgrep -fl xcodebuild`; `git status --short Packages/VisualCore docs/api` empty (F13); install the
   four lift files;
   `timeout 540 swift test --package-path Packages/VisualCore --filter 'GridSymmetryStepTests|ShuttleStepStartsTests'`
   (expect "Test run with N tests in 2 suites passed"); `python3 scripts/check_public_api.py --update`, review the
   diff to exactly the two lines of `contracts/lifts.md`; `python3 scripts/check_public_api.py` ("public
   declarations: 6521; undocumented: 0", or the re-read count + 2).
2. Reference regression, each alone: `python3 scripts/release_check.py --only reference-engine-xcframework
   reference-build-projectm-ios-sim reference-clean`, then `python3 scripts/release_check.py --only
   reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
   projectm-reference-ios26`.
3. Build: `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests`.
4. Probe: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthProbeTests`
   (expect `PROBE band 1 …` to `PROBE band 5 …`).
5. Write: `env VC_WRITE_CURRICULUM=1 timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   TimeLockLabyrinthProbeTests/writeCurriculum` (expect `PROBE curriculum-digest <hex>` and
   `PROBE curriculum-model-digest equal`).
6. Two host runs under RECORD: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   TimeLockLabyrinthCoreTests --skip TimeLockLabyrinthCurriculumPinSetTests`, twice on the same tree; same digest
   both times; then pin, run `pin-set` and the whole target once more without the skip (F1).
7. Simulators in parallel: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing TimeLockLabyrinthCoreTests
   --result-name r03g2003-core-27` and the same with `sim-26.5` / `r03g2003-core-26`; confirm a non-zero
   `TimeLockLabyrinthCurriculumTests` count in each log.
8. Mirror: group c filter copied from `.github/workflows/ci.yml:316`; at most 459 s, else plan §CI fallback.
