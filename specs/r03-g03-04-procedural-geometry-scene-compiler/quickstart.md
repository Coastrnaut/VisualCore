# Quickstart: R03-G03-04 validation

1. Host: `python3 scripts/migration_ledger.py run-check --gate R03-G03-04 --name host-scene -- swift test
   --package-path Packages/ExperiencesRound03 --filter PrismSymphonySceneTests`. Expected: all pass; probes
   `PROBE scene-digest <id> <hex>` (5 pinned) and `PROBE scene-compile-ms <ms>`.
2. Host, the shared coverage: `--name host-coverage -- swift test --package-path Packages/VisualCore --filter
   ProjectedCoverageTests`.
3. Simulators, the scene, experience and adopting still tests:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
     --destination sim-27.2 --action test --only-testing PrismSymphonySceneTests PrismSymphonyExperienceTests \
     RippleClockworkExperienceTests HarmonicHelixExperienceTests
   ```

   Run it as `--name sim-27` and again with `sim-26.5` as `--name sim-26`. Expected: the digests equal the host's,
   5 `PROBE still` lines meet the coverage bounds, the Ripple and Helix still digests are unchanged.
4. The shared part drawing: `xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
   VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing PartMeshDrawingTests`.
5. Stills: rerun step 3 for the Prism class with `VC_WRITE_STILLS=$PWD/docs/apps/prism-symphony/stills/<runtime>` and
   commit the PNGs.
6. CI locally: `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`; API baseline
   (`check_public_api.py --update`), documented API, package manifests.
7. Reference regression (two chunks), docs check, script tests (alone).
