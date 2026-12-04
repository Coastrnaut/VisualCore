# Quickstart: R03-G03-06 validation

1. **Shared flow (host).**

   ```bash
   python3 scripts/migration_ledger.py run-check --gate R03-G03-06 --name host-flow -- swift test \
     --package-path Packages/VisualCore --filter TwistControlGestureTests
   ```

   Expected: phase, commit, pinch-discard, explain, fixed-control and camera cases pass; `check_public_api.py` and
   `check_documented_api.py` pass after the baseline update.
2. **Prism and Ripple (host).**

   ```bash
   python3 scripts/migration_ledger.py run-check --gate R03-G03-06 --name host-interaction -- swift test \
     --package-path Packages/ExperiencesRound03 \
     --filter "PrismSymphonyInteractionTests|PrismSymphonyLookTests|RippleClockworkInteractionTests"
   ```

   Expected: touch, keyboard and accessibility transcripts with equal action lists and fingerprints; the pick points
   of SC-R03G0306-002 at 100 %; camera limits held; refusals keep the fingerprint; `PROBE interaction-digest <hex>`
   pinned; Prism look digest unchanged at highlight 0; Ripple interaction digest unchanged.
3. **Simulators** (`sim-27.2` as `--name interaction-27`, then `sim-26.5` as `--name interaction-26`):

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing PrismSymphonySceneTests/PrismSymphonyInteractionTests \
     PrismSymphonyExperienceTests/PrismSymphonyInputTests PrismSymphonyExperienceTests/PrismSymphonyLookParityTests \
     RippleClockworkSceneTests/RippleClockworkInteractionTests RippleClockworkExperienceTests/RippleClockworkInputTests
   ```

   Expected: digest equal to the host's; highlight parity within 2/255; `PROBE input-view` lists the key commands
   and the prism and ring elements; the stills meet SC-R03G0306-007.
4. **Stills.** Rerun the input still test with `TEST_RUNNER_VC_WRITE_STILLS` exported to
   `docs/apps/prism-symphony/stills-input/<runtime>` (outside run-check); compare with `scripts/compare_stills.py`.
5. **Closing checks.** ci-local on the touched packages, the reference regression (two chunks), docs, API baseline
   and script tests (run alone).
