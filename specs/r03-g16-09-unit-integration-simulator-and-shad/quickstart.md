# Quickstart: R03-G16-09

Date: 2026-12-27. `<export>` is a `git archive` copy of HEAD outside the documents folder, with the ANGLE frameworks put
in. `P` = `Packages/ExperiencesRound03`. Run from the repository root.

1. **Host.** `swift test --package-path P --filter 'ColorVaults(Regression|Golden)Tests'`. Expect 19 tests in 2 suites:
   100 levels without a failure, 751 turns, ten alterations with exactly the parts of
   [data-model.md](data-model.md) section 3.
2. **See it fail.** Give the budget row a budget of 5 in place of 4: the test must fail, because cv-037 is then still
   playable. Put it back.
3. **Write the baselines, on purpose only.** In the shell, export `TEST_RUNNER_VC_WRITE_GOLDENS=1` and
   `TEST_RUNNER_VC_WRITE_STILLS=<export>/docs/apps/color-vaults/stills-golden/ios27`, then run the golden and the
   session suite from `<export>`. The golden suite fails on purpose after writing. Unset both. Older suites read the
   still switch too.
4. **Copy back**: the two files of `ExperienceTests/Fixtures`, 22 PNG files, and the 15 values of the
   `PROBE shader-digest` lines into `pins`. Write `SHA256SUMS` in the still folder. Look at all 22 pictures. Commit.
5. **Check.** Make a fresh export of that commit, remove its still folder, build once, and run golden and parity,
   session, memory and all suites with the pin switch unset (the argvs are in [plan.md](plan.md)). The still switch is
   set for golden and parity only and unset before the next run.
6. **Command.** `python3 scripts/color_vaults_regression.py --dry-run` prints five parts;
   `python3 scripts/color_vaults_regression.py --only host` ends with `color-vaults-regression: PASS`.
   `--only package` is refused until R03-G16-10.
7. **Later.** iOS 26.5 at X-R03-G16. Frame time and memory on devices wait for ImplementationLock-100 and
   `python3 scripts/migration_ledger.py guard-device`.
