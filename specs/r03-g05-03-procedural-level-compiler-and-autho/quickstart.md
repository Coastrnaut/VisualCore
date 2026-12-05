# Quickstart: R03-G05-03 validation

Prerequisites: the repository at `main`, Xcode with the iOS 27.2 and 26.5 simulator runtimes.

1. Shared helpers: `swift test --package-path Packages/VisualCore --filter
   "CurriculumTextTests|CurriculumHelpersTests"` — level ids, range checks, resource bytes and the curriculum
   variety plan pass, with vectors of the earlier games.
2. Adoptions: `swift test --package-path Packages/ExperiencesRound03 --filter
   "HarmonicHelixCoreTests|RippleClockworkCoreTests|PrismSymphonyCoreTests|HarmonicArchipelagoCoreTests"` — the
   curriculum byte-equality and pinned digest tests pass unchanged.
3. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresProbeTests` — prints the
   work, certificate size and solving count per band shape (research D6).
4. Color Alchemy Spires curriculum: `swift test --package-path Packages/ExperiencesRound03 --filter
   ColorAlchemySpiresCoreTests` — 100 levels, witnesses verify, certificates re-check to 1, brute force and
   `certify` agree on the small levels, no duplicate, ideas in order, digest equals the pin, the resource equals a
   fresh compile band by band, 6 refusals and one exhausted band.
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorAlchemySpiresCoreTests`, then
   `sim-26.5`; the digest pin holds on both. The same for `VisualCoreSimulationTests` in `Packages/VisualCore`.
6. API: `python3 scripts/check_public_api.py` — only the lifted helpers are new (the four of
   clarification 5 and `SeededRandom.partialShuffle`, plan amendment A7).

Expected outcome: every command exits 0. Evidence is recorded with `python3 scripts/migration_ledger.py run-check
--gate R03-G05-03 --name <check> -- <command>`.
