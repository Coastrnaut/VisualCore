# Quickstart: R03-G05-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G05-02 --name <check> -- <command>`.

1. **Shared bounded-stack piece (host).**

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
   ```

   Expected: counts, ranks and stacks agree with a brute-force listing for alphabets 1 … 6 and heights 0 … 3; every
   rank round-trips; the edit distance equals a breadth-first push/pop search on small stacks; out-of-range inputs
   give nil.

2. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresCoreTests
   ```

   Expected:
   - the decomposition equals `isBoard` + the judge on every stacking of the small levels;
   - every witness replays to `solved` through the puzzle contract and, within the budget, through the play; its move
     count and solving count equal the brute force;
   - early deciding equals plain enumeration;
   - the contrasts are exact;
   - the budget cases give `undecided`, `unsolvable` (cas-10-impossible) and `trivial`;
   - the certificates prove the counts, and three tampered ones are refused;
   - the replay digest is pinned, and `certify` agrees on at least 5 levels;
   - at least 4 refusals carry `r3-g05.solver`;
   - the R03-G05-01 pins hold.

3. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorAlchemySpiresCoreTests
   ```

   Repeat with `--destination sim-26.5`, and for `--package Packages/VisualCore --scheme VisualCore-Package
   --only-testing VisualCoreMathTests`.

4. **Regression.** The API baseline, the documented-API check, the CI commands locally, the reference regression in
   two chunks, the script tests on their own, the docs check and the catalog check last.
