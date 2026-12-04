# Quickstart: R03-G03-08 validation

1. Shared host (only if research D1 lifts a piece): `swift test --package-path Packages/VisualCore --filter
   'PuzzleSavePartsTests|PuzzleWatchingTests|KeptSolutionsTests'`; API baseline and docs checks.
2. Ripple and Helix unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter
   'RippleClockwork|HarmonicHelix'` with every pinned save digest, fixture and refusal code as before.
3. Prism host: `swift test --package-path Packages/ExperiencesRound03 --filter
   'PrismSymphony(Solutions|PrivacyAudit|Save|ExperienceCore)Tests'`:
   - 12 round trips restore to equal digests;
   - 6 migrations keep every progress fact;
   - at least 10 refusals carry their typed reasons;
   - 100 of 100 witnesses solve and reconcile;
   - the audit finds 0 references, and the seeded string fails it;
   - the largest save is at most 64 KiB;
   - an aided play stays aided across a restore.
4. Simulators: the same Prism suites plus `PrismSymphonyPersistenceStillTests` on sim-27.2 and sim-26.5. The save
   digests must equal the host's. Stills go under `docs/apps/prism-symphony/stills-persistence/<runtime>/` and are
   compared with `python3 scripts/compare_stills.py --dir docs/apps/prism-symphony/stills-persistence`.
5. Devices (after ImplementationLock-100): termination and relaunch, and airplane-mode play to level 100, on D1–D3.
