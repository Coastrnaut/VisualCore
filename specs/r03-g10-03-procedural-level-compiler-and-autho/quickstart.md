# Quickstart: R03-G10-03 validation

Prerequisites: the repository at `main`, Xcode with the iOS 27.2 and 26.5 simulator runtimes.

1. Shared lifts: `swift test --package-path Packages/VisualCore --filter CurriculumLiftTests`: each of the six steps
   on fixed inputs (repair rounds and its three "ambiguous" exits, index vectors, the verdict order through `accept`
   with `replays` called only last, the least fingerprint, a repeated key across bands, the three decode errors).
2. Polar Waveglass unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests`
   — the per-band byte equality, the pinned digest and the probe pass after the adoption; then
   `python3 scripts/check_package_manifest.py --experience r03-g09.polar-waveglass` passes after `--write` (only the
   compiler's and curriculum's hashes moved).
3. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter StandingWaveGardenProbeTests` — one `PROBE`
   line per band (attempts, rejections by reason, work, certificate size, space, moves and median, thorns and
   effective thorns).
4. Standing Wave Garden curriculum: `swift test --package-path Packages/ExperiencesRound03 --filter
   StandingWaveGardenCoreTests` — 100 levels, witnesses verify, certificates re-check to 1, brute force and
   `certify` agree on every level, no duplicate (thorn reorder and exact mirror included; counterexample 3's level
   and its inexact mirror keep distinct keys), ideas in order, medians rising, digest equals the pin, the resource
   equals a fresh compile band by band, at least 6 refusals and one exhausted band, the three counterexamples caught.
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing StandingWaveGardenCoreTests
   --result-name r03g1003-core-27`, then `sim-26.5`; the digest pin holds on both. The same for
   `VisualCoreSimulationTests` in `Packages/VisualCore` with scheme `VisualCore-Package`.
6. API: `python3 scripts/check_public_api.py` — only the six steps are new;
   `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` passes.

Expected outcome: every command exits 0. Evidence is recorded with `python3 scripts/migration_ledger.py run-check
--gate R03-G10-03 --name <check> -- <command>` (names in plan.md, "Tests and commands").
