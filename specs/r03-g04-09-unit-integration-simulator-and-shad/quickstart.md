# Quickstart: R03-G04-09

1. Game host part: `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicArchipelago`; expect 100
   witness replays and re-solves to pass and every catalog, save and kept-solution alteration named
   (see [contracts/regression.md](contracts/regression.md)).
2. Earlier games: `--filter "PrismSymphony|RippleClockwork|HarmonicHelix"` pass unchanged (and the VisualCore suites
   of any lifted piece, see [research.md](research.md) §D9).
3. Regenerate Archipelago's baselines on purpose only: its golden and session suites on sim-27.2 with
   `TEST_RUNNER_VC_WRITE_GOLDENS=1`, then commit the two fixtures ([data-model.md](data-model.md)).
4. `python3 scripts/harmonic_archipelago_regression.py` prints host, sim27, sim26, memory and stills and exits 0;
   `prism_symphony_regression.py --only host`, `ripple_clockwork_regression.py --only host` and
   `harmonic_helix_regression.py --only host` still exit 0.
5. `python3 scripts/compare_stills.py --dir docs/apps/harmonic-archipelago/stills-golden` reports at most 2/255.
