# Quickstart: R03-G15-03 — Interference Orchard curriculum

Prerequisites: the repository at or after the R03-G15-03 implement commits; Xcode with the iOS 27.2 and 26.5
simulator runtimes (`python3 scripts/verify_environment.py`).

1. Probe (prints per-band attempts, rejections, medians, repairs, solver work and times):
   `swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardProbeTests` → every band
   fills, medians strictly rising.
2. Write the resource (only when the compiler changed):
   `VC_WRITE_CURRICULUM=1 swift test --package-path Packages/ExperiencesRound03 --filter`
   `InterferenceOrchardProbeTests`.
3. Verify: `swift test --package-path Packages/ExperiencesRound03 --filter InterferenceOrchardCoreTests` → 100
   levels, each unique with a re-checked certificate, digest equal to the pin, resource byte-equal to a fresh compile
   (band 5 slot by slot).
4. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing InterferenceOrchardCoreTests
   --result-name r03g1503-core-27` (then `sim-26.5`) → pass with the same digest.

Contract: [curriculum.md](contracts/curriculum.md); data: [data-model.md](data-model.md).
