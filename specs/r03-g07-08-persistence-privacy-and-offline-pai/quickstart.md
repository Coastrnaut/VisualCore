# Quickstart: R03-G07-08 validation

1. Shared host: `swift test --package-path Packages/VisualCore --filter 'PuzzleSaveLimitTests'` (the default limit and a
   declared limit); then the API baseline and the documented-API check.
2. The six earlier games unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter '<Game>Save'`
   for Helix, Ripple, Prism, Archipelago, Spires and Locksmith (in chunks), with every pinned save digest, fixture,
   refusal code and `tooLarge` boundary as before.
3. Fountain host: `swift test --package-path Packages/ExperiencesRound03 --filter
   'BesselFountain(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`:
   - 12 round trips restore to equal digests;
   - 6 migrations keep every progress fact;
   - at least 10 refusals carry their typed reasons;
   - 100 of 100 witnesses solve and reconcile;
   - the audit finds 0 references, and the seeded string fails it;
   - the largest honest save is above 65,536 and at most 131,072 bytes;
   - an aided play stays aided across a restore.
4. Simulators: the Fountain suites plus `BesselFountainPersistenceStillTests` on sim-27.2 and sim-26.5. The save
   digests must equal the host's. Stills go under `docs/apps/bessel-fountain/stills-persistence/<runtime>/` and are
   compared with `python3 scripts/compare_stills.py --dir docs/apps/bessel-fountain/stills-persistence`.
5. Devices (after ImplementationLock-100): termination and relaunch, and airplane-mode play to level 100, on D1–D3.
