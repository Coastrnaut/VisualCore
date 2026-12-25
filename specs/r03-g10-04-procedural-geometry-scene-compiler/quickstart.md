# Quickstart: validating R03-G10-04

Prerequisites: the repository at a commit containing this feature; Xcode with the iOS 27.2 and 26.5 simulators.

1. Shared pieces: `swift test --package-path Packages/VisualCore --filter 'MinimumSpanTests|MeshDialMarkTests'`;
   Polar Waveglass unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglass`.
2. Core profile: `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenCoreTests`.
3. Probe (research D5): `swift test --package-path Packages/ExperiencesRound03 --filter
   StandingWaveGardenSceneProbeTests` prints `PROBE vertices <id> tier <t> <count>` for every curriculum level and a
   rules-maximum level, and the largest.
4. Scene on the host: `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenSceneTests`;
   expect the 800-scene sweep, refusals, records, cache and pinned digests to pass.
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --action test --only-testing StandingWaveGardenSceneTests
   StandingWaveGardenExperienceTests --destination sim-27.2` (then `sim-26.5`); the log holds
   `PROBE still swg-0X1 <runtime> sha256=<hex>`.
6. Stills to review: add `VC_WRITE_STILLS=docs/apps/standing-wave-garden/stills/<runtime>` to step 5.

Contracts: [contracts/scene.md](contracts/scene.md). Data: [data-model.md](data-model.md).
