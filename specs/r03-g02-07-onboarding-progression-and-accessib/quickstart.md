# Quickstart: validating R03-G02-07

1. Shared host tests:
   `swift test --package-path Packages/VisualCore --filter "LevelProgressionTests|GuideComfortTests"`.
2. Ripple and Helix host tests:
   `swift test --package-path Packages/ExperiencesRound03 --filter "RippleClockwork|HarmonicHelix"` — expect the
   Ripple progress fixtures' digests, the 100-level hint run and the unchanged Helix progress digests.
3. Simulators (`run-check --gate R03-G02-07`): `scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
   --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing <Ripple suites>
   RippleClockworkExperienceTests/RippleClockworkGuideTests`, then sim-26.5; stills land in
   `docs/apps/ripple-clockwork/stills-guide/<runtime>/` with `TEST_RUNNER_VC_WRITE_STILLS`.
4. Helix: `python3 scripts/harmonic_helix_regression.py --only sim27`, then `--only sim26`.
5. API baselines, the reference regression (two chunks), `scripts/check_package_manifest.py` for Helix, script tests.

Expected: every suite passes; stills of rc-002, rc-022, rc-081 and the reduced celebration end frame per runtime,
differing by at most 2/255 between runtimes. See [contracts/guide.md](contracts/guide.md) and
[data-model.md](data-model.md).
