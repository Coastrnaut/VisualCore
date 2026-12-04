# Quickstart: R03-G04-04 validation

1. The shared strip, on the host: `python3 scripts/migration_ledger.py run-check --gate R03-G04-04 --name host-strip
   -- swift test --package-path Packages/VisualCore --filter MeshShapesStripTests`.
2. The scene, on the host: `--name host-scene -- swift test --package-path Packages/ExperiencesRound03 --filter
   HarmonicArchipelagoSceneTests`. Expected: every test passes, with the probes `PROBE scene-digest <id> <hex>`
   (5 pinned) and `PROBE scene-compile-ms <ms>`.
3. Simulators, the scene and experience tests:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
     --destination sim-27.2 --action test \
     --only-testing HarmonicArchipelagoSceneTests HarmonicArchipelagoExperienceTests
   ```

   Run it as a run-check on `sim-27.2` and again on `sim-26.5`. Expected: the digests equal the host's, and 5
   `PROBE still` lines meet the coverage bounds. Run `VisualCoreScenesTests` in the VisualCore package scheme on
   both runtimes too.
4. Stills: rerun the still class (`--only-testing HarmonicArchipelagoExperienceTests/HarmonicArchipelagoStillTests`)
   with `TEST_RUNNER_VC_WRITE_STILLS=$PWD/docs/apps/harmonic-archipelago/stills/<runtime>`, then commit the PNGs.
5. CI locally: `--name ci-local -- swift test --package-path Packages/ExperiencesRound03` and `--name baseline-host`
   for VisualCore. Then update and check the API baseline (`check_public_api.py --update`), and run the documented
   API check.
6. Reference regression (two chunks), docs check, script tests (alone).
