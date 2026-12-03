# Quickstart: R03-G02-08 validation

1. Shared host: `swift test --package-path Packages/VisualCore --filter
   'KeptSolutionsTests|StrictJSONTests|PuzzleSaveFormTests|SourcePrivacyAuditTests'`; API baseline and docs checks.
2. Helix unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelix`, then
   `python3 scripts/harmonic_helix_regression.py --only sim27` and `--only sim26`.
3. Ripple host: `swift test --package-path Packages/ExperiencesRound03 --filter
   'RippleClockwork(Solutions|PrivacyAudit|Save|ExperienceCore)Tests'` — 12 round trips equal, 6 migrations, ≥ 10
   refusals, 100 of 100 witnesses solve and reconcile, 0 audit findings (the seeded string fails), the largest save
   ≤ 64 KiB, an aided play stays aided across a restore.
4. Simulators: the same Ripple suites plus `RippleClockworkPersistenceStillTests` on sim-27.2 and sim-26.5; save
   digests equal the host's; stills under `docs/apps/ripple-clockwork/stills-persistence/<runtime>/`, compared with
   `python3 scripts/compare_stills.py --dir docs/apps/ripple-clockwork/stills-persistence`.
5. Devices (after ImplementationLock-100): termination and relaunch, airplane-mode play to level 100 on D1–D3.
