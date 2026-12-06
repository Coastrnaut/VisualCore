# Quickstart: R03-G06-09

1. Game host part: `swift test --package-path Packages/ExperiencesRound03 --filter GradientLocksmith`; expect 100
   witness replays and re-solves to pass and every catalog, save and kept-solution alteration named
   (see [contracts/regression.md](contracts/regression.md)).
2. The lift: `swift test --package-path Packages/VisualCore --filter FootprintCycles`; the five earlier games' memory
   suites on both runtimes print the same lines as before (see [research.md](research.md) §D9).
3. Regenerate Locksmith's baselines on purpose only: its golden and session suites on sim-27.2 with
   `TEST_RUNNER_VC_WRITE_GOLDENS=1`, then commit the two fixtures ([data-model.md](data-model.md)).
4. `python3 scripts/gradient_locksmith_regression.py` prints host, sim27, sim26, memory and stills and exits 0; the
   five earlier games' commands with `--only host` still exit 0.
5. `python3 scripts/compare_stills.py --dir docs/apps/gradient-locksmith/stills-golden` reports at most 2/255.
