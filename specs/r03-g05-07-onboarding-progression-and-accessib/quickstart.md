# Quickstart: validating R03-G05-07

1. Run the Spires host tests, then the other round-three games' pins:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "ColorAlchemySpires"
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 \
     --filter "HarmonicHelix|PrismSymphony|RippleClockwork|HarmonicArchipelago"
   ```

   Expect the Spires progress fixture digests, the 100-level hint run, the 200 first views, the cell beam values, the
   unchanged R03-G05-06 interaction digest, and the Helix, Ripple, Prism and Archipelago digests unchanged.

2. Run the shared simulator test through `run-check --gate R03-G05-07`:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
     --scheme VisualCoreRendering-Package --destination sim-27.2 --action test \
     --only-testing VisualCoreRenderingTests/HueClueUniformsTests
   ```

3. Run the Spires simulator tests on `sim-27.2`, then `sim-26.5`:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing ColorAlchemySpiresExperienceTests/ColorAlchemySpiresGuideTests \
     ColorAlchemySpiresExperienceTests/ColorAlchemySpiresLookParityTests \
     ColorAlchemySpiresExperienceTests/ColorAlchemySpiresLitStillTests \
     ColorAlchemySpiresExperienceTests/ColorAlchemySpiresInputTests
   ```

   With `TEST_RUNNER_VC_WRITE_STILLS` set, the stills land in `docs/apps/color-alchemy-spires/stills-guide/<runtime>/`.
   Check them with `scripts/compare_stills.py --dir` (SHA256SUMS). Run the Prism look parity and guide suites once on
   `sim-27.2`.

4. Run the remaining checks: the API baselines, the reference regression in two chunks, the Prism package manifest
   (`scripts/check_package_manifest.py --experience r03-g03.prism-symphony --write`; its shaders file changes), docs
   validation and the script tests.

**Expected:** every suite passes. Each runtime holds stills of cas-021, cas-061 and cas-081 with clues on, the reduced
celebration end frame of cas-001 and the portrait first view of cas-081; the runtimes differ by at most 2/255. With
clues off, the R03-G05-05 lit stills and the R03-G05-06 input stills are byte-identical. See
[contracts/guide.md](contracts/guide.md) and [data-model.md](data-model.md).
