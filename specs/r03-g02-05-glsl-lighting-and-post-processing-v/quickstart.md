# Quickstart: validate R03-G02-05

All commands run from the repository root through `python3 scripts/migration_ledger.py run-check --gate R03-G02-05
--name <name> --timeout 538 -- <argv>`.

1. Shared host tests: `swift test --package-path Packages/VisualCore --filter "FrameTimeGovernorTests|LitShadingTests"`
   — the governor traces and the lighting twin pass.
2. VisualCore whole suite (VisualCore changed): `swift test --package-path Packages/VisualCore`.
3. API: `python3 scripts/check_public_api.py` (after `--update`) and `python3 scripts/check_documented_api.py --sources
   Packages/ExperiencesRound03/RippleClockwork`.
4. Ripple host tests: `swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkLookTests` — look
   digest pinned, refusals, twin peaks, ripple formula and sheet below the path in the 800-scene sweep.
5. Shared GLSL parity on both runtimes: `python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering
   --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing
   VisualCoreRenderingTests/LightingParityTests` (and `sim-26.5`).
6. Ripple simulator tests: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing RippleClockworkLookTests
   RippleClockworkExperienceTests` (and `sim-26.5`); with
   `TEST_RUNNER_VC_WRITE_STILLS=<repo>/docs/apps/ripple-clockwork/stills-lit/<runtime>` set in the environment (not
   the argv) the five lit PNGs are written.
7. Reference regression in two chunks: `python3 scripts/release_check.py --only reference-engine-xcframework
   reference-build-projectm-ios-sim reference-clean` and `--only reference-test-anglerendering-ios27
   reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26`.
8. Closing checks: `swift test --package-path Packages/ExperiencesRound03` (ci-local),
   `python3 scripts/validate_docs.py`,
   `python3 scripts/test_scripts.py` (alone), `python3 scripts/validate_autocreator.py`,
   `python3 scripts/migration_ledger.py validate`, `python3 scripts/prepush_scan.py`.

Expected: every check exits 0; look digest equal on the host and both runtimes; lit stills within 2/255 between
runtimes.
