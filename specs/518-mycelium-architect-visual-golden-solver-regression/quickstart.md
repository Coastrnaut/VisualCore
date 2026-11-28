# Quickstart: R02-G22-08

0. Prerequisites: `python3 scripts/migration_ledger.py status` shows R02-G22-04, 05, 06 and 07 recorded. Only then is
   the golden manifest written, once, and checked again without the switch:

   ```bash
   MYCELIUM_ARCHITECT_WRITE_GOLDEN=1 swift test --package-path Packages/ExperiencesRound02 \
     --filter MyceliumArchitectRegressionGoldenTests
   swift test --package-path Packages/ExperiencesRound02 --filter MyceliumArchitectRegressionGoldenTests
   ```

1. Host: `swift test --package-path Packages/ExperiencesRound02 --filter MyceliumArchitectRegression` — 100 level checks,
   100 witness replays with their prefixes, 100 re-plans to the witness's actions, counterexample arrangements and
   nearest misses, thirteen alterations named on levels 1, 41 and 81, 17 golden digests match their pinned
   descriptions; each test < 10 s.
2. `python3 scripts/mycelium_architect_regression.py` — host part, then the simulator golden-frame and memory classes;
   one summary line per part and an overall line; non-zero exit on any failure (`--dry-run`, `--skip-simulator`).
3. Simulator alone:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 \
     --scheme ExperiencesRound02-Package --destination sim-27.2 --action test \
     --only-testing MyceliumArchitectExperienceTests/MyceliumArchitectRegressionGoldenFrameTests
   ```

4. Memory bound alone: the same command with `TEST_RUNNER_MYCELIUM_ARCHITECT_MEMORY_ISOLATED=1` in the environment and
   `--only-testing MyceliumArchitectExperienceTests/MyceliumArchitectRegressionMemoryTests`.
5. Script tests, alone (no run-check or tick meanwhile): `python3 scripts/test_scripts.py`.
