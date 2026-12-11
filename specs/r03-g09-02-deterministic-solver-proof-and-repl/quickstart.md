# Quickstart: R03-G09-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G09-02 --name <check> -- <command>`.

1. **Shared helpers (host).**

   ```bash
   swift test --package-path Packages/VisualCore --filter RingTurnsTests
   ```

   Expected: `costRows` and `steps` equal the hand-written loops on every start, target and size of rings 1 … 6 and 24,
   return nil on each bad shape, and the existing ring tests still pass; `python3 scripts/check_public_api.py` passes
   after the baseline update.

2. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests
   ```

   Expected:
   - `isBoard` accepts every start and every reachable setting of the fixtures, and refuses each broken rule;
   - every witness replays to the target through the puzzle contract and, within the budget, to `solved` through the
     play; its move count and solution count equal the brute force, and its move count equals `dialSteps`;
   - pruning equals plain enumeration on every small level;
   - contrasts are exact (the commit after the contrast reports the same judgement), and no contrast is shown on one
     level;
   - the budget cases give `undecided`, `unsolvable` (`r03-g09-cx-single-lens`) and `trivial`;
   - certificates prove the counts, and three tampered ones are refused;
   - the three counterexamples are reported exactly as the spec writes them;
   - the replay digest is pinned, and `certify` agrees on at least 5 levels;
   - at least 4 refusals carry `r3-g09.solver`;
   - every R03-G09-01 pin holds.

3. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PolarWaveglassCoreTests
   ```

   Repeat with `--destination sim-26.5`, and for `Packages/VisualCore` with `VisualCoreMathTests/RingTurnsTests`.

4. **Regression.** The documented-API check, the CI half-b mirror in two parts, the reference regression in two
   chunks, the script tests on their own, the docs check and the catalog check last.
