# Quickstart: R03-G03-04 validation

1. Host: `python3 scripts/migration_ledger.py run-check --gate R03-G03-04 --name host-scene -- swift test
   --package-path Packages/ExperiencesRound03 --filter PrismSymphonySceneTests`. Expected: all pass; probes
   `PROBE scene-digest <id> <hex>` (5 pinned) and `PROBE scene-compile-ms <ms>`.
2. Host, the shared coverage: `--name host-coverage -- swift test --package-path Packages/VisualCore --filter
   ProjectedCoverageTests`.
3. Simulators, the scene, experience and adopting still tests:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
     --destination sim-27.2 --action test --only-testing PrismSymphonySceneTests PrismSymphonyExperienceTests
   python3 scripts/ripple_clockwork_regression.py
   python3 scripts/harmonic_helix_regression.py
   ```

   Run the first as a run-check on `sim-27.2` and again on `sim-26.5` (the Prism targets only). Ripple Clockwork and
   Harmonic Helix run through their regression scripts, because their presenter, fault and memory suites need a
   process of their own: one run of all four targets fails them with `.readback` (plan amendment I4). Expected: the
   digests equal the host's, 5 `PROBE still` lines meet the coverage bounds, every regression part passes with the
   Ripple and Helix stills unchanged.
4. The shared part drawing: `xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
   VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing
   VisualCoreRenderingTests/PartMeshDrawingTests` (that package needs the target name in the test id).
5. Stills: rerun the Prism still class (`--only-testing PrismSymphonyExperienceTests/PrismSymphonyStillTests`) with
   `TEST_RUNNER_VC_WRITE_STILLS=$PWD/docs/apps/prism-symphony/stills/<runtime>` (xcodebuild passes only
   `TEST_RUNNER_`-prefixed variables to the test process) and commit the PNGs.
6. CI locally: `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`; API baseline
   (`check_public_api.py --update`), documented API, package manifests.
7. Reference regression (two chunks), docs check, script tests (alone).
