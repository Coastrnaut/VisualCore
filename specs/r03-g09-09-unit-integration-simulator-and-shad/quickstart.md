# Quickstart: R03-G09-09

1. Game host part: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglass`; expect 100
   witness replays and 100 re-solves to pass and every catalog, save and kept-solution alteration named
   (counterexample 2: pw-037's budget 7 → 3 gives `level pw-037 budget` and `level pw-037 witness`; see
   [contracts/regression.md](contracts/regression.md)).
2. Regenerate the baselines on purpose only: the golden-frame and session suites on sim-27.2 with
   `TEST_RUNNER_VC_WRITE_GOLDENS=1` (the run fails on purpose after writing), fill the 19 shader pins from the
   `PROBE shader-digest` lines, then commit the two fixtures ([data-model.md](data-model.md)).
3. `python3 scripts/polar_waveglass_regression.py` prints host, sim27, sim26, memory and stills and exits 0; the
   eight earlier games' commands with `--only host` still exit 0; the adopters of R1 and R2 (research D11) rerun their
   Session and GoldenFrame suites on sim-27.2 and sim-26.5 with every pin, transcript and probe line unchanged.
4. `python3 scripts/compare_stills.py --dir docs/apps/polar-waveglass/stills-golden` reports at most 2/255 over the 21
   stills per runtime.
5. Device items (SC-008) wait for `ImplementationLock-100` and `python3 scripts/migration_ledger.py guard-device`.
