# Quickstart: R03-G01-09

1. Host part:
   `swift test --package-path Packages/ExperiencesRound03 --filter "HarmonicHelixRegression|HarmonicHelixGolden"`.
   Expect all witnesses and re-solves to pass, every alteration kind named, and 4 tiers declared.
2. Regenerate the baselines on purpose (only after a deliberate change): run the golden and session suites on sim-27.2
   with `TEST_RUNNER_VC_WRITE_GOLDENS=1`, then commit the fixtures.
3. Run the whole regression with `python3 scripts/harmonic_helix_regression.py`. It prints one line per part (host,
   sim27, sim26, memory, stills) and exits 0.
4. Compare the stills: `python3 scripts/compare_stills.py --dir docs/apps/harmonic-helix/stills-golden` reports a
   worst difference of at most 2/255.
