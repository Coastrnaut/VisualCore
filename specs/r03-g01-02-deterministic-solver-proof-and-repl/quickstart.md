# Quickstart: R03-G01-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G01-02 --name <check> -- <command>`.

1. **Host tests.** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixCoreTests
   ```

   Expected results:
   - Every witness of the fixture levels and of at least 20 small levels replays to `solved`.
   - Witness moves and solving counts equal the brute force.
   - Contrast reasons are exact.
   - The budget cases give `undecided`, `unsolvable` and `trivial`.
   - The replay digest is pinned, and 1 changed action changes it.
   - `certify` agrees on at least 5 levels.
   - At least 4 refusals carry `r3-g01.solver`.
   - The witness's move count must fit within the level's budget for `verify` to succeed.

2. **Simulators.** Run the same tests on both runtimes. Expected: the same pinned replay digest on each. Use
   `sim-26.5` for the second run.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03 --destination sim-27.2 --action test --only-testing HarmonicHelixCoreTests
   ```

3. **Regression.** Run the CI command locally, the reference regression in two chunks, the script tests on their
   own, and the docs check.
