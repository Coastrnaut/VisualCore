# Quickstart: validate R03-G03-05

All commands run from the repository root through `python3 scripts/migration_ledger.py run-check --gate R03-G03-05
--name <name> --timeout 538 -- <argv>`.

1. Shared host tests: `swift test --package-path Packages/VisualCore --filter "GlowSettingTests|HueWheelTests"`.
2. VisualCore whole suite (VisualCore changed): `swift test --package-path Packages/VisualCore`.
3. API: `python3 scripts/check_public_api.py` (after `--update`) and `python3 scripts/check_documented_api.py --sources
   Packages/ExperiencesRound03/PrismSymphony`.
4. Prism host tests: `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyLookTests` — look
   digest pinned, refusals, twin luminance targets, hue colouring and ring states over the 200 curriculum scenes.
5. Shared GPU tests on both runtimes: `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering
   --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing
   VisualCoreRenderingTests/HueParityTests VisualCoreRenderingTests/LitPartDrawingTests
   VisualCoreRenderingTests/ShaderBundleTests` (and `sim-26.5`).
6. Prism simulator tests: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PrismSymphonyExperienceTests`
   (and `sim-26.5`); with `TEST_RUNNER_VC_WRITE_STILLS=<repo>/docs/apps/prism-symphony/stills-lit/<runtime>` in the
   environment (outside run-check, never in the argv) the five lit PNGs are written.
7. Reference regression in two chunks: `python3 scripts/release_check.py --only reference-engine-xcframework
   reference-build-projectm-ios-sim reference-clean` and `--only reference-test-anglerendering-ios27
   reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`.
8. Closing checks: `swift test --package-path Packages/ExperiencesRound03` (ci-local, split by `--filter` when near
   the limit), `python3 scripts/check_package_manifest.py --experience r03-g03.prism-symphony`,
   `python3 scripts/validate_docs.py`, `python3 scripts/test_scripts.py` (alone),
   `python3 scripts/validate_autocreator.py`, `python3 scripts/migration_ledger.py validate`,
   `python3 scripts/prepush_scan.py`.

Expected: every check exits 0 (the pre-push scan's 5 known findings excepted, recorded in
`docs/release/owner-push-blocked-2026-12-03.md`); look digest equal on the host and both runtimes; lit stills within
2/255 between runtimes.
