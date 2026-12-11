# Quickstart: validating R03-G09-04

Prerequisites: the repository at a commit containing this feature; Xcode with the iOS 27.2 and 26.5 simulators.

1. Shared sampler: `swift test --package-path Packages/VisualCore --filter MeshOutlinePolarTests`; Harmonic
   Archipelago unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelago`.
2. Probe (research D5): `swift test --package-path Packages/ExperiencesRound03 --filter
   PolarWaveglassSceneProbeTests` prints `PROBE vertices <id> tier <t> <count>` for every curriculum level and a
   rules-maximum level, and the largest.
3. Scene on the host: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassSceneTests`;
   expect the 800-scene sweep, refusals, records, cache and pinned digests to pass.
4. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --action test --only-testing PolarWaveglassSceneTests PolarWaveglassExperienceTests
   --destination sim-27.2` (then `sim-26.5`); the log holds `PROBE still pw-0X1 <runtime> sha256=<hex>`.
5. Stills to review: add `VC_WRITE_STILLS=docs/apps/polar-waveglass/stills/<runtime>` to step 4.

Contracts: [contracts/scene.md](contracts/scene.md). Data: [data-model.md](data-model.md).
