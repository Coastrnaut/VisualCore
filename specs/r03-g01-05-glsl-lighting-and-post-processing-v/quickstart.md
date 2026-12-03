# Quickstart: R03-G01-05 validation

1. Host:

   ```bash
   python3 scripts/migration_ledger.py run-check --gate R03-G01-05 --name host-look -- swift test \
     --package-path Packages/ExperiencesRound03 --filter HarmonicHelixLookTests
   ```

   Expected: all tests pass, printing `PROBE look-digest <hex>` (pinned) and the governor traces.
2. Simulators: the look tests plus the experience tests (parity, lit stills, flashing, fallback, leaks).

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
     --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
     --only-testing HarmonicHelixLookTests HarmonicHelixExperienceTests
   ```

   Run it as `--name look-27`, then again with `sim-26.5` as `--name look-26`. Expected:
   - the look digest equals the host's;
   - parity is within 2/255 on every class grid;
   - five `PROBE lit-still` lines meet the luminance, hue, glow-band and background bounds;
   - `PROBE flashes` reports at most 3 per region.
3. Stills: rerun step 2 with `TEST_RUNNER_VC_WRITE_STILLS=$PWD/docs/apps/harmonic-helix/stills-lit/<runtime>`.
   Compare the two runtimes' PNGs: each pixel may differ by at most 2/255. Commit the PNGs with their SHA-256.
4. CI locally: `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`.
5. Closing checks: the reference regression (two chunks), the docs check and the script tests (run alone).
