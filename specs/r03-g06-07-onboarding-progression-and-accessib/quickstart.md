# Quickstart: validating R03-G06-07

1. Run the shared lifts' host tests, then the Locksmith host tests, then the five adopters' pins:

   ```bash
   swift test --package-path Packages/VisualCore --filter "GuideHintRoute|LevelProgressCardNotes"
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "GradientLocksmith"
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicHelix|RippleClockwork|PrismSymphony"
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicArchipelago|ColorAlchemySpires"
   ```

   Expect the Locksmith progress fixture digests, the 100-level hint run, the 200 first views, the wheel clash values,
   the unchanged R03-G06-06 interaction digests, and the five earlier games' hint, tutorial and progress pins
   unchanged.

2. Run the Locksmith simulator tests on `sim-27.2`, then `sim-26.5`, through `run-check --gate R03-G06-07`:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing GradientLocksmithExperienceTests/GradientLocksmithGuideTests \
     GradientLocksmithExperienceTests/GradientLocksmithLookParityTests \
     GradientLocksmithExperienceTests/GradientLocksmithLitStillTests \
     GradientLocksmithExperienceTests/GradientLocksmithInputTests
   ```

   With `TEST_RUNNER_VC_WRITE_STILLS` set, the stills land in `docs/apps/gradient-locksmith/stills-guide/<runtime>/`.
   Check them with `scripts/compare_stills.py --dir` (SHA256SUMS).

3. Run the remaining checks: the API baselines, the reference regression in two chunks, the five adopters' package
   manifests (`scripts/check_package_manifest.py --experience <id> --write`), docs validation and the script tests.

**Expected:** every suite passes. Each runtime holds stills of gl-021, gl-061 and gl-081 with clues on, the reduced
celebration end frame of gl-001 and the portrait first view of gl-082; the runtimes differ by at most 2/255. With
clues off, the R03-G06-05 lit stills and the R03-G06-06 input stills are byte-identical. See
[contracts/guide.md](contracts/guide.md) and [data-model.md](data-model.md).
