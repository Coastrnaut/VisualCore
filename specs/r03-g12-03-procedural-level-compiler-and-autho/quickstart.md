# Quickstart: R03-G12-03 — Neon Mosaic Route curriculum

Prerequisites: the repository at or after the R03-G12-03 implement commits; Xcode with the iOS 27.2 and 26.5
simulator runtimes (`python3 scripts/verify_environment.py`).

1. Shared steps on the host:
   `swift test --package-path Packages/VisualCore --filter 'GridSymmetryTests|PuzzleWalkTests'` → all pass.
2. Probe (prints per-band attempts, medians, work and certificates):
   `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteProbeTests` → every band fills,
   medians strictly rising.
3. Write the resource (only when the compiler changed):
   `VC_WRITE_CURRICULUM=1 swift test --package-path Packages/ExperiencesRound03 --filter`
   `NeonMosaicRouteCurriculumTests`.
4. Verify: `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCoreTests` → 100 levels,
   each unique with a re-checked certificate, digest equal to the pin, resource byte-equal to a fresh compile.
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing NeonMosaicRouteCoreTests
   --result-name r03g1203-core-27` (then `sim-26.5`) → pass with the same digest.

Contracts: [curriculum.md](contracts/curriculum.md), [grid-symmetry-walk.md](contracts/grid-symmetry-walk.md); data:
[data-model.md](data-model.md).
