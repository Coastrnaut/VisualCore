# Quickstart: R03-G12-02 validation

Prerequisites: the repository at `main` with R03-G12-01 committed; Xcode with the iOS 27.2 and 26.5 simulator
runtimes (`sim-27.2`, `sim-26.5`).

1. Shared step: `swift test --package-path Packages/VisualCore --filter PuzzleShortestPath` — every test passes.
2. API baseline: `python3 scripts/check_public_api.py` — exit 0 after `--update` (only the new lines added).
3. Game host: `swift test --package-path Packages/ExperiencesRound03 --filter NeonMosaicRouteCoreTests` — the 59
   committed tests unchanged and the new solver and replay tests pass; `r03-g12-fx-small` solves in 4 swaps with
   work 313 + 93; `nm-snake` is `stranded`; the counterexamples match spec §Counterexamples.
4. Memory (local, opt-in): `VC_MEASURE_MEMORY=1 swift test --package-path Packages/ExperiencesRound03 --filter
   NeonMosaicRouteSolverTests/memory` — prints the peak resident size of the full search of `nm-tall` (900,900
   states); recorded in research.md, under 128 MB.
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing NeonMosaicRouteCoreTests
   --result-name core-27` and the same with `sim-26.5`; the replay digest equals the host pin.
6. Documentation: `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/NeonMosaicRoute/Core`
   and for `Packages/VisualCore/Sources/VisualCoreSimulation` — no undocumented public declaration.
7. CI mirror (round-three host group c), the reference regression in two chunks, the script tests, `docs`, and
   `python3 scripts/build_catalog.py --check` last.
