# Quickstart: R03-G05-04 validation

Prerequisites: the repository at `main`, Xcode with the iOS 27.2 and 26.5 simulator runtimes.

1. Probe: `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresSceneProbeTests` — prints
   `PROBE scene-vertices <row> <count>` for the largest shape (research D5).
2. Lifted helpers: `swift test --package-path Packages/VisualCore --filter SceneMeshTextTests` — summaries, first
   line, bounding sphere and `laidFlat` equal the earlier copies on their vectors.
3. Adoptions: `swift test --package-path Packages/ExperiencesRound03 --filter
   "HarmonicHelixSceneTests|RippleClockworkSceneTests|PrismSymphonySceneTests|HarmonicArchipelagoSceneTests"` — the
   pinned scene digests and refusal texts pass unchanged.
4. Scene: `swift test --package-path Packages/ExperiencesRound03 --filter ColorAlchemySpiresSceneTests` — 800 scenes,
   budgets, closure, beam hues equal to the trace, 5 pinned digests, refusals, cache equality.
5. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing ColorAlchemySpiresSceneTests
   ColorAlchemySpiresExperienceTests`, then `sim-26.5` — digests equal, stills meet the coverage bounds.
6. API: `python3 scripts/check_public_api.py` — only the lifted helpers are new in VisualCore.

Expected outcome: every command exits 0. Evidence is recorded with `python3 scripts/migration_ledger.py run-check
--gate R03-G05-04 --name <check> -- <command>`.
