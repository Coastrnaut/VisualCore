# Quickstart: validating R03-G03-07

1. Run the shared host tests:

   ```bash
   swift test --package-path Packages/VisualCore \
     --filter "HueGlyphClueTests|LevelProgressionTests|GuideComfortTests"
   ```

2. Run the Prism, Ripple and Helix host tests:

   ```bash
   swift test --package-path Packages/ExperiencesRound03 \
     --filter "PrismSymphony|RippleClockworkProgressTests|HarmonicHelix"
   ```

   Expect three results:

   - the Prism progress fixture digests;
   - the 100-level hint run;
   - the Ripple and Helix progress digests, unchanged.

3. Run the shared simulator tests through `run-check --gate R03-G03-07`:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering \
     --scheme VisualCoreRendering-Package --destination sim-27.2 --action test \
     --only-testing VisualCoreRenderingTests/HueClueParityTests VisualCoreRenderingTests/ShaderBundleTests \
     VisualCoreUITests/GuidePanelNoteTests
   ```

   Then run the same command with `--destination sim-26.5`.

4. Run the Prism simulator tests:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing PrismSymphonyExperienceTests/PrismSymphonyGuideTests \
     PrismSymphonyExperienceTests/PrismSymphonyLookParityTests PrismSymphonyExperienceTests/PrismSymphonyLitStillTests
   ```

   Then run it with `--destination sim-26.5`. With `TEST_RUNNER_VC_WRITE_STILLS` set, the stills land in
   `docs/apps/prism-symphony/stills-guide/<runtime>/`. Check them with `scripts/compare_stills.py --dir` (SHA256SUMS).

5. Run the remaining checks:

   - the API baselines;
   - the reference regression, in two chunks;
   - `scripts/check_package_manifest.py --experience R03-G03 --write`;
   - docs validation;
   - the script tests.

**Expected:** every suite passes. Each runtime holds stills of ps-022, ps-041 and ps-061 with clues on, plus the
reduced celebration end frame. The runtimes differ by at most 2/255. With clues off, the lit stills of R03-G03-05 are
unchanged. See [contracts/guide.md](contracts/guide.md) and [data-model.md](data-model.md).
