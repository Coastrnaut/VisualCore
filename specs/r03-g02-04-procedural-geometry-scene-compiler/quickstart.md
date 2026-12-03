# Quickstart: R03-G02-04 validation

1. Host: `python3 scripts/migration_ledger.py run-check --gate R03-G02-04 --name host-scene -- swift test
   --package-path Packages/ExperiencesRound03 --filter RippleClockworkSceneTests`. Expected: all pass; probes
   `PROBE scene-digest <id> <hex>` (5 pinned) and `PROBE scene-compile-ms <ms>`.
2. Simulators, the scene and experience tests:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package \
     --destination sim-27.2 --action test --only-testing RippleClockworkSceneTests RippleClockworkExperienceTests
   ```

   Run it as `--name scene-27` and again with `sim-26.5` as `--name scene-26`. Expected: the digests equal the host's,
   and 5 `PROBE still` lines meet the coverage bounds.
3. Stills: rerun step 2 with `VC_WRITE_STILLS=$PWD/docs/apps/ripple-clockwork/stills/<runtime>` and commit the PNGs.
4. CI locally: `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`.
5. Reference regression (two chunks), docs check, script tests (alone).
