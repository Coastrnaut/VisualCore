# Quickstart: R03-G09-03 validation

Prerequisites: the repository at `main`, Xcode with the iOS 27.2 and 26.5 simulator runtimes.

1. Shared draw: `swift test --package-path Packages/VisualCore --filter CurriculumDrawTests` — input refusals leave
   the generator untouched, the skip order holds, the lifted loop equals the pre-lift form on 1,000 seeded cases.
2. Phase Prism unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter PhasePrismCoreTests` — the
   per-band byte equality, the pinned digest and the probe pass after the forwarding change; then
   `python3 scripts/check_package_manifest.py --experience r03-g08.phase-prism` passes after `--write` (only the
   compiler's hash moved).
3. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassProbeTests` — one `PROBE` line
   per band (attempts, rejections by reason, work, certificate size, space, moves and median, shards).
4. Polar Waveglass curriculum: `swift test --package-path Packages/ExperiencesRound03 --filter PolarWaveglassCoreTests`
   — 100 levels, witnesses verify, certificates re-check to 1, brute force and `certify` agree on the small levels,
   no duplicate (reorder, mirror and admitted rotation included), ideas in order, medians rising, digest equals the
   pin, the resource equals a fresh compile band by band, at least 6 refusals and one exhausted band, the three
   counterexamples caught.
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PolarWaveglassCoreTests
   --result-name r03g0903-core-27`, then `sim-26.5`; the digest pin holds on both. The same for
   `VisualCoreSimulationTests` in `Packages/VisualCore` with scheme `VisualCore-Package`.
6. API: `python3 scripts/check_public_api.py` — only `CurriculumDraw`, its `start` and its `competitor` are new;
   `python3 scripts/check_documented_api.py --sources Packages/VisualCore/Sources/VisualCoreSimulation` passes.

Expected outcome: every command exits 0. Evidence is recorded with `python3 scripts/migration_ledger.py run-check
--gate R03-G09-03 --name <check> -- <command>` (names in plan.md, "Tests and commands").
