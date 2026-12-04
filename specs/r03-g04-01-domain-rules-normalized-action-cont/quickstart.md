# Quickstart: R03-G04-01 validation

Record evidence for each check with:

```bash
python3 scripts/migration_ledger.py run-check --gate R03-G04-01 --name <check> -- <command>
```

1. **Shared pieces, host.** Run:

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreMathTests
   ```

   Expected: `StandingMode` equals the independent evaluation at every k for M = 8, 16 and 32, modes 1 … 8 and 16
   phases, within the kernel bound. `PolylineCourse` matches Helix's cases, the grazing (uncertain) cases and the
   clearance exemptions. `GridPoint` encodes with keys x, y, z.

2. **Adopters unchanged.** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelix
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter RippleClockwork
   ```

   Expected: every pinned fingerprint, trace hash, digest and curriculum is equal.

3. **Game kernel, host.** Run:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelagoCoreTests
   ```

   Expected results:

   - 10 levels round-trip byte for byte, and their fingerprints are pinned.
   - At least 12 refusals, each with its `r3-g04.*` reason code.
   - A 40-action script reproduces its states and rejections; every rejection leaves the fingerprint unchanged.
   - At least 8 judgements equal the independent evaluation (including grazing, crossing, shared-island exemption,
     drift failure and a coupled retune).
   - Undo, redo and restart restore the exact fingerprints, including undo from `failed`.
   - `PuzzleValidator.certify` returns `valid`, shortest 3, and rejects 1 bad witness.

4. **Simulators.** Run on `sim-27.2`, then `sim-26.5`, for `HarmonicArchipelagoCoreTests`, the two adopters' Core
   tests and the shared suites. Expected: the same pins on both runtimes.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing HarmonicArchipelagoCoreTests
   ```

5. **API and packaging.** `python3 scripts/check_public_api.py` passes after the baseline update. The documented-API
   check passes for the game and the shared sources. The Helix and Ripple package-manifest deltas name only the adopted
   files.

6. **Regression.** Run the VisualCore host suite, the reference regression in two chunks, the script tests on their
   own, and `validate_autocreator.py`.
