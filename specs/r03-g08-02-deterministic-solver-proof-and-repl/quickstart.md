# Quickstart: R03-G08-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G08-02 --name <check> -- <command>`.

1. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismCoreTests
   ```

   Expected:
   - `isBoard` accepts every start and every reachable setting of the fixtures, and refuses each broken rule;
   - every witness replays to the target through the puzzle contract and, within the budget, to `solved` through the
     play; its move count and solution count equal the brute force, and its move count equals `dialSteps`;
   - pruning equals plain enumeration on every small level;
   - contrasts are exact (the commit after the contrast reports the same judgement), and `noContrast` is shown on one
     level;
   - the budget cases give `undecided`, `unsolvable` (`r03-g08-cx-one-harmonic`) and `trivial`;
   - certificates prove the counts, and three tampered ones are refused;
   - the three counterexamples are reported exactly as the spec writes them;
   - the replay digest is pinned, and `certify` agrees on at least 5 levels;
   - at least 4 refusals carry `r3-g08.solver`;
   - every R03-G08-01 pin holds.

2. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhasePrismCoreTests
   ```

   Repeat with `--destination sim-26.5`.

3. **Regression.** The documented-API check, the CI half-b mirror, the reference regression in two chunks, the
   script tests on their own, the docs check and the catalog check last.
