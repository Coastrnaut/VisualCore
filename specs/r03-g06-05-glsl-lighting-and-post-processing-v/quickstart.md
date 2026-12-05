# Quickstart: validate R03-G06-05

All commands run from the repository root through `python3 scripts/migration_ledger.py run-check --gate R03-G06-05
--name <name> --timeout 538 -- <argv>` (relative paths only in the argv).

1. Shared host tests: `swift test --package-path Packages/VisualCore --filter VertexCodeTests`.
2. VisualCore whole suite (VisualCore changed): `swift test --package-path Packages/VisualCore`.
3. API: `python3 scripts/check_public_api.py` (after `--update`) and `python3 scripts/check_documented_api.py --sources
   <dir>` for `Packages/ExperiencesRound03/GradientLocksmith/Scene`, `.../Experience` and
   `Packages/VisualCore/Sources/VisualCoreScenes` (one directory per run).
4. Game host tests: `swift test --package-path Packages/ExperiencesRound03 --filter
   "GradientLocksmithLookTests|ColorAlchemySpiresLookTests"` — look digest pinned, refusals, twin order and caps,
   block hues, part codes and pin states over the 200 curriculum scenes; Spires' codes unchanged after adoption.
5. Shared GPU tests on both runtimes: `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering
   --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing
   VisualCoreRenderingTests/VertexCodeParityTests VisualCoreRenderingTests/ShaderBundleTests` (and `sim-26.5`).
6. Game simulator tests: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
   GradientLocksmithExperienceTests` (and `sim-26.5`); with `TEST_RUNNER_VC_WRITE_STILLS` set in the environment
   (outside the run-check argv) to the runtime's `docs/apps/gradient-locksmith/stills-lit/<runtime>` the five lit
   PNGs are written.
7. Adopter on both runtimes: the same script with `--only-testing
   ColorAlchemySpiresExperienceTests/ColorAlchemySpiresLitStillTests` — the stills' SHA-256 equal to the committed
   PNGs.
8. Reference regression in two chunks: `python3 scripts/release_check.py --only reference-engine-xcframework
   reference-build-projectm-ios-sim reference-clean` and `--only reference-test-anglerendering-ios27
   reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`.
9. Closing checks: the CI round-three host job locally split by game (`--filter "HarmonicHelix|RippleClockwork|
   PrismSymphony"` and `--filter "HarmonicArchipelago|ColorAlchemySpires|GradientLocksmith"`),
   `python3 scripts/check_package_manifest.py --experience <id>` for the changed games, `python3
   scripts/validate_docs.py`, `python3 scripts/test_scripts.py` (alone), `python3 scripts/validate_autocreator.py`,
   `python3 scripts/migration_ledger.py validate`, `python3 scripts/build_catalog.py --check` (last),
   `python3 scripts/prepush_scan.py`.

Expected: every check exits 0; look digest equal on the host and both runtimes; lit stills within 2/255 between the
runtimes; Color Alchemy Spires' lit stills byte-identical to their committed PNGs.
