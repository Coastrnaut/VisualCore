# Quickstart: R03-G05-08 validation

1. Shared host: `swift test --package-path Packages/VisualCore --filter
   'PuzzleExperienceCoreTests|KeptSolutionsReplayTests|PlayRestoreCheckTests|PuzzleSave|PuzzleSession'`; then the API
   baseline and the documented-API check.
2. Prism, Ripple and Archipelago unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter
   'PrismSymphony|RippleClockwork|HarmonicArchipelago'` with every pinned save digest, fixture, refusal code and
   control list as before; Helix untouched (its suites run with the host sweep); the three package manifests
   rewritten with `check_package_manifest.py --write`.
3. Spires host: `swift test --package-path Packages/ExperiencesRound03 --filter
   'ColorAlchemySpires(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`:
   - 12 round trips restore to equal digests;
   - 6 migrations keep every progress fact;
   - at least 10 refusals carry their typed reasons;
   - 100 of 100 witnesses solve and reconcile;
   - the audit finds 0 references, and the seeded string fails it;
   - the largest save is at most 64 KiB;
   - an aided play stays aided across a restore.
4. Simulators: the Spires suites plus `ColorAlchemySpiresPersistenceStillTests` on sim-27.2 and sim-26.5. The save
   digests must equal the host's. Stills go under `docs/apps/color-alchemy-spires/stills-persistence/<runtime>/` and
   are compared with `python3 scripts/compare_stills.py --dir docs/apps/color-alchemy-spires/stills-persistence`.
5. Devices (after ImplementationLock-100): termination and relaunch, and airplane-mode play to level 100, on D1–D3.
