# Quickstart: R03-G02-06 validation

1. **Shared kit (host).**

   ```bash
   python3 scripts/migration_ledger.py run-check --gate R03-G02-06 --name host-kit -- swift test \
     --package-path Packages/VisualCore --filter "SteppedControlsTests|SphereFramingTests"
   ```

   Expected: rounding, clamping, fallback, twist sense and framing cases pass; `check_public_api.py` and
   `check_documented_api.py` pass after the baseline update.
2. **Ripple and Helix (host).**

   ```bash
   python3 scripts/migration_ledger.py run-check --gate R03-G02-06 --name host-interaction -- swift test \
     --package-path Packages/ExperiencesRound03 \
     --filter "RippleClockworkInteractionTests|RippleClockworkLookTests|HarmonicHelixInteractionTests"
   ```

   Expected: 12 touch, 16 keyboard and 16 accessibility transcripts with equal action lists and fingerprints; 192
   pick points at 100 %; camera limits held; 9 refusals keep the fingerprint; `PROBE interaction-digest <hex>`
   pinned; Ripple look digest unchanged; Helix interaction digest unchanged.
3. **Simulators** (`sim-27.2` as `--name interaction-27`, then `sim-26.5` as `--name interaction-26`):

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing RippleClockworkSceneTests/RippleClockworkInteractionTests RippleClockworkExperienceTests \
     HarmonicHelixExperienceTests
   ```

   and the bridge tests in `Packages/VisualCoreRendering` (`VisualCoreUITests/SceneInputBridgeTests`). Expected:
   digest equal to the host's; highlight parity within 2/255; `PROBE input-view` lists 13 key commands and the gear
   elements; the stills meet SC-007; Helix stills unchanged.
4. **Stills.** Rerun the still test with `TEST_RUNNER_VC_WRITE_STILLS` exported to
   `docs/apps/ripple-clockwork/stills-input/<runtime>`; compare with `scripts/compare_stills.py` (2/255).
5. **Closing checks.** ci-local on the three packages, the reference regression (two chunks), docs, API baseline and
   script tests (run alone).
