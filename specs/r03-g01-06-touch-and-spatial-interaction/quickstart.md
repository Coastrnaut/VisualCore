# Quickstart: R03-G01-06 validation

1. **Host.**

   ```bash
   python3 scripts/migration_ledger.py run-check --gate R03-G01-06 --name host-interaction -- swift test \
     --package-path Packages/ExperiencesRound03 --filter "HarmonicHelixInteractionTests|HarmonicHelixLookTests"
   ```

   Expected:
   - 12 touch, 12 keyboard and 12 accessibility transcripts give equal action lists and fingerprints;
   - picking fixtures pass at 100 %;
   - camera transcripts stay within the limits;
   - 8 refusals keep the fingerprint;
   - `PROBE interaction-digest <hex>` matches its pinned value;
   - the look digest is unchanged.
2. **Simulators.** The interaction tests plus the experience tests (input view, highlight parity, stills):

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing HarmonicHelixSceneTests/HarmonicHelixInteractionTests HarmonicHelixExperienceTests
   ```

   Run as `--name interaction-27`, then on `sim-26.5` as `--name interaction-26`. Expected:
   - the interaction digest equals the host's;
   - highlight parity is within 2/255;
   - `PROBE input-view` shows the key commands and accessibility elements;
   - the highlight and preview stills meet SC-007.
3. **Stills.** Rerun the still test with
   `TEST_RUNNER_VC_WRITE_STILLS=$PWD/docs/apps/harmonic-helix/stills-input/<runtime>`.
   Compare with `scripts/compare_stills.py` (2/255).
4. **Closing checks.**
   - CI locally: `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`;
   - the reference regression (two chunks);
   - docs;
   - script tests (run alone).
