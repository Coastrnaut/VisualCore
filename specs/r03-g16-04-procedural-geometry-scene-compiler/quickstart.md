# Quickstart: validating R03-G16-04

Prerequisites: the repository at a commit containing this feature; Xcode with the iOS 27.2 and 26.5 simulators; no
other chain compiling `Packages/ExperiencesRound03` (`pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'`
prints nothing).

1. Shared ring: `swift test --package-path Packages/VisualCore --filter MeshSectorRingTests`; Gradient Locksmith
   unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmith` (its five pinned scene
   digests pass); `python3 scripts/check_package_manifest.py --experience r03-g06.gradient-locksmith`.
2. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneProbeTests` prints
   `PROBE piece row <r> …` (row 0: tile 60 / 36, turning gate 865 / 696, pinned gate 1,104 / 1,020, floor 36 / 20,
   tube 209 / 340, bar 74 / 128, circle beacon with three marks 507 / 836, star 48 / 28), `PROBE rules-max row <r>
   vertices <v> parts 15` (21,767 / 15,563 / 12,117 / 7,567) and, through the compiler, one `PROBE scene` line per
   curriculum scene, the row sums (1,278,942 / 940,770 / 717,742 / 458,790), `PROBE gate-builds-total 1732`,
   `PROBE records-digest-200 aae02070…` and `PROBE counts-digest-200 ea06a13f…`.
3. Scene on the host: `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsSceneTests`; expect
   the 800-scene sweep, records, closure, cache, refusals, counterexamples and the five pinned digests to pass
   (`PROBE scene-digest cv-0X1 <hex>`); the filter selects the whole test target, so the probe's lines appear too
   (one sweep per process); `--filter ColorVaultsPinSetTests` alone proves no digest is "RECORD".
4. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --action test --only-testing ColorVaultsSceneTests ColorVaultsExperienceTests
   --destination sim-27.2` (then `sim-26.5`); the log holds the same scene digests and
   `PROBE still cv-0X1 <runtime> sha256=<hex>` with drawn ≥ 0.95 and stray ≤ 0.02.
5. Stills to review: export `TEST_RUNNER_VC_WRITE_STILLS` as the absolute path of
   `docs/apps/color-vaults/stills/<runtime>` and run step 4 with `--only-testing
   ColorVaultsExperienceTests/ColorVaultsStillTests`.
6. CI groups: group c's filter no longer names `ColorVaults`; group d's ends with `|ColorVaults`.

Contracts: [contracts/scene.md](contracts/scene.md). Data: [data-model.md](data-model.md). Decisions:
[research.md](research.md).
