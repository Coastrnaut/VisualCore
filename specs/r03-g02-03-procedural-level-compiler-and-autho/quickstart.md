# Quickstart: R03-G02-03 validation

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-G02-03 --name <check> -- <command>`.

1. **Host tests.**

   ```bash
   swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkCoreTests
   ```

   Expected: each band's compile equals the stored resource byte for byte; 100 levels, 20 per band; every witness
   verifies within its budget; every level minimal-unique by the solver's count, and by brute force and `certify` on
   the 24 small levels; 0 duplicates; authored levels first in each band; no idea before its introduction; band
   medians rise; ≥ 6 refusals with `r3-g02.curriculum`; one exhausted band reported; the digest pinned; compile time
   printed as `PROBE curriculum-compile-seconds <s>`.

2. **Regenerate the resource** (lead only, after a deliberate manifest change):

   ```bash
   VC_WRITE_CURRICULUM=Packages/ExperiencesRound03/RippleClockwork/Core/Resources/RippleClockworkCurriculum.json swift test --package-path Packages/ExperiencesRound03 --filter RippleClockworkCurriculumTests
   ```

3. **Simulators.** The same tests on `sim-27.2` and `sim-26.5`; the loaded resource's digest equals the pinned value.

   ```bash
   python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing RippleClockworkCoreTests
   ```

4. **Regression.** The CI command, the reference regression in two chunks, the script tests alone, the docs check.
