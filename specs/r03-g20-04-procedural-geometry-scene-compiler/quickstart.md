# Quickstart: R03-G20-04

From the repository root. Checks run only through `python3 scripts/migration_ledger.py run-check --gate R03-G20-04
--name <name> -- <argv>` with the argvs of plan.md §Run-checks; the lines below are their plain forms.

## Models

```bash
python3 -I .autonomy/private/lead-scripts/g2004/run_all.py   # digest 60725005…
python3 -I .autonomy/private/lead-scripts/g2004/derive.py    # derived digest 32a7a4cd…
```

## Branch decision (start of implement)

```bash
git grep -n -E 'func beads\(' -- Packages/VisualCore/Sources   # nothing printed: branch A
python3 scripts/migration_ledger.py status                                    # R03-G21-04's state
```

## Host

```bash
swift test --package-path Packages/VisualCore --filter 'MeshBeadsTests|MeshDialMarkTests'          # both branches
swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests          # branch A
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneProbeTests
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests \
  --skip TimeLockLabyrinthPinSetTests                                                               # RECORD runs
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests
```

## Simulator (iOS 27.2, from an export outside ~/Documents)

`<export>` and `<clone>` are relative paths from the repository root (plan §Simulator route). Commit first.

```bash
mkdir -p <export> && git archive HEAD | tar -x -C <export>          # into an empty folder
mkdir -p <export>/External/projectm-ios/Build
cp -c -R External/projectm-ios/Build/ANGLEFrameworks <export>/External/projectm-ios/Build/
unset TEST_RUNNER_VC_WRITE_STILLS                                   # sim-27 writes nothing
python3 <export>/scripts/xcodebuild_package.py \
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
  --only-testing TimeLockLabyrinthSceneTests TimeLockLabyrinthExperienceTests --result-name r03g2004-sim-27
mkdir -p <export>/docs/apps/time-lock-labyrinth/stills/ios27 docs/apps/time-lock-labyrinth/stills/ios27
export TEST_RUNNER_VC_WRITE_STILLS="$(cd <export>/docs/apps/time-lock-labyrinth/stills/ios27 && pwd)"   # stills-27
python3 <export>/scripts/xcodebuild_package.py \
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
  --only-testing TimeLockLabyrinthExperienceTests/TimeLockLabyrinthStillTests --result-name r03g2004-stills-27
unset TEST_RUNNER_VC_WRITE_STILLS
cp <export>/docs/apps/time-lock-labyrinth/stills/ios27/tl-0*.png docs/apps/time-lock-labyrinth/stills/ios27/
(cd docs/apps/time-lock-labyrinth/stills/ios27 && shasum -a 256 tl-0*.png > SHA256SUMS)
python3 scripts/compare_stills.py --a docs/apps/time-lock-labyrinth/stills/ios27 \
  --b <export>/docs/apps/time-lock-labyrinth/stills/ios27 --limit 0
```

The five `PROBE still` hashes of both runs equal `SHA256SUMS`. `VC_RUN_AUDITS` stays unset. iOS 26.5 is X-R03-G20's.
`reference-2` (branch A) runs `<clone>/scripts/release_check.py` from an APFS clone (`cp -c -R`) of the committed tree.

## CI mirrors

```bash
swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass|TimeLockLabyrinth'     # group e
swift test --package-path Packages/ExperiencesRound03 \
  --filter 'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PhaseGarden|MoireObservatory'
```

## Close

`docs`, `script-tests-a/b/c` alone (`--timeout 900`), `ci-read` (deferrable), converge until nothing is appended,
`catalog` last, seal and record; README row and `docs/automatedtesting.md` with the record.
