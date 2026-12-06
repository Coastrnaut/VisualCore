# Quickstart: R03-G06-08 validation

1. Shared host: `swift test --package-path Packages/VisualCore --filter 'BundledCatalogCacheTests'`; then the API
   baseline and the documented-API check.
2. The five earlier games unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter
   '<Game>'` for Helix, Ripple, Prism, Archipelago and Spires (in chunks), with every pinned save digest, fixture,
   refusal code and control list as before; their package manifests rewritten with `check_package_manifest.py
   --write` where one exists.
3. Locksmith host: `swift test --package-path Packages/ExperiencesRound03 --filter
   'GradientLocksmith(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`:
   - 12 round trips restore to equal digests;
   - 6 migrations keep every progress fact;
   - at least 10 refusals carry their typed reasons;
   - 100 of 100 witnesses solve and reconcile;
   - the audit finds 0 references, and the seeded string fails it;
   - the largest save is at most 64 KiB;
   - an aided play stays aided across a restore.
4. Simulators: the Locksmith suites plus `GradientLocksmithPersistenceStillTests` on sim-27.2 and sim-26.5. The save
   digests must equal the host's. Stills go under `docs/apps/gradient-locksmith/stills-persistence/<runtime>/` and are
   compared with `python3 scripts/compare_stills.py --dir docs/apps/gradient-locksmith/stills-persistence`.
5. Devices (after ImplementationLock-100): termination and relaunch, and airplane-mode play to level 100, on D1–D3.
