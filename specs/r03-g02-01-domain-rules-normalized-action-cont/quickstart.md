# Quickstart: R03-G02-01 validation

Record evidence for each check with:

```bash
python3 scripts/migration_ledger.py run-check --gate R03-G02-01 --name <check> -- <command>
```

1. **Host tests.** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkCoreTests
   ```

   Expected results:

   - 10 levels round-trip byte for byte, and their fingerprints are pinned.
   - At least 12 refusals, each with its `r3-g02.*` reason code.
   - A 40-action script reproduces its states and rejections; every rejection leaves the fingerprint unchanged.
   - At least 8 judgements equal the dense 1/8-tick brute force (including a graze between ticks and a wrapped hold).
   - Undo, redo and restart restore the exact fingerprints, including undo from `failed`.
   - `PuzzleValidator.certify` returns `valid`, shortest 3, and rejects 1 bad witness.

2. **Simulators.** Run on `sim-27.2`, then `sim-26.5`. Expected: the same pinned fingerprints and trace hash.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing RippleClockworkCoreTests
   ```

3. **CI.** The `round03-host-tests` job runs the whole package's host tests.

4. **Regression.** Run the VisualCore host suite, the reference regression in two chunks, the script tests on their
   own, and `validate_autocreator.py`.
