# Quickstart: R03-G02-02 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G02-02 --name <check> -- <command>`.

1. **Host tests.**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkCoreTests
   ```

   Expected: every witness of the small fixture levels and of at least 20 small levels replays to `solved`; move
   counts and solving counts equal the brute force; the pruned search equals the unpruned one; contrast reasons are
   exact; the budget cases give `undecided`, `unsolvable` and `trivial`; the replay digest is pinned and 1 changed
   action changes it; `certify` agrees on at least 5 levels; at least 4 refusals carry `r3-g02.solver`; the R03-G02-01
   pins still hold.

2. **Simulators.** The same tests on both runtimes; the same pinned replay digest on each.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing RippleClockworkCoreTests
   ```

   Repeat with `--destination sim-26.5`.

3. **Regression.** The CI command locally (`swift test --package-path Packages/ExperiencesRound03`), the reference
   regression in two chunks, the script tests on their own, and the docs check.
