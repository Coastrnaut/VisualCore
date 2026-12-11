# Quickstart: validating R03-G08-04

Prerequisites: the repository at a commit containing this feature; Xcode with the iOS 27.2 and 26.5 simulators.

1. Probe (research D5): `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismSceneProbeTests`
   prints `PROBE vertices <id> tier <t> <count>` for the largest curriculum level and a rules-maximum level.
2. Scene on the host: `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismSceneTests`; expect
   the 800-scene sweep, refusals, records, cache and pinned digests to pass.
3. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --action test --only-testing PhasePrismSceneTests PhasePrismExperienceTests
   --destination sim-27.2` (then `sim-26.5`); the log holds `PROBE still pp-0X1 <runtime> sha256=<hex>`.
4. Stills to review: add `VC_WRITE_STILLS=docs/apps/phase-prism/stills/<runtime>` to step 3.

Contracts: [contracts/scene.md](contracts/scene.md). Data: [data-model.md](data-model.md).
