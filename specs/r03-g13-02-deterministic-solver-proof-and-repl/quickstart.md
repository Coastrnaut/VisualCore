# Quickstart: R03-G13-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G13-02 --name <check> -- <command>`.

1. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter SpectrumGardenCoreTests
   ```

   Expected:
   - `isBoard` accepts every start and every reachable setting of the fixtures, and refuses each broken rule;
   - every witness replays to the target through the puzzle contract and, within the budget, to `solved` through the
     play; its turn count and solution count equal the brute force, and its turn count equals the ring distance sum;
   - the fixed levels give the verdicts, turns, solutions, work and certificate sizes of spec §Model predictions;
   - pruning equals plain enumeration on every small level;
   - contrasts are exact (the commit after the contrast reports the same judgement), and `r03-g13-cx-still` from its
     solving start has none;
   - the budget cases give `undecided`, and budgets 0 and 100,000,001 are refused;
   - certificates prove the counts, and three tampered ones are refused;
   - the three counterexamples are reported exactly as the spec writes them;
   - the replay digest of the plan's 20-action list is pinned, and `certify` agrees on the small unique levels;
   - at least 4 refusals carry `r3-g13.solver`;
   - every R03-G13-01 pin holds.

2. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SpectrumGardenCoreTests
   ```

   Repeat with `--destination sim-26.5`.

3. **Regression.** The documented-API check, the CI mirror of the round-three group c, the VisualCore host baseline,
   the reference regression in two chunks, the script tests on their own, the docs check and the catalog check last.
