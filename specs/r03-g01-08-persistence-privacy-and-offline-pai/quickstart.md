# Quickstart: R03-G01-08 validation

1. Host: `swift test --package-path Packages/ExperiencesRound03 --filter
   'HarmonicHelix(Solutions|PrivacyAudit|Save|ExperienceCore)Tests'` — 12 round trips equal, 6 migrations, ≥ 10
   refusals, 100 of 100 witnesses solve and reconcile, 0 audit findings (and the seeded string fails), the largest
   save ≤ 64 KiB.
2. Simulators: the same suites plus `HarmonicHelixPersistenceStillTests` on sim-27.2 and sim-26.5; the save digests
   equal the host's; stills under `docs/apps/harmonic-helix/stills-persistence/<runtime>/`, compared with
   `scripts/compare_stills.py --dir docs/apps/harmonic-helix/stills-persistence`.
3. Devices (after ImplementationLock-100): termination and relaunch, airplane-mode play to level 100 on D1–D3.
