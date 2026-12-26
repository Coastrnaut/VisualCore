# Quickstart: R03-G16-05 — Color Vaults look

Prerequisites: `python3 scripts/verify_environment.py` passes; simulators exist for the runtimes `sim-27.2` and
`sim-26.5`; `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing before a build.

1. The lamp lift (host, then both simulators):
   `swift test --package-path Packages/VisualCore --filter LitLampTests` — 4 tests pass (measured 6.4 s);
   `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
   --destination sim-27.2 --action test --only-testing VisualCoreRenderingTests/LampParityTests
   VisualCoreRenderingTests/ShaderBundleTests VisualCoreRenderingTests/LitProgramSourceExpandedTests
   VisualCoreRenderingTests/SaturateParityTests VisualCoreRenderingTests/ShaderProgramVectorArrayTests --result-name
   <name>` (and `sim-26.5`) — `PROBE lamp-parity` ≤ 2/255 (measured 0 on both, 27.3 s and 25.0 s) and `PROBE
   vector-arrays u_quad size 2 u_pair size 3`; `python3 scripts/check_public_api.py` — "public declarations: 6516"
   (the lamp and the two vector array setters, implement amendment I1).
2. Polar Waveglass's twin adoption: `swift test --package-path Packages/ExperiencesRound03 --filter
   PolarWaveglassLook` (digest `3a74d7d8…ec40b1d`; measured 31 tests in 2 suites, 43.9 s); its parity, lit still
   and golden-frame tests on both runtimes with the stills written to `.autonomy/private/r03g1605-pw/<runtime>` and
   compared at `--limit 0` with `docs/apps/polar-waveglass/stills-lit/<runtime>` (measured worst 0/255 on both);
   `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` after `--write`.
3. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLookProbeTests` — run lengths
   per row 36/60/145/380/209, 36/48/101/212/135, 36/36/65/212/77, 36/24/37/92/45 and the class luminances of research
   D3 (measured: 2 tests in 1 suite, 15.2 s; no constant tuned).
4. Host look (twin, codes, states, refusals, governor, glow graphs, digest):
   `swift test --package-path Packages/ExperiencesRound03 --filter ColorVaultsLook --skip ColorVaultsLookPinTests`
   twice (equal `PROBE cv-look-digest`), pin, then `--filter ColorVaultsLookPinTests` and `--filter
   ColorVaultsSceneTests` (R03-G16-04's five scene digests unchanged). Measured: 32 tests in 2 suites (18.9 s and
   17.1 s), digest `5c9ae0cc9571f070fdfa753cf85f9e42a574f9b7dbb1b718246a6af0bd3d0b30` both times; pin 10.6 s;
   scene suites 61 tests in 6 suites, 70.1 s.
5. Simulator parity, safety, fallback and leaks: `python3 scripts/xcodebuild_package.py --package
   Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test
   --only-testing ColorVaultsSceneTests ColorVaultsExperienceTests --result-name <name>` (and `sim-26.5`, in
   parallel) — parity grids ≤ 2/255, look digest equal to the host, no flash, 0 leaks. Measured (both runtimes,
   148.8 s and 148.0 s): 18 class grids and 12 zero-vector grids, worst 1/255; `PROBE cv-look-digest
   5c9ae0cc…0b30`; `PROBE flash 0`; `PROBE uniform-vectors` vault 41, gate 29, lights 28, targets 28, clashes 16,
   backdrop 5.
6. Lit stills: export `TEST_RUNNER_VC_WRITE_STILLS` as the absolute path of `docs/apps/color-vaults/stills-lit/ios27`
   (then `ios26`; the repository root joined with the folder, created first, because the simulator test process does
   not run in the repository) in that run's shell only, never in an argv, and run only
   `ColorVaultsExperienceTests/ColorVaultsLitStillTests` (the flat still suite writes the same file names);
   in each folder `shasum -a 256 cv-001.png cv-021.png cv-041.png cv-061.png cv-081.png > SHA256SUMS`; then
   `python3 scripts/compare_stills.py --dir docs/apps/color-vaults/stills-lit` — ≤ 2/255 and both `SHA256SUMS: ok`
   (measured: 13 tests per runtime, 50.2 s and 51.3 s; worst 0/255 over 5 stills; both `SHA256SUMS: ok (5 stills)`).
7. CI group d locally, alone: `swift test --package-path Packages/ExperiencesRound03 --filter
   'SpectrumGarden|SurfaceSonata|InterferenceOrchard|PolarWaveglass|ColorVaults'` within 459 s (warning above 432 s;
   measured 442.8 s, in the warning band, nothing moves, research D11).
8. Reference regression in two chunks (`release_check.py --only` the three, then the four steps; measured 3/3 in 25.4 s
   and 4/4 in 32.5 s), docs check, script tests a, b, c alone (run-check `--timeout 900` each, analyze P6); then
   converge, `build_catalog.py --check` last, seal and record. Color Vaults' documented declarations: 390, 0
   undocumented (303 before).

Device work (frame time per tier, thermal behaviour, memory, the look on D1 → D2 → D3) waits for
`python3 scripts/migration_ledger.py guard-device` (ImplementationLock-100); D3 is never updated from iPadOS 26.5.
