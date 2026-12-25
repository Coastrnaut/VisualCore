# Quickstart: R03-G18-02 validation

1. Host: `swift test --package-path Packages/ExperiencesRound03 --filter WavefrontWeaverCoreTests` — every R03-G18-01
   test passes unchanged; the solver and replay suites pass with every value of spec §Model predictions and research
   S7.
2. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing WavefrontWeaverCoreTests` (and
   `sim-26.5`) — the pinned replay digest holds on both.
3. Scenarios to see in the test output: fx-small solved in 4 moves (work 253 + 227); duo solved in 7 with 14
   placements; cx-strand stranded (1 placement, 1 reachable); cx-flag solved with `contradictsFlag`; cx-tight's
   witness refused by the checker; fx-small undecided at budget 479 and solved at 480.
4. `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/WavefrontWeaver` and
   `python3 scripts/check_public_api.py` — documented, no baseline change.
