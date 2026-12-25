# Quickstart: R03-G10-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G10-02 --name <check> -- <command>`.

1. **Shared overloads (host).**

   ```bash
   swift test --package-path Packages/VisualCore --filter RingTurns
   ```

   Expected: with every `wraps` true the overloads equal `costRows(from:sizes:)` and `steps(from:to:sizes:)`; with
   `wraps` false they equal a hand-written line loop; mixed lists of 2 and 3 entries agree entry by entry; nil on each
   bad shape; the existing ring tests still pass; `python3 scripts/check_public_api.py` passes after the baseline
   update.

2. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests
   ```

   Expected:
   - `isBoard` accepts every start and every reachable setting of the fixtures, and refuses each broken rule;
   - every witness replays to the target through the puzzle contract and, within the budget, to `solved` through the
     play; its move count and solution count equal the brute force, and its move count equals `dialSteps`;
   - the ten fixed levels give the verdicts, step counts and solution counts of SC-R03G1002-001;
   - pruning equals plain enumeration on every small level;
   - contrasts are exact (the commit after the contrast reports the same judgement), and `swg-still` shows none;
   - the budget cases give `undecided`, and budgets 0 and 100,000,001 are refused;
   - certificates prove the counts, and three tampered ones are refused;
   - the three counterexamples are reported exactly as the spec writes them (6 steps from both wall ends);
   - the replay digest of the 20-action list is pinned, and `certify` agrees on the small unique levels;
   - at least 4 refusals carry `r3-g10.solver`;
   - every R03-G10-01 pin holds.

3. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing StandingWaveGardenCoreTests
   ```

   Repeat with `--destination sim-26.5`, and for `Packages/VisualCore` (`VisualCore-Package`) with
   `VisualCoreMathTests/RingTurnsTests` and `VisualCoreMathTests/RingTurnsLinesTests`.

4. **Regression.** The documented-API check, the CI mirror of the round-three half with Standing Wave Garden, the
   reference regression in two chunks, the script tests on their own, the docs check and the catalog check last.
