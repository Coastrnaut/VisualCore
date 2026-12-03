# Quickstart: R03-G02-09

1. Shared host tests: `swift test --package-path Packages/VisualCore --filter "RegressionPieces|RegressionSupport"`.
2. Game host part: `swift test --package-path Packages/ExperiencesRound03 --filter RippleClockwork`; expect every
   witness and re-solve to pass and every alteration kind named. Helix: `--filter HarmonicHelix` passes unchanged.
3. Regenerate Ripple's baselines on purpose only: run its golden and session suites on sim-27.2 with
   `TEST_RUNNER_VC_WRITE_GOLDENS=1`, then commit the fixtures (Helix's are never regenerated here).
4. `python3 scripts/ripple_clockwork_regression.py` prints host, sim27, sim26, memory and stills and exits 0;
   `python3 scripts/harmonic_helix_regression.py` still exits 0 with its six parts.
5. `python3 scripts/compare_stills.py --dir docs/apps/ripple-clockwork/stills-golden` reports at most 2/255.
