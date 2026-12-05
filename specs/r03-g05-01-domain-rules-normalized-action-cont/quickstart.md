# Quickstart: R03-G05-01 validation

Record evidence for each check with:

```bash
python3 scripts/migration_ledger.py run-check --gate R03-G05-01 --name <check> -- <command>
```

1. **Shared piece, host.** Run:

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
   ```

   Expected: `CellGrid` indices, bounds, row and column travel order, neighbours and pairs equal a brute-force
   evaluation on every size 1 … 6 × 1 … 6; out-of-range input gives nil or empty.

2. **Adopter unchanged.** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound02 --filter ColorfallCanyons
   ```

   Expected: every pinned fingerprint, golden, regression and solver result is equal.

3. **Game kernel, host.** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresCoreTests
   ```

   Expected results:

   - 10 levels round-trip byte for byte, and their fingerprints are pinned.
   - At least 12 refusals, each with its `r3-g05.*` reason code.
   - A 40-action script reproduces its states and rejections; every rejection leaves the fingerprint unchanged.
   - At least 8 judgements equal the independent evaluation (win, one step short, order swap, conflict, diagonal,
     different heights, fixed spire, δ-11 wrap).
   - Undo, redo and restart restore the exact fingerprints, including undo from `failed`.
   - `PuzzleValidator.certify` returns `valid`, shortest 3, and rejects 1 bad witness.

4. **Simulators.** Run on `sim-27.2`, then `sim-26.5`, for `ColorAlchemySpiresCoreTests`,
   `ColorfallCanyonsCoreTests` and `CellGridTests`. Expected: the same pins on both runtimes.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorAlchemySpiresCoreTests
   ```

5. **API and packaging.** `python3 scripts/check_public_api.py` passes after the baseline update; the documented-API
   check passes for the game sources.

6. **Regression.** Run the VisualCore host suite, the reference regression in two chunks, the script tests on their
   own, and `validate_autocreator.py`.
