# Quickstart: R02-G25-08

0. Prerequisites: `python3 scripts/migration_ledger.py status` shows R02-G25-05, 06 and 07 recorded. Only then is
   the golden manifest written, once, and checked again without the switch:

   ```bash
   STARLIGHT_SURVEYORS_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02 \
     --filter StarlightSurveyorsRegressionGoldenTests
   swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyorsRegressionGoldenTests
   ```

1. Host: `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyorsRegression` — 100 level
   checks, 100 witness replays with their fingerprints, state digests, reports and prefixes, 100 re-solves to the
   witness's actions with the counterexample's per-depth counts, `states` and nearest miss and the difficulty's poses
   settled, passing counts and work, sixteen alteration kinds named on levels 1, 41 and 81, 17 golden digests match
   their pinned descriptions; each test < 10 s. Alone: `--filter StarlightSurveyorsRegressionSolverTests` (check
   `host`) and `--filter StarlightSurveyorsRegressionGoldenTests` (check `host-2`); every existing test unchanged:
   `--filter StarlightSurveyors` (check `host-3`).
2. `python3 scripts/starlight_surveyors_regression.py` — host part, then the simulator golden-frame and memory classes;
   one summary line per part (`starlight-surveyors-regression <part>: PASS|FAIL …`) and an overall line; non-zero
   exit on any failure (`--dry-run` prints the commands, `--skip-simulator` runs the host part only).
3. Simulator alone:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 \
     --scheme ExperiencesRound02-Package --destination sim-27.2 --action test \
     --only-testing StarlightSurveyorsExperienceTests/StarlightSurveyorsRegressionGoldenFrameTests
   ```

   The whole experience test target (check `sim-27`): the same command with
   `--only-testing StarlightSurveyorsExperienceTests`.
4. Memory bound alone (check `sim-27-memory`): the same command with
   `TEST_RUNNER_STARLIGHT_SURVEYORS_MEMORY_ISOLATED=1` in the environment and
   `--only-testing StarlightSurveyorsExperienceTests/StarlightSurveyorsRegressionMemoryTests` — 12 readings, each of
   cycles 2 … 12 within 16 MB of cycle 1's; `liveObjectCount` 0 after every warning and close; `fallbackReason` nil.
5. Script tests, alone (no run-check or tick meanwhile): `python3 scripts/test_scripts.py` (check `script-tests`).
6. Gate evidence as R02-G24-08: `python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27`
   (`app-unit`); `swift test --package-path Packages/VisualCore` (`host-full`); round-two chunk 1
   `swift test --package-path Packages/ExperiencesRound02 --filter
   'VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors'` (`round02-host-1`), chunks 2, 3c,
   3e, 3f unchanged; `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
   VisualCoreRendering-Package --destination sim-27.2 --action test` (`rendering-27`; `sim-26.5` for `rendering-26`);
   the reference regression `python3 scripts/release_check.py --only reference-engine-xcframework
   reference-build-projectm-ios-sim reference-clean` (`reference-1`) and `python3 scripts/release_check.py --only
   reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
   projectm-reference-ios26` (`reference-2`).
