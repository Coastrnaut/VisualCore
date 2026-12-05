# Quickstart: R03-G06-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G06-02 --name <check> -- <command>`.

1. **Shared replay piece (host).**

   ```bash
   swift test --package-path Packages/VisualCore --filter PuzzleReplayTests
   ```

   Expected: the digest over a toy counter play equals a `FingerprintChain` built by hand, with one fingerprint more
   than actions; a changed action changes it; `replayed` on toy rules reaches the expected state, returns the start for
   no moves, and returns nil at a move that is not listed or not accepted.

2. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithCoreTests
   ```

   Expected:
   - the decomposition (every constraint through `judge`) equals `isSolved` on every setting of the small levels;
   - every witness replays to the target through the puzzle contract and, within the budget, to `solved` through the
     play; its turn count and opening count equal the brute force;
   - early deciding equals plain enumeration;
   - the contrasts are exact;
   - the budget cases give `undecided`, `unsolvable` (gl-10-twelve) and `trivial`;
   - the certificates prove the counts, and three tampered ones are refused;
   - the replay digest is pinned, and `certify` agrees on at least 5 levels;
   - at least 4 refusals carry `r3-g06.solver`;
   - the R03-G06-01 pins hold.

3. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing GradientLocksmithCoreTests
   ```

   Repeat with `--destination sim-26.5`, and for `--package Packages/VisualCore --scheme VisualCore-Package
   --only-testing VisualCoreSimulationTests/PuzzleReplayTests`.

4. **Regression.** The API baseline, the documented-API check, the CI commands locally, the reference regression in
   two chunks, the script tests on their own, the docs check and the catalog check last.
