# Quickstart: validating R03-G07-04

Prerequisites: the repository at a commit containing this feature; Xcode with the iOS 27.2 and 26.5 simulators.

1. Probe (research D3, D4, D7): `swift test --package-path Packages/ExperiencesRound03 --filter
   BesselFountainSceneProbeTests` prints `PROBE vertices <id> tier <t> <count>` for the largest curriculum level and
   a rules-maximum level, `PROBE lid-gap <units>` and `PROBE fold <units>`.
2. Lifted band: `swift test --package-path Packages/VisualCore --filter MeshBandTests`.
3. Scene on the host: `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountainSceneTests`;
   expect the 800-scene sweep, refusals, records, cache and pinned digests to pass.
4. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --action test --only-testing BesselFountainSceneTests BesselFountainExperienceTests
   --destination sim-27.2` (then `sim-26.5`); the log holds `PROBE still bf-0X1 <runtime> sha256=<hex>`.
5. Band on the simulators: `--package Packages/VisualCore --scheme VisualCore-Package --only-testing
   VisualCoreScenesTests` on both runtimes.
6. Stills to review: add `VC_WRITE_STILLS=docs/apps/bessel-fountain/stills/<runtime>` to step 4.

Contracts: [contracts/scene.md](contracts/scene.md). Data: [data-model.md](data-model.md).
