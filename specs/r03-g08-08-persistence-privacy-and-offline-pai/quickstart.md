# Quickstart: R03-G08-08 validation

1. Shared host: `swift test --package-path Packages/VisualCore --filter 'PuzzleMoveResultTests|PuzzleSessionTests'`
   (a refusal, a move, a solving and a failing commit through L1); then the API baseline and the documented-API check.
2. The six adopters unchanged: `swift test --package-path Packages/ExperiencesRound03 --filter
   '<Game>(Save|ExperienceCore)Tests'` for Fountain, Locksmith, Spires, Symphony, Ripple and Archipelago (in chunks),
   with every pinned save digest, fixture and refusal code as before.
3. Prism host: `swift test --package-path Packages/ExperiencesRound03 --filter
   'PhasePrism(Solutions|PlayRestore|PrivacyAudit|Play|Save|ExperienceCore)Tests'`:
   - 12 round trips restore to equal digests;
   - 6 migrations keep every progress fact;
   - at least 10 refusals carry their typed reasons, the four spec counterexamples among them;
   - the closed-form restore rule equals a breadth-first enumeration on six levels (research D3);
   - 100 of 100 witnesses solve and reconcile;
   - the audit finds 0 references, and the seeded string fails it;
   - the largest honest save is at most 65,536 bytes;
   - an aided play stays aided across a restore.
4. Simulators: the Prism suites plus `PhasePrismPersistenceStillTests` on sim-27.2 and sim-26.5. The save digests must
   equal the host's. Stills go under `docs/apps/phase-prism/stills-persistence/<runtime>/` and are compared with
   `python3 scripts/compare_stills.py --dir docs/apps/phase-prism/stills-persistence`.
5. Devices (after ImplementationLock-100): termination and relaunch, and airplane-mode play to level 100, on D1–D3.
