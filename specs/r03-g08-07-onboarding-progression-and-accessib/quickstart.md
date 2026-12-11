# Quickstart: validating R03-G08-07

1. Run the shared lift's host tests, then the Prism host tests, then the two adopters' pins:

   ```bash
   swift test --package-path Packages/VisualCore --filter "SurfaceClueMark|ClueShapeWords"
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "PhasePrism"
   ```

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter "BesselFountainClues|HarmonicArchipelago"
   ```

   Expect the Prism progress fixture digests, the 100-level hint run, the 200 first views, the ring shortfall values,
   and the R03-G08-06 interaction digest and the two earlier games' clue names unchanged.

2. Run the Prism simulator tests on `sim-27.2`, then `sim-26.5`, through `run-check --gate R03-G08-07`:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing PhasePrismExperienceTests/PhasePrismGuideTests \
     PhasePrismExperienceTests/PhasePrismLookParityTests \
     PhasePrismExperienceTests/PhasePrismLitStillTests \
     PhasePrismExperienceTests/PhasePrismInputTests
   ```

   With `TEST_RUNNER_VC_WRITE_STILLS` set, the stills land in `docs/apps/phase-prism/stills-guide/<runtime>/`. Check
   them with `scripts/compare_stills.py --dir` (SHA256SUMS).

3. Run the remaining checks: the API baseline, the reference regression in two chunks, the adopters' and Phase Prism's
   package manifests (`scripts/check_package_manifest.py --experience <id> --write`), docs validation and the script
   tests.

**Expected:** every suite passes. Each runtime holds stills of pp-021, pp-061 and pp-082 with clues on, the reduced
celebration end frame of pp-001 and the portrait first view of pp-082; the runtimes differ by at most 2/255. With clues
off, the R03-G08-05 lit stills and the R03-G08-06 input stills are byte-identical. See
[contracts/guide.md](contracts/guide.md) and [data-model.md](data-model.md).
