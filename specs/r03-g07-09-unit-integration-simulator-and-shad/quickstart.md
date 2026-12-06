# Quickstart: R03-G07-09

1. Game host part: `swift test --package-path Packages/ExperiencesRound03 --filter BesselFountain`; expect 100
   witness replays and re-solves to pass and every catalog, save and kept-solution alteration named
   (see [contracts/regression.md](contracts/regression.md)).
2. Regenerate the Fountain's baselines on purpose only: its golden and session suites on sim-27.2 with
   `TEST_RUNNER_VC_WRITE_GOLDENS=1`, then commit the two fixtures ([data-model.md](data-model.md)).
3. `python3 scripts/bessel_fountain_regression.py` prints host, sim27, sim26, memory and stills and exits 0; the six
   earlier games' commands with `--only host` still exit 0 (no shared file changed, [research.md](research.md) §D9).
4. `python3 scripts/compare_stills.py --dir docs/apps/bessel-fountain/stills-golden` reports at most 2/255.
