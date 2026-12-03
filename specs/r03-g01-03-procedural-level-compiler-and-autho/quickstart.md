# Quickstart: R03-G01-03 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G01-03 --name <check> -- <command>`.

1. **Host tests.**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixCoreTests
   ```

   Expected: the full compile equals the stored resource byte for byte; 100 levels, 20 per band; every witness
   verifies within its budget; every level minimal-unique (brute force where ≤ 65,536 settings); 0 duplicates;
   authored levels first in each band; no idea before its introduction; band medians rise; ≥ 6 refusals with
   `r3-g01.curriculum`; one exhausted band reported; the digest pinned; the compile time printed as
   `PROBE curriculum-compile-seconds <s>`.

2. **Regenerate the resource** (lead only, after a deliberate manifest change):

   ```bash
   VC_WRITE_CURRICULUM=Packages/ExperiencesRound03/HarmonicHelix/Core/Resources/HarmonicHelixCurriculum.json swift test --package-path Packages/ExperiencesRound03 --filter HarmonicHelixCurriculumTests
   ```

3. **Simulators.** The same tests on `sim-27.2` and `sim-26.5`; the loaded resource's digest equals the pinned value.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03 --destination sim-27.2 --action test --only-testing HarmonicHelixCoreTests
   ```

4. **Regression.** The CI command, the reference regression in two chunks, the script tests alone, the docs check.
