# Quickstart: R03-G01-01 validation

Record evidence for each check with:

```bash
python3 scripts/migration_ledger.py run-check --gate R03-G01-01 --name <check> -- <command>
```

1. **Host tests.** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixCoreTests
   ```

   Expected results:

   - 10 levels round-trip byte for byte, and their fingerprints are pinned.
   - At least 12 refusals, each with its reason code.
   - A 40-action script reproduces its states and rejections. Every rejection leaves the fingerprint unchanged.
   - At least 8 judgements equal the brute-force result.
   - Undo, redo and restart restore the exact fingerprints.
   - `PuzzleValidator.certify` returns `valid`, shortest 3, and rejects 1 bad witness.

2. **Simulators.** Repeat with `sim-26.5`. Expected: the same pinned fingerprints and trace hash on both runtimes.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing HarmonicHelixCoreTests
   ```

3. **CI.** The `round03-host-tests` job runs the host command above.

4. **Regression.** Run the VisualCore host suite, the reference regression in two chunks, the script tests on their
   own, and `validate_autocreator.py`.
