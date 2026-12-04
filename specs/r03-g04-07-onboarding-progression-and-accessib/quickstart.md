# Quickstart: validating R03-G04-07

1. Run the shared host tests:

   ```bash
   swift test --package-path Packages/VisualCore --filter "SphereFraming|LevelProgressionTests"
   ```

2. Run the Archipelago host tests, then the other round-three games' pins:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicArchipelago"
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicHelix|PrismSymphony|RippleClockwork"
   ```

   Expect the Archipelago progress fixture digests, the 100-level hint run, the 200 first views, and the Helix,
   Ripple and Prism digests unchanged.

3. Run the shared simulator test through `run-check --gate R03-G04-07`:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
     --scheme VisualCoreRendering-Package --destination sim-27.2 --action test \
     --only-testing VisualCoreRenderingTests/SurfaceClueUniformsTests
   ```

4. Run the Archipelago simulator tests on `sim-27.2`, then `sim-26.5`:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing HarmonicArchipelagoExperienceTests/HarmonicArchipelagoGuideTests \
     HarmonicArchipelagoExperienceTests/HarmonicArchipelagoLookParityTests \
     HarmonicArchipelagoExperienceTests/HarmonicArchipelagoLitStillTests \
     HarmonicArchipelagoExperienceTests/HarmonicArchipelagoInputTests
   ```

   With `TEST_RUNNER_VC_WRITE_STILLS` set, the stills land in `docs/apps/harmonic-archipelago/stills-guide/<runtime>/`.
   Check them with `scripts/compare_stills.py --dir` (SHA256SUMS). Run the Helix and Ripple look parity suites once
   on `sim-27.2`.

5. Run the remaining checks: the API baselines, the reference regression in two chunks,
   `scripts/check_package_manifest.py --experience r03-g04.harmonic-archipelago --write`, docs validation and the
   script tests.

**Expected:** every suite passes. Each runtime holds stills of ha-021, ha-041 and ha-081 with clues on, the reduced
celebration end frame and the portrait first view of ha-041; the runtimes differ by at most 2/255. With clues off and
at a square view, the R03-G04-05 lit stills and digest and the R03-G04-06 interaction digest are unchanged. See
[contracts/guide.md](contracts/guide.md) and [data-model.md](data-model.md).
