# Quickstart: R03-G03-01 validation

Record evidence for each check with:

```bash
python3 scripts/migration_ledger.py run-check --gate R03-G03-01 --name <check> -- <command>
```

1. **Shared kernel, host.** Run:

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
   ```

   Expected: all 144 sums and differences, 12 distinct glyphs, all 6 chord kinds at all 12 roots, and refusal of
   values outside 0 … 11.

2. **Game kernel, host.** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyCoreTests
   ```

   Expected results:

   - 10 levels round-trip byte for byte, and their fingerprints are pinned.
   - At least 12 refusals, each with its `r3-g03.*` reason code.
   - A 40-action script reproduces its states and rejections; every rejection leaves the fingerprint unchanged.
   - At least 8 judgements equal the independent brute force (including an implied conflict and an any-root win).
   - Undo, redo and restart restore the exact fingerprints, including undo from `failed`.
   - `PuzzleValidator.certify` returns `valid`, shortest 3, and rejects 1 bad witness.

3. **Simulators.** Run on `sim-27.2`, then `sim-26.5`. Expected: the same pinned fingerprints and judgement digest.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PrismSymphonyCoreTests
   ```

4. **API.** `python3 scripts/check_public_api.py` passes after the baseline update; the documented-API check passes
   for the game sources.

5. **Regression.** Run the VisualCore host suite, the reference regression in two chunks, the script tests on their
   own, and `validate_autocreator.py`.
