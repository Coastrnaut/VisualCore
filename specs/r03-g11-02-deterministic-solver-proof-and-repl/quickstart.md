# Quickstart: R03-G11-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G11-02 --name <check> -- <command>`.

1. **Shared step (host).**

   ```bash
   swift test --package-path Packages/VisualCore --filter CheapestDialSearch
   ```

   Expected: on fixed and seeded random domain shapes the step equals the hand composition of `CheapestSolution`,
   `ProductSearch.run` and `RingTurns.steps` (outcome, best, cost, changed, steps); nil on each bad shape before any
   `violated` call; search errors rethrown; `python3 scripts/check_public_api.py` passes after the baseline update.

2. **Adoption (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests
   ```

   Expected: 162 tests pass unchanged, the curriculum digest `1f954616…` and the PROBE lines equal R03-G10-03's.

3. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorCoreTests
   ```

   Expected:
   - `isBoard` accepts every start and every reachable setting of the fixtures, and refuses each broken rule;
   - every witness replays to the target through the puzzle contract and, within the budget, to `solved` through the
     play; its move count and solution count equal the brute force, and its move count equals `dialSteps`;
   - the fixed levels give the verdicts, steps, solutions, work and certificate sizes of spec §Model predictions;
   - pruning equals plain enumeration on every small level;
   - contrasts are exact (the commit after the contrast reports the same judgement);
   - the budget cases give `undecided`, and budgets 0 and 100,000,001 are refused;
   - certificates prove the counts, and three tampered ones are refused;
   - the three counterexamples are reported exactly as the spec writes them;
   - the replay digest of the 20-action list of the plan is pinned, and `certify` agrees on the small unique levels;
   - at least 4 refusals carry `r3-g11.solver`;
   - every R03-G11-01 pin holds.

4. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SinewaveSculptorCoreTests --only-testing StandingWaveGardenCoreTests
   ```

   Repeat with `--destination sim-26.5`, and for `Packages/VisualCore` (`VisualCore-Package`) with
   `VisualCoreSimulationTests`.

5. **Regression.** The documented-API check, the CI mirror of the round-three group c, the reference regression in two
   chunks, the script tests on their own, the docs check and the catalog check last.
