# Quickstart: R03-F07 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-F07 --name <check> -- <command>`.

1. **Host simulation tests.** Expected:
   - **Reference catalog:** the 5 × 4 catalog generates with 20 certified levels, and the digest equals the pinned value
     on 2 runs.
   - **Witnesses:** 20 witnesses decode and re-certify, and 4 corrupted witnesses are refused.
   - **Alterations:** every level is broken by all of its applicable alterations, and one weak level is reported.
   - **Progression:** the reference catalog passes, and 3 altered catalogs are refused.
   - **Variety:** all values are in range, no neighbours share a palette, and each band uses at least 3 palettes.
   - **Refusals:** at least 8, each with its `r3-f07.*` code.

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreSimulationTests
   ```

2. **Witness helper.** Expected: 1 difference is reported for 1 altered file, and nothing is written outside rewrite
   mode.

   ```bash
   swift test --package-path Packages/VisualCore --filter VisualCoreTestSupportTests
   ```

3. **Simulators.** The same pinned digest must pass on iOS 27.2. Repeat with `sim-26.5`.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --only-testing VisualCoreSimulationTests
   ```

4. **API and regression.**
   - `check_public_api.py` after `--update`: only added lines.
   - `check_documented_api.py --sources Apps/VisualCore`.
   - The full host run.
   - The reference regression in two chunks.
   - The script tests, run alone.
   - `validate_autocreator.py`.
