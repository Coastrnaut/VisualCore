# Quickstart: R03-G04-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G04-02 --name <check> -- <command>`.

1. **Shared ring piece (host).**

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
   ```

   Expected: `RingTurns` agrees with a brute-force walk on every pair for n = 1 … 16, and an exact half turns +1.

2. **Adopters (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixCoreTests
   ```

   Repeat with `--filter RippleClockworkCoreTests` and `--filter PrismSymphonyCoreTests`. Expected: every solver,
   replay and curriculum pin is unchanged.

3. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoCoreTests
   ```

   Expected:
   - the decomposition equals the judge on every setting of the small levels;
   - every witness replays to `solved`, and its tune count, fewest moves and solving count equal the brute force;
   - early deciding equals plain enumeration;
   - the contrasts are exact;
   - the budget cases give `undecided`, `unsolvable` and `trivial`;
   - the certificates prove the counts, and three tampered ones are refused;
   - the replay digest is pinned, and `certify` agrees on at least 5 levels;
   - at least 4 refusals carry `r3-g04.solver`;
   - the R03-G04-01 pins hold.

4. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing HarmonicArchipelagoCoreTests
   ```

   Repeat with `--destination sim-26.5`, for the three adopter targets, and for `--package Packages/VisualCore
   --scheme VisualCore-Package --only-testing VisualCoreMathTests`.

5. **Regression.** The API baseline, the documented-API check, the package manifests, the CI commands locally, the
   reference regression in two chunks, the script tests on their own, and the docs check.
