# Quickstart: validating R03-G07-07

1. Run the shared lift's host tests, then the Fountain host tests, then the three adopters' pins:

   ```bash
   swift test --package-path Packages/VisualCore --filter "SurfaceClueMark"
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "BesselFountain"
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicHelix|RippleClockwork|HarmonicArchipelago"
   ```

   Expect the Fountain progress fixture digests, the 100-level hint run, the 200 first views, the crown direction
   values, the R03-G07-06 interaction digest (updated only for the crown direction clause, with the reason recorded),
   and the three earlier games' clue pins unchanged.

2. Run the Fountain simulator tests on `sim-27.2`, then `sim-26.5`, through `run-check --gate R03-G07-07`:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing BesselFountainExperienceTests/BesselFountainGuideTests \
     BesselFountainExperienceTests/BesselFountainLookParityTests \
     BesselFountainExperienceTests/BesselFountainLitStillTests \
     BesselFountainExperienceTests/BesselFountainInputTests
   ```

   With `TEST_RUNNER_VC_WRITE_STILLS` set, the stills land in `docs/apps/bessel-fountain/stills-guide/<runtime>/`.
   Check them with `scripts/compare_stills.py --dir` (SHA256SUMS).

3. Run the remaining checks: the API baseline, the reference regression in two chunks, the adopters' and Bessel
   Fountain's package manifests (`scripts/check_package_manifest.py --experience <id> --write`), docs validation and
   the script tests.

**Expected:** every suite passes. Each runtime holds stills of bf-022, bf-042 and bf-081 with clues on, the reduced
celebration end frame of bf-001 and the portrait first view of bf-082; the runtimes differ by at most 2/255. With
clues off, the R03-G07-05 lit stills and the R03-G07-06 input stills are byte-identical. See
[contracts/guide.md](contracts/guide.md) and [data-model.md](data-model.md).
