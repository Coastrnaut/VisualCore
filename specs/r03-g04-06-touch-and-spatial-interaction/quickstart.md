# Quickstart: R03-G04-06 validation

1. **Shared mapping (host).**

   ```bash
   python3 scripts/migration_ledger.py run-check --gate R03-G04-06 --name host-commit -- swift test \
     --package-path Packages/VisualCore --filter SteppedCommitTests
   ```

   Expected: step, set, wrap, clamp and nil cases pass; `check_public_api.py` and `check_documented_api.py` pass
   after the baseline update.
2. **Archipelago and Prism (host).**

   ```bash
   python3 scripts/migration_ledger.py run-check --gate R03-G04-06 --name host-interaction -- swift test \
     --package-path Packages/ExperiencesRound03 \
     --filter "HarmonicArchipelagoInteractionTests|HarmonicArchipelagoLookTests|PrismSymphonyInteractionTests"
   ```

   Expected: touch, keyboard and accessibility transcripts with equal action lists and fingerprints; the pick points
   of SC-R03G0406-002 at 100 %; camera limits held; refusals keep the fingerprint; `PROBE interaction-digest <hex>`
   pinned; the Archipelago look digest unchanged at select 0; the Prism interaction digest unchanged.
3. **Simulators** (`sim-27.2` as `--name interaction-27`, then `sim-26.5` as `--name interaction-26`):

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing HarmonicArchipelagoSceneTests/HarmonicArchipelagoInteractionTests \
     HarmonicArchipelagoExperienceTests/HarmonicArchipelagoInputTests \
     HarmonicArchipelagoExperienceTests/HarmonicArchipelagoLookParityTests \
     PrismSymphonySceneTests/PrismSymphonyInteractionTests PrismSymphonyExperienceTests/PrismSymphonyInputTests
   ```

   Expected: digest equal to the host's; selection parity within 2/255; `PROBE input-view` lists the key commands
   and the island and bridge elements; the stills meet SC-R03G0406-007.
4. **Stills.** Rerun the input still test with `TEST_RUNNER_VC_WRITE_STILLS` exported to
   `docs/apps/harmonic-archipelago/stills-input/<runtime>` on sim-27.2 and sim-26.5 (outside run-check); compare
   with `scripts/compare_stills.py`.
5. **Closing checks.** ci-local on the touched packages, the reference regression in two chunks (a shared
   VisualCore file changes, rule 13), docs, API baseline, Prism's package manifest and script tests (run alone).
   The app-level iOS 26 runs come at X-R03-G04.
