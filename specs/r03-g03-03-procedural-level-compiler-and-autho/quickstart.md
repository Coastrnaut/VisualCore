# Quickstart: R03-G03-03 validation

Prerequisites: the repository at `main`, Xcode with the iOS 27.2 and 26.5 simulator runtimes.

1. Shared filler: `swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests` — the
   `CurriculumBandFillerTests` suite passes (seeds, ordering, tally, exhausted, refusals).
2. Ripple adoption: `swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkCoreTests` — the
   curriculum byte-equality and pinned digest tests pass unchanged.
3. Prism curriculum: `swift test --package-path Packages/ExperiencesRound03 --filter PrismSymphonyCoreTests` — 100
   levels, witnesses verify, certificates re-check to 1, brute force and `certify` agree on bands 1–4, no duplicate,
   ideas in order, digest equals the pin, the resource equals a fresh compile band by band, 6 refusals and one
   exhausted band.
4. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PrismSymphonyCoreTests`, then
   `sim-26.5`; the digest pin holds on both.
5. API: `python3 scripts/check_public_api.py` — only the filler's declarations are new.

Expected outcome: every command exits 0. Evidence is recorded with `python3 scripts/migration_ledger.py run-check
--gate R03-G03-03 --name <check> -- <command>`.
