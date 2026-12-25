# Quickstart: R03-G15-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G15-02 --name <check> -- <command>`.

1. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests
   ```

   Expected:
   - `isBoard` accepts every start and every reachable setting of the fixtures, and refuses each broken rule;
   - every witness replays to the target through the puzzle contract and, within the budget, to `solved` through the
     play; its move count and solution count equal the brute force, and its move count equals the line plus ring
     distance sum and the breadth-first count;
   - the fixed levels give the verdicts, turns, solutions, work and certificate sizes of spec §Model predictions;
   - the 20 seeded `r03-g15-sf-*` levels give the results of research S7;
   - contrasts are exact (the commit after the contrast reports the same judgement), and `r03-g15-cx-still` from its
     solving start has none;
   - the budget cases give `undecided`, and budgets 0 and 100,000,001 are refused;
   - certificates prove the counts, and three tampered ones are refused;
   - the three counterexamples are reported exactly as the spec writes them;
   - the replay digest of the plan's 20-action list is pinned, and `certify` agrees on the small unique levels;
   - at least 4 refusals carry `r3-g15.solver`;
   - every R03-G15-01 pin holds.

2. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing InterferenceOrchardCoreTests
   ```

   Repeat with `--destination sim-26.5`.

3. **Regression.** The documented-API check, the CI mirror of the round-three group that runs Interference Orchard,
   the VisualCore host baseline, the reference regression in two chunks, the script tests on their own, the docs check
   and the catalog check last.
