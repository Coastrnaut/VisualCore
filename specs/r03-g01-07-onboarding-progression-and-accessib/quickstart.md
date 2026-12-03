# Quickstart: R03-G01-07 validation

1. **Host.**

   ```bash
   python3 scripts/migration_ledger.py run-check --gate R03-G01-07 --name host-guide -- swift test \
     --package-path Packages/ExperiencesRound03 \
     --filter "HarmonicHelix(Progress|Tutorial|Feedback|Clues)Tests"
   ```

   Expected:
   - the tutorial transcript shows 4 instructions once each and ends finished (SC-001);
   - 6 solve sequences give their pinned open sets (SC-002);
   - 7 of 7 status sentences match (SC-003);
   - the level-3 hint solves 100 of 100 levels within budget (SC-004);
   - the reduced celebration is never clipped by the flash limiter (SC-006);
   - 6 progress digests match and 5 malformed inputs are refused with their errors (SC-007);
   - `PROBE progress-digest <hex>` prints the pinned fixture digest.
2. **Simulators.** The four host suites plus `HarmonicHelixExperienceTests/HarmonicHelixGuideTests` and the look
   parity suite, on `sim-27.2` (`--name guide-27`) and `sim-26.5` (`--name guide-26`):

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing HarmonicHelixCoreTests/HarmonicHelixProgressTests \
     HarmonicHelixCoreTests/HarmonicHelixTutorialTests \
     HarmonicHelixCoreTests/HarmonicHelixFeedbackTests HarmonicHelixSceneTests/HarmonicHelixCluesTests \
     HarmonicHelixExperienceTests/HarmonicHelixGuideTests HarmonicHelixExperienceTests/HarmonicHelixLookParityTests
   ```

   Expected: the progress digest equals the host's; clue parity within 2/255 (SC-005); `PROBE guide-view` lists the
   level-list labels and the refusal sentence; clues off leave the lit frame bit-identical.
3. **Stills.** Rerun the still test with
   `TEST_RUNNER_VC_WRITE_STILLS=$PWD/docs/apps/harmonic-helix/stills-guide/<runtime>`; compare with
   `python3 scripts/compare_stills.py --dir docs/apps/harmonic-helix/stills-guide` (2/255, SC-008).
4. **Closing checks.** `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`; the reference
   regression (two chunks); docs; script tests (run alone).
