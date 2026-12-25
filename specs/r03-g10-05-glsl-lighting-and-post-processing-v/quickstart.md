# Quickstart: R03-G10-05 — Standing Wave Garden look

Prerequisites: `python3 scripts/verify_environment.py` passes; simulators `sim-27.2` and `sim-26.5` exist.

1. Shared lifts: `swift test --package-path Packages/VisualCore --filter GlowSettingScaled` and the
   `UniformArrayPaddingTests` of VisualCoreShaderSource (host); `python3 scripts/check_public_api.py` passes after the
   baseline update shows only the two new declarations; `python3 scripts/check_documented_api.py` passes; the seven-step
   reference regression in two chunks passes.
2. Host (look table, codes, states, η rule, twin, digest):
   `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenLook` — every test passes; the
   digest equals the pinned literal.
3. Simulator parity and stills (each runtime, run-checks `sim-27`, `sim-26`):
   `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
   --destination sim-27.2 --action test --only-testing StandingWaveGardenExperienceTests --result-name <name>` —
   parity within 2/255, safety, fallback and leak tests pass.
4. Lit stills: export `TEST_RUNNER_VC_WRITE_STILLS` to `docs/apps/standing-wave-garden/stills-lit/ios27` (and
   `ios26`), run `StandingWaveGardenExperienceTests/StandingWaveGardenLitStillTests`, then
   `python3 scripts/compare_stills.py --dir docs/apps/standing-wave-garden/stills-lit` — at most 2/255 per channel.
5. CI round03 group c locally, docs check, script tests; then converge, seal and record.
