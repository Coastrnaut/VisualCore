# Quickstart: validating R03-G09-07

Prerequisites: the repository at a commit with this feature's tasks done; Xcode with the iOS 27.2 and 26.5 simulator
runtimes (`sim-27.2`, `sim-26.5`). Every command runs from the repository root through
`python3 scripts/migration_ledger.py run-check --gate R03-G09-07 --name <name> -- <command>` so the exit code and the
log are recorded.

1. **Shared lift (N1).** `swift test --package-path Packages/VisualCore --filter GuideSentences` — the counted cases
   pass; then the API baseline and documented-API checks.
2. **Adopters.** `swift test --package-path Packages/ExperiencesRound03 --filter
   "<Game>Feedback"` for Bessel Fountain, Gradient Locksmith, Harmonic Archipelago, Color Alchemy Spires, Phase Prism,
   Ripple Clockwork and Prism Symphony (one `|`-joined filter)
   — every pinned hint sentence unchanged; `python3 scripts/check_package_manifest.py --experience <id> --write` for
   the seven adopters.
3. **Polar Core.** `swift test --package-path Packages/ExperiencesRound03 --filter
   "PolarWaveglassProgress|PolarWaveglassTutorial|PolarWaveglassFeedback"` — sequences, fixtures and digests, the
   tutorial transcript, the 7 status sentences, the hints of all 100 levels (SC-001 … SC-004, SC-007 host part).
4. **Polar Scene.** `swift test --package-path Packages/ExperiencesRound03 --filter
   "PolarWaveglassClues|PolarWaveglassFirstView"` — the clue table, the twin's darkening, the cue table, the notice,
   the gate hints, `PROBE first-view 200/200` (SC-008).
5. **Unchanged suites.** `--filter "PolarWaveglassInteraction|PolarWaveglassLook"` on the host: the interaction and look
   digests as pinned.
6. **Simulators.** `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing
   PolarWaveglassExperienceTests/PolarWaveglassGuideTests --result-name <name>`, then the same on `sim-26.5`, then the
   look parity, lit still and input suites — the views, the clue parity, the stills of D10 written byte-identical on
   both runtimes, the progress digest equal to the host's (SC-005 … SC-007).
7. **Closing checks.** The reference regression in two chunks, `ci-local` round03 halves, `validate_docs.py`,
   `test_scripts.py`, `validate_autocreator.py` and `build_catalog.py --check` last.

Expected outcome: every run-check exits 0; the stills and their `SHA256SUMS` are under
`docs/apps/polar-waveglass/stills-guide/<runtime>/`. Device checks (VoiceOver, largest Dynamic Type, tutorial feel)
wait for ImplementationLock-100.
