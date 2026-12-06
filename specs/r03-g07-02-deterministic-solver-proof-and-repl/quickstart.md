# Quickstart: R03-G07-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G07-02 --name <check> -- <command>`.

1. **Shared pieces (host).**

   ```bash
   swift test --package-path Packages/VisualCore --filter 'CheapestSolutionTests|PuzzleContrastTests'
   ```

   Expected: the keeper keeps the least (cost, changed), keeps the first of a tie, counts the fewest changed and the
   recorded solutions, and refuses malformed vectors; the contrast on toy rules returns the first accepted failing
   move with its reason, skips refused moves, and returns nil when every accepted move still solves.

2. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainCoreTests
   ```

   Expected:
   - `isBoard` accepts every start and every reachable setting, and refuses each broken rule;
   - every witness replays to the target through the puzzle contract and, within the budget, to `solved` through the
     play; its step count and raising count equal the brute force;
   - pruning equals plain enumeration;
   - the contrasts are exact, and `noContrast` is shown on one level;
   - the budget cases give `undecided`, `unsolvable` (`r03-g07-cx-pump`, `r03-g07-cx-pump-forgotten`) and `trivial`;
   - the certificates prove the counts, and three tampered ones are refused;
   - the replay digest is pinned, and `certify` agrees on at least 5 levels;
   - at least 4 refusals carry `r3-g07.solver`;
   - the R03-G07-01 pins hold.

3. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing BesselFountainCoreTests
   ```

   Repeat with `--destination sim-26.5`, and for `--package Packages/VisualCore --scheme VisualCore-Package
   --only-testing VisualCoreSimulationTests/CheapestSolutionTests --only-testing
   VisualCoreSimulationTests/PuzzleContrastTests`.

4. **Regression.** The API baseline, the documented-API check, the package manifest check, the CI commands locally,
   the reference regression in two chunks, the script tests on their own, the docs check and the catalog check last.
