# Quickstart: R03-F06 validation

Prerequisites: Xcode 27.2, simulator runtimes iOS 27.2 and 26.5. Evidence is recorded with
`python3 scripts/migration_ledger.py run-check --gate R03-F06 --name <check> -- <command>`.

1. **Host picking and planning:**

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests
   ```

   Expected, as `ScenePickerTests` and `BatchPlannerTests` passing:
   - Each family's ≥ 64 pick points equal the brute-force reference.
   - Each of the 8 shapes passes its own test.
   - The 8 tie cases and the fallback cases pass.
   - 32,773 instances plan into 3 draws.
   - The translucent order equals the independent sort.
   - The 4 scenes plan on 4 tiers and the 4 enlarged scenes are refused.
   - At least 8 refusals.
   - The Swift budget table equals `docs/architecture/family-budgets-round3.json` and the share rule.

2. **Family frames** on both runtimes:

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --only-testing VisualCoreRenderingTests/FamilyBatchFrameTests
   ```

   Repeat with `sim-26.5`. Expected: 4 frames per runtime, each covering at least 5% of the pixels and showing the near
   colour at the overlap pixel, with 4 `PROBE` lines per runtime in the log.

3. **API:**

   ```bash
   python3 scripts/check_public_api.py
   ```

   Run it after `--update`. Expected: only added lines and 0 undocumented declarations. Then run
   `python3 scripts/check_documented_api.py --sources Apps/VisualCore`.

4. **Regression:** the full VisualCoreRendering package tests on both runtimes, the full host run, the reference
   regression in two chunks, the script tests run alone, and `validate_autocreator.py`.
