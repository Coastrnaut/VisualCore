# Quickstart: R03-G17-05 — Photon Orchard look

Prerequisites: `python3 scripts/verify_environment.py` passes; simulators exist for the runtimes `sim-27.2` and
`sim-26.5`; `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing before a build. Host runs
(`swift test`, the probe, the reference chunk 1, the script tests) run in the repository. Simulator runs and the
reference chunk 2 run from copies outside ~/Documents (research D13): `<export>` and `<clone>` below are relative
paths from the repository root into the lead's scratch area (recorded in each attestation's argv only).

0. The model (no repository write): `python3 -I .autonomy/private/lead-scripts/g1705/run_all.py` — 9 "reproduced
   yes" lines (Color Vaults' digest `5c9ae0cc…0b30`, Polar Waveglass's `3a74d7d8…ec40b1d`, R03-G17-04's records
   digest `487de9e7…6449`, counts `ee5a696d…`, five still records), then the predictions and `prediction digest
   d354a4b79a9929271cd6103a93aa16cf81da9b1c9159859a5b3eaeac0f44a2f0`.
1. The levelled lift (host): `swift test --package-path Packages/VisualCore --filter LitLevelledTests` — 5 tests;
   `python3 scripts/check_public_api.py` after `--update` — "public declarations: 6552; undocumented: 0".
2. Color Vaults' CPU adoption (host): `swift test --package-path Packages/ExperiencesRound03 --filter
   ColorVaultsLook` — every test passes,
   `PROBE cv-look-digest 5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30`.
3. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLookProbeTests` — run lengths
   per kind and row, `PROBE codes 200 579504 0`, `PROBE knots 326 438 0 0`, the class luminances of research D3.
4. Host look: `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLook --skip
   PhotonOrchardLookPinTests` twice (equal `PROBE po-look-digest`), pin, then `--filter PhotonOrchardLookPinTests`
   and `--filter PhotonOrchardSceneTests` (R03-G17-04's five scene pins unchanged).
5. Commit the experience locally (the export is of HEAD). Make the export: `mkdir -p` the folder, `git archive HEAD |
   tar -x -C <export>`, then an APFS clone of the ANGLE frameworks: `mkdir -p <export>/External/projectm-ios/Build`
   and `cp -c -R External/projectm-ios/Build/ANGLEFrameworks <export>/External/projectm-ios/Build/` (nothing in the
   repository's `External` changes). Record the exported commit in `<export>/.export-head`. Later refreshes copy only
   the files changed since that commit (`git diff --name-only <exported> HEAD`, then `git archive HEAD -- <paths> |
   tar -x -C <export>`), so unchanged files keep their times and the next build is incremental (plan O2).
6. Build once per runtime from the export: `python3 <export>/scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action
   build-for-testing` (then `sim-26.5`; one after the other).
7. Lift parity on both runtimes from the export: `python3 <export>/scripts/xcodebuild_package.py --package
   Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test
   --only-testing VisualCoreRenderingTests/LevelledParityTests VisualCoreRenderingTests/ShaderBundleTests
   VisualCoreRenderingTests/LitProgramSourceExpandedTests VisualCoreRenderingTests/LampParityTests --result-name
   <name>` (and `sim-26.5`) — `PROBE level-parity` ≤ 2/255.
8. Simulator parity, safety, fallback and leaks: `--package Packages/ExperiencesRound03 --only-testing
   PhotonOrchardSceneTests PhotonOrchardExperienceTests` per runtime from the export — 19 grids ≤ 2/255, look digest
   equal to the host, `PROBE flash` ≤ 3, `PROBE uniform-vectors` ≤ 32 per program, 0 leaks.
9. Lit stills: in that run's shell only, `TEST_RUNNER_VC_WRITE_STILLS` = the absolute path of
   `<export>/docs/apps/photon-orchard/stills-lit/ios27` (created first; then `ios26`), and run only
   `PhotonOrchardExperienceTests/PhotonOrchardLitStillTests`; copy the five PNGs into
   `docs/apps/photon-orchard/stills-lit/<runtime>`, prove the copy (`compare_stills.py --a <export folder> --b <repo
   folder> --limit 0`), write `SHA256SUMS` with `shasum -a 256 po-001.png po-021.png po-041.png po-061.png
   po-081.png > SHA256SUMS`, then `python3 scripts/compare_stills.py --dir docs/apps/photon-orchard/stills-lit` —
   ≤ 2/255 and both `SHA256SUMS: ok (5 stills)`.
10. Color Vaults' GLSL adoption (conditional): its lit still suite from the export with the write switch pointing at
    `<export>/.autonomy/private/r03g1705-cv/<runtime>`, compared with `docs/apps/color-vaults/stills-lit/<runtime>` at
    `--limit 0`; any difference → `cv-glsl-revert` (contracts/level.md).
11. CI group a locally, alone: `swift test --package-path Packages/ExperiencesRound03 --filter <group a>` with the
    committed filter of `.github/workflows/ci.yml:296` (eight games including PhotonOrchard; plan row 44)
    within 459 s (warning above 432 s).
12. Reference regression in two chunks (`release_check.py --only` the three steps in the repository, then the four
    steps from `<clone>`'s own script), docs check, script tests a, b, c alone (run-check `--timeout 900` each); then
    converge, `build_catalog.py --check` last, seal and record.

Device work (frame time per tier, thermal behaviour, memory, the look on D1 → D2 → D3) waits for
`python3 scripts/migration_ledger.py guard-device` (ImplementationLock-100); D3 is never updated from iPadOS 26.5.
