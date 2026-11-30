# Quickstart: R02-G25-06

1. Host: `swift test --package-path Packages/ExperiencesRound02 --filter StarlightSurveyors` — feedback plans equal the
   clarified texts, kinds and haptics (every listed refusal code, a scripted session of turns, zooms, locks, unlocks,
   undo, redo and refusals, failures of the five causes — aperture, edge and unfinished in the campaign, depth in
   practice, glare on level 36 or 41 —, 200 seeded scripts of seed 2_556 against a restated plan, the outcome rule);
   the lights' fade rules and crossing measure over a scripted win and the adversarial flicker; the glow mesh's shell
   levels (nil equals today's mesh); the recipes' purity, the 400 catalog ambient recipes valid; each test < 10 s.
2. Simulator — labels and values, adjustable gimbals and zoom, level 1 won through the panel's controls with every
   step announced, recorded announcements and haptics, the refusal sentences in the panel, Reduce Flashing and Reduce
   Motion frames, the sound state table, equal logs at the three tiers and in the fallback, a tier change or memory
   warning mid-fade or mid-crystallization resetting nothing; the teaching tests with the refusal sentences:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound02 \
     --scheme ExperiencesRound02-Package --destination sim-27.2 --action test \
     --only-testing StarlightSurveyorsExperienceTests
   ```

3. Round-two chunk 1 passes (chunks 2, 3c, 3e and 3f with the filters of R02-G25-05's baselines likewise):

   ```bash
   swift test --package-path Packages/ExperiencesRound02 \
     --filter 'VoxelOrigami|MyceliumArchitect|ErosionPainter|CrystalQuarry|StarlightSurveyors'
   ```

4. App: `python3 scripts/release_check.py --only app-build-for-testing-ios27 app-unit-ios27`.
5. Reference, 7 of 7:

   ```bash
   python3 scripts/release_check.py --only reference-engine-xcframework \
     reference-build-projectm-ios-sim reference-clean
   python3 scripts/release_check.py --only reference-test-anglerendering-ios27 \
     reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26
   ```

6. Scripts, run alone: `python3 scripts/test_scripts.py` — passes.
7. Device (after ImplementationLock-100 only): sound, haptics and VoiceOver on D1–D3.

Evidence names (`python3 scripts/migration_ledger.py run-check --gate R02-G25-06 --name <check> -- <command>`):
`baseline-host`, `baseline-timing`, `baseline-round02-1`, `-2`, `-3c`, `-3e`, `-3f`, `host`, `host-2`, `host-3`,
`sim-27`, `round02-host-1`, `-2`, `-3c`, `-3e`, `-3f`, `rendering-27`, `rendering-26`, `experiences`, `host-full`,
`app-unit`, `reference-1`, `reference-2`, `script-tests` — the commands of R02-G24-06's checks with the Starlight
filters (`--filter StarlightSurveyors`, `--only-testing StarlightSurveyorsExperienceTests`, chunk 1 with
`StarlightSurveyors`) and `python3 scripts/test_scripts.py` for `script-tests`.
