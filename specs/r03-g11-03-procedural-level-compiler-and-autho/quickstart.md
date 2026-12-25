# Quickstart: R03-G11-03 validation

Prerequisites: the repository at `main`, Xcode with the iOS 27.2 and 26.5 simulator runtimes.

1. Shared lift: `swift test --package-path Packages/VisualCore --filter CurriculumIdeasTests`: the idea gate (empty
   set, boundary band, late idea, mixed set) and the twin search (none, first of two, target skipped, key calls
   counted) on fixed inputs.
2. Standing Wave Garden unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter
   StandingWaveGardenCoreTests` — the per-band byte equality, the pinned digest and the probe pass after the
   adoption.
3. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter SinewaveSculptorProbeTests` — one `PROBE`
   line per band (attempts, rejections by reason, work, certificate size, space, moves and median, voids and levels
   with voids).
4. Sinewave Sculptor curriculum: `swift test --package-path Packages/ExperiencesRound03 --filter
   SinewaveSculptorCoreTests` — 100 levels, witnesses verify, certificates re-check to 1, brute force and `certify`
   agree on every level, no duplicate (void reorder, quarter turns, reflection and renumbering included), ideas in
   order, medians rising, digest equals the pin, the resource equals a fresh compile band by band, at least 6
   refusals and one exhausted band, the three counterexamples caught.
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing SinewaveSculptorCoreTests
   --result-name r03g1103-core-27`, then `sim-26.5`; the digest pin holds on both. The same for
   `VisualCoreSimulationTests` in `Packages/VisualCore` with scheme `VisualCore-Package`.
6. API: `python3 scripts/check_public_api.py` — only the two steps are new;
   `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` passes.

Expected outcome: every command exits 0. Evidence is recorded with `python3 scripts/migration_ledger.py run-check
--gate R03-G11-03 --name <check> -- <command>` (names in plan.md, "Tests and commands").
