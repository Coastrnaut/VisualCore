# Quickstart: R03-G20-04

From the repository root. Checks run only through `python3 scripts/migration_ledger.py run-check --gate R03-G20-04
--name <name> -- <argv>` with the argvs of plan.md §Run-checks; the lines below are their plain forms.

## Models

```bash
python3 -I .autonomy/private/lead-scripts/g2004/run_all.py   # digest 60725005…
python3 -I .autonomy/private/lead-scripts/g2004/derive.py    # derived digest 32a7a4cd…
python3 -I -B .autonomy/private/lead-scripts/g2004/probe.py | shasum -a 256   # fb8edeec…, the 343 probe lines
```

## Adopted builders (start of implement)

```bash
git grep -n -E 'func beads\(|enum SpokeLayout' -- Packages/VisualCore/Sources   # both printed: lifted in f622e65c3
git log --oneline -1 0579eafa2                                                 # Pendulum Timeglass forwards
```

## Host

```bash
swift test --package-path Packages/VisualCore --filter 'MeshBeadsTests|SpokeLayoutTests|MeshDialMarkTests'
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneProbeTests
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests \
  --skip TimeLockLabyrinthPinSetTests                                                               # RECORD runs
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests
```

The probe log against the model: contracts/scene.md §5, "Comparison".

## Simulator (iOS 27.2, from an export outside ~/Documents)

`<export>` is a relative path from the repository root (plan §Simulator route). Commit first.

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

## CI mirrors

```bash
swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass|TimeLockLabyrinth'     # group e
swift test --package-path Packages/ExperiencesRound03 \
  --filter 'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver'
```

## Measured

2026-12-26 (research §Measurements): `host-scene` 36 tests in 2 suites, `host-scene-r2` 37 in 3, `probe-r2` 343 lines
equal to the model, `sim-27` 37 and 3 tests, five stills with coverage 1.0 and stray 0.0. The mirrors
take 291 s (group e) and 315 s (group c), `type-check-scan-r2` finds nothing slow, `compile-time` prints 18.652 ms.

## Close

`docs`, `script-tests-a/b/c` alone (`--timeout 900`), `ci-read` (deferrable), converge until nothing is appended,
`catalog` last, seal and record; README row and `docs/automatedtesting.md` with the record.
