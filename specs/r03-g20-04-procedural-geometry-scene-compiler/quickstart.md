# Quickstart: R03-G20-04

From the repository root. Checks run only through `python3 scripts/migration_ledger.py run-check --gate R03-G20-04
--name <name> -- <argv>` with the argvs of plan.md §Run-checks; the lines below are their plain forms.

## Models

```bash
python3 -I specs/r03-g20-04-procedural-geometry-scene-compiler/model/run_all.py   # digest 60725005…
python3 -I specs/r03-g20-04-procedural-geometry-scene-compiler/model/derive.py    # derived digest 32a7a4cd…
```

## Branch decision (start of implement)

```bash
git grep -n -E 'func (echoStack|beads)\(' -- Packages/VisualCore/Sources   # nothing printed: branch A
python3 scripts/migration_ledger.py status                                    # R03-G21-04's state
```

## Host

```bash
swift test --package-path Packages/VisualCore --filter 'MeshEchoStackTests|MeshDialMarkTests'      # branch A
swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassSceneTests          # branch A
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneProbeTests
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests \
  --skip TimeLockLabyrinthPinSetTests                                                               # RECORD runs
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests
```

## Simulators (from an export outside ~/Documents)

```bash
X=<session scratchpad>
git archive HEAD | tar -x -C "$X/r03g2004-export"
ditto External/projectm-ios/Build/ANGLEFrameworks "$X/r03g2004-export/External/projectm-ios/Build/ANGLEFrameworks"
# run-check argv, the export's script by a relative path from the repository root:
python3 <export>/scripts/xcodebuild_package.py \
  --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
  --only-testing TimeLockLabyrinthSceneTests TimeLockLabyrinthExperienceTests --result-name r03g2004-sim-27
export TEST_RUNNER_VC_WRITE_STILLS="$X/r03g2004-export/docs/apps/time-lock-labyrinth/stills/ios27"   # stills-27
mkdir -p docs/apps/time-lock-labyrinth/stills/ios27
cp "$TEST_RUNNER_VC_WRITE_STILLS"/tl-0*.png docs/apps/time-lock-labyrinth/stills/ios27/
(cd docs/apps/time-lock-labyrinth/stills/ios27 && shasum -a 256 tl-0*.png > SHA256SUMS)
python3 scripts/compare_stills.py --dir docs/apps/time-lock-labyrinth/stills
```

Runtimes one after the other (`sim-27`, then `sim-26`); `VC_RUN_AUDITS` unset. `reference-2` from an APFS clone
(`cp -cR` of the committed tree into `$X/r03g2004-clone`), its `scripts/release_check.py` by a relative path.

## CI mirrors

```bash
swift test --package-path Packages/ExperiencesRound03 --filter 'PendulumTimeglass|TimeLockLabyrinth'     # group e
swift test --package-path Packages/ExperiencesRound03 \
  --filter 'PhasePrism|StandingWaveGarden|SinewaveSculptor|NeonMosaicRoute|WavefrontWeaver|PhaseGarden|MoireObservatory'
```

## Close

`docs`, `script-tests-a/b/c` alone (`--timeout 900`), `ci-read` (deferrable), converge until nothing is appended,
`catalog` last, seal and record; README row and `docs/automatedtesting.md` with the record.
