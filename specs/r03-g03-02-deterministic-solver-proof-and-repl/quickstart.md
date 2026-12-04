# Quickstart: R03-G03-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G03-02 --name <check> -- <command>`.

1. **Shared pieces (host).**

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests
   ```

   Expected: the product search enumerates in odometer order, counts nodes and stops at its budget; certificates of
   small spaces are accepted and tampered ones refused with their reasons; the chain digest equals the hand-built text
   hash.

2. **Game (host).**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyCoreTests
   ```

   Expected: every witness of the small fixtures and at least 20 small levels replays to `solved`; turn counts,
   fewest sets and solving counts equal the brute force; the propagating search equals plain enumeration; contrasts are
   exact; budget cases give `undecided`, `unsolvable` and `trivial`; certificates prove the counts; the replay digest
   is pinned; `certify` agrees on at least 5 levels; at least 4 refusals carry `r3-g03.solver`; R03-G03-01 pins hold.

3. **Adoption.** `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixCoreTests` and
   `--filter RippleClockworkCoreTests`: the pinned replay digests are unchanged.

4. **Simulators.**

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PrismSymphonyCoreTests
   ```

   Repeat with `--destination sim-26.5`, and for `--package Packages/VisualCore --scheme VisualCore-Package
   --only-testing VisualCoreSimulationTests`.

5. **Regression.** The API baseline, the documented-API check, the CI commands locally, the reference regression in
   two chunks, the script tests on their own, and the docs check.
