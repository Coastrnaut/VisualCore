# Quickstart: R03-G09-05 — Polar Waveglass look

Prerequisites: `python3 scripts/verify_environment.py` passes; simulators `sim-27.2` and `sim-26.5` exist.

1. Host (look table, codes, states, ρ rule, twin, digest):
   `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassLook` — every test passes; the
   digest equals the pinned literal.
2. Simulator parity and stills (each runtime, run-checks `sim-27`, `sim-26`):
   `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package
   --destination sim-27.2 --action test --only-testing PolarWaveglassExperienceTests --result-name <name>` — parity
   within 2/255, safety, fallback and leak tests pass.
3. Lit stills: export `TEST_RUNNER_VC_WRITE_STILLS` to `docs/apps/polar-waveglass/stills-lit/ios27` (and `ios26`),
   run `PolarWaveglassExperienceTests/PolarWaveglassLitStillTests`, then `python3 scripts/compare_stills.py --dir
   docs/apps/polar-waveglass/stills-lit` — at most 2/255 per channel.
4. CI round03 part c locally, docs check, script tests; then converge, seal and record.
