# Quickstart: R03-G17-05 — Photon Orchard look

Prerequisites: `python3 scripts/verify_environment.py` passes; a simulator exists for the runtime
`sim-27.2` (iOS 26.5 runs at X-R03-G17); `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing
before a build. Host runs (`swift test`, the probe, the reference chunk 1, the script tests) run in the repository.
Simulator runs and the reference chunk 2 run from copies outside ~/Documents (research D13): `<export>` and `<clone>`
below are relative paths from the repository root into the lead's scratch area (recorded in each attestation's argv
only).

0. The model (no repository write): `python3 -I .autonomy/private/lead-scripts/g1705/run_all.py` — 9 "reproduced
   yes" lines (Color Vaults' digest `5c9ae0cc…0b30`, Polar Waveglass's `3a74d7d8…ec40b1d`, R03-G17-04's records
   digest `487de9e7…6449`, counts `ee5a696d…`, five still records), then the predictions and `prediction digest
   e2432ba4a2c0ff74a72d585dde52ec35116ace69bd18160246a9bcbbeb60916c` (about 10 s).
1. The levelled lift (host): `swift test --package-path Packages/VisualCore --filter LitLevelledTests` — 5 tests;
   `python3 scripts/check_public_api.py` after `--update` — one more public declaration than at T-001,
   "undocumented: 0". Branch A of contracts/translucent.md (no `translucentClasses` in the API
   baseline yet, the expected case): three more in total, and `swift test --package-path Packages/VisualCore --filter
   FarToNearTests` passes. Branch B: `git grep -n -F -e "public var translucentClasses: Set<Int>" --
   docs/api/visualcore-public-api.txt` prints the line.
2. Color Vaults' CPU adoption (host, after R03-G16-06's T-035 commit): `swift test --package-path
   Packages/ExperiencesRound03 --filter 'ColorVaultsLook|ColorVaultsHighlightTwinTests'` — every test passes,
   `PROBE cv-look-digest 5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30`.
3. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLookProbeTests` — run lengths
   per kind and row and the class luminances of research D3 (it reads committed code only).
4. Host look: `swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardLook --skip
   PhotonOrchardLookPinTests` twice (equal `PROBE po-look-digest`, `PROBE codes 200 579504 0`,
   `PROBE knots 326 438 0 0`, `PROBE glass` with ratio ≥ 2.5, steps ≥ 0.015 and 0.030, entered ≥ 1.25, quiet maximum <
   0.275), pin, then `--filter PhotonOrchardLookPinTests` and `--filter PhotonOrchardSceneTests` (R03-G17-04's five
   scene pins unchanged).
5. Commit the experience locally (the export is of HEAD). Make the export: `mkdir -p` the folder, `git archive HEAD |
   tar -x -C <export>`, then an APFS clone of the ANGLE frameworks: `mkdir -p <export>/External/projectm-ios/Build`
   and `cp -c -R External/projectm-ios/Build/ANGLEFrameworks <export>/External/projectm-ios/Build/` (nothing in the
   repository's `External` changes). Record the exported commit in `<export>/.export-head`. Later refreshes copy only
   the files changed since that commit (`git diff --name-only <exported> HEAD`, then `git archive HEAD -- <paths> |
   tar -x -C <export>`), so unchanged files keep their times and the next build is incremental (plan O2).
6. Build once from the export: `python3 <export>/scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action
   build-for-testing`; the runs below use `--action test`, each under 540 s, one after the other.
7. Lift parity from the export: `python3 <export>/scripts/xcodebuild_package.py --package
   Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test
   --only-testing VisualCoreRenderingTests/LevelledParityTests VisualCoreRenderingTests/ShaderBundleTests
   VisualCoreRenderingTests/LitProgramSourceExpandedTests VisualCoreRenderingTests/LampParityTests --result-name
   <name>` — `PROBE level-parity` ≤ 2/255. On branch A first the same command with `--only-testing
   VisualCoreRenderingTests/LitPartTranslucentTests VisualCoreRenderingTests/LitPartDrawingTests`: all pass.
8. Simulator parity, safety, fallback and leaks: `--package Packages/ExperiencesRound03 --only-testing
   PhotonOrchardSceneTests PhotonOrchardExperienceTests` from the export — 19 grids ≤ 2/255, `PROBE glass-composite` ≤
   2/255, look digest equal to the host, `PROBE flash` ≤ 3, `PROBE uniform-vectors` ≤ 32 per program, 0 leaks.
9. Lit stills: in that run's shell only, `TEST_RUNNER_VC_WRITE_STILLS` = the absolute path of
   `<export>/docs/apps/photon-orchard/stills-lit/ios27` (created first), and run only
   `PhotonOrchardExperienceTests/PhotonOrchardLitStillTests` (`PROBE elbow-visible` per still: at least 90 % clear);
   copy the five PNGs into `docs/apps/photon-orchard/stills-lit/ios27`, write `SHA256SUMS` there with `shasum -a 256
   po-001.png po-021.png po-041.png po-061.png po-081.png > SHA256SUMS`, then prove copy and sums (`python3
   scripts/compare_stills.py --a <export folder> --b <repo folder> --ids po-001 po-021 po-041 po-061 po-081 --limit 0`)
   — maxdiff 0/255 and `SHA256SUMS: ok (5 stills)`; a missing ok line is a failure (the script skips an absent file
   silently).
10. Color Vaults' GLSL adoption (conditional): its look and highlight parity, lit still and input suites from the export
    with the write switch pointing at `<export>/.autonomy/private/r03g1705-cv/ios27`, compared with
    `docs/apps/color-vaults/stills-lit/ios27` (5) and `docs/apps/color-vaults/stills-input/ios27` (9) at `--limit 0`;
    any difference → `cv-glsl-revert` (contracts/level.md).
11. CI group a locally, alone: `swift test --package-path Packages/ExperiencesRound03 --filter <group a>` with the
    committed filter of `.github/workflows/ci.yml:296` (eight games including PhotonOrchard; plan row 35)
    within 459 s (warning above 432 s).
12. Reference regression in two chunks (`release_check.py --only` the three steps in the repository, then the four
    steps from `<clone>`'s own script), docs check, script tests a, b, c alone (run-check `--timeout 900` each); then
    converge, `build_catalog.py --check` last, seal and record.

Device work (frame time per tier, thermal behaviour, memory, the look on D1 → D2 → D3) waits for
`python3 scripts/migration_ledger.py guard-device` (ImplementationLock-100); D3 is never updated from iPadOS 26.5.
