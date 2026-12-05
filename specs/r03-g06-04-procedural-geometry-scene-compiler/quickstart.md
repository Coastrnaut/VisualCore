# Quickstart: validating R03-G06-04

Prerequisites: the repository at a commit containing this feature; Xcode with the iOS 27.2 and 26.5 simulators.

1. Probe (the vertex estimate, research D6):
   `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithSceneProbeTests` prints
   `PROBE vertices <id> tier <t> <count>` for gl-082 and the curriculum maximum.
2. Lifted helpers: `swift test --package-path Packages/VisualCore --filter SceneMeshBuildTests`.
3. Scene on the host: `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmithSceneTests`;
   expect the curriculum sweep, refusals, records, cache and pinned digests to pass.
4. Adopters unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter <F>` with
   `F="HarmonicHelixSceneTests|RippleClockworkSceneTests|PrismSymphonySceneTests|HarmonicArchipelagoSceneTests|`
   `ColorAlchemySpiresSceneTests"` (one pattern, joined).
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --action test --only-testing GradientLocksmithSceneTests GradientLocksmithExperienceTests
   --destination sim-27.2` (then `sim-26.5`); the log holds `PROBE still gl-0X1 <runtime> sha256=<hex>`.
6. Stills to review: add `VC_WRITE_STILLS=docs/apps/gradient-locksmith/stills/<runtime>` to step 5.

Contracts: [contracts/scene.md](contracts/scene.md). Data: [data-model.md](data-model.md).
