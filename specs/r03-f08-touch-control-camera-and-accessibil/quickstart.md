# Quickstart: R03-F08 validation

Record evidence with `python3 scripts/migration_ledger.py run-check --gate R03-F08 --name <check> -- <command>`.

1. **Host tests.**

   ```bash
   swift test --package-path Packages/VisualCore --filter "VisualCoreScenesTests|VisualCoreParametersTests|VisualCoreExperienceTests"
   ```

   Expected results:

   - **Camera:** over 1,000 gesture outcomes the camera stays inside its limits. A double tap restores the authored
     view. A reset takes 0 s under Reduce Motion.
   - **Controls:** 6 described objects give 6 actions. Coverage reports 1 undescribed object and 1 orphan.
   - **Elements:** the 6 elements come in declared order. Frames match the projected boxes within 0.5 pt. 1 object is
     hidden.
   - **Dial:** a 12-step dial reaches all 12 values. Every step can be undone. The ends clamp.
   - **Surface clue CPU twin:** coverage matches `ClueReference` at the cell points.
   - **HUD scale:** 1.0 at the default, never decreasing, capped. Touch targets are at least 44 pt.
   - **Refusals:** at least 8, each with its `r3-f08.*` code.

2. **Simulators.** Repeat the command with `sim-26.5`.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing VisualCoreUITests/SceneAccessibilityTests --only-testing VisualCoreRenderingTests/SurfaceClueParityTests
   ```

   Expected results:

   - **Accessibility elements:** labels, values, traits and custom actions read back for 6 of 6 objects.
   - **Clue faces:** the 4 faces differ by at least 10% of their pixels.
   - **GPU against CPU:** the GPU result matches the CPU twin within 2/255 at 64 or more points.

3. **API and regression.**

   - Run `check_public_api.py` after `--update`, and `check_documented_api.py`.
   - Run the full rendering suite on both runtimes and the full host suite.
   - Run the reference regression in its two chunks.
   - Run the script tests on their own.
   - Run `validate_autocreator.py`.
