# Quickstart: R03-G16-03 — Color Vaults curriculum

Prerequisites: the repository at or after the R03-G16-03 implement commits; Xcode with the iOS 27.2 and 26.5
simulator runtimes (`python3 scripts/verify_environment.py`).

1. Probe (prints per-band attempts, rejections, medians, repairs, solver work and times):
   `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsProbeTests` → every band fills,
   medians strictly rising.
2. Write the resource (only when the compiler changed):
   `VC_WRITE_CURRICULUM=1 swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsProbeTests`.
3. Verify: `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsCoreTests` → 100 levels, each
   unique with a re-checked certificate and brute force, digest equal to the pin, resource byte-equal to a fresh
   compile (each band in one case, one slot per band through `compileSlot`).
4. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorVaultsCoreTests
   --result-name r03g1603-core-27` (then `sim-26.5`, `r03g1603-core-26`) → pass with the same digest.

Contract: [curriculum.md](contracts/curriculum.md); data: [data-model.md](data-model.md).
