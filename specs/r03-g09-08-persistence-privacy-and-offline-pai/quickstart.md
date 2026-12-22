# Quickstart: R03-G09-08 validation

1. Shared host: `swift test --package-path Packages/VisualCore --filter 'RingTurns'` (L1 against a breadth-first walk
   enumeration on small ring products, the refusals of bad input); then the API baseline and the documented-API check.
2. Phase Prism unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter
   'PhasePrism(PlayRestore|Play|Save|ExperienceCore)Tests'`, with every pinned save digest, fixture and refusal code as
   before; its package manifest check.
3. Polar host: `swift test --package-path Packages/ExperiencesRound03 --filter
   'PolarWaveglass(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`:
   - 14 round trips restore to equal digests;
   - 6 migrations keep every progress fact;
   - at least 14 refusals carry their typed reasons, the four spec counterexamples among them;
   - the closed-form restore rule equals a breadth-first enumeration on the 10 smallest levels and two synthetic ones;
   - 100 of 100 witnesses solve and reconcile;
   - the audit finds 0 references, and the seeded string fails it;
   - the largest honest save is at most 65,536 bytes;
   - an aided play stays aided across a restore; a fresh save restores with no tick and accepts tick 0.
4. Simulators: the Polar suites plus `PolarWaveglassPersistenceStillTests` on sim-27.2 and sim-26.5. The save digests
   must equal the host's. Stills go under `docs/apps/polar-waveglass/stills-persistence/<runtime>/` and are compared
   with `python3 scripts/compare_stills.py --dir docs/apps/polar-waveglass/stills-persistence`.
5. Devices (after ImplementationLock-100): termination and relaunch, and airplane-mode play to level 100, on D1–D3.
