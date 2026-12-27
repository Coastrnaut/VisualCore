# Quickstart: R03-G24-04 — Snowflake Foundry scene

Commands from the repository root. `<export>` is the relative path of a `git archive HEAD` export kept outside the
documents folder, `<clone>` that of a full clone with the reference build, `<scratch>` a scratch folder.

## The model

The Python model (`rules.py`, `scene.py`, `counts.py`, `plan_checks.py`, `probe_file.py`, `vis3.py`, `omit.py`,
`studs.py`) lies in `.autonomy/private/lead-scripts/g2404`. It reads only the stored curriculum and writes beside
itself.

```bash
python3 .autonomy/private/lead-scripts/g2404/probe_file.py    # writes probe.txt, 334 lines
shasum -a 256 .autonomy/private/lead-scripts/g2404/probe.txt  # bb1f7ecf…
```

## Host

```bash
swift test --package-path Packages/VisualCore \
  --filter 'HexSymmetryTests|CurriculumBandAssemblyTests|CurriculumLiftTests|HexLayoutTests|ProjectedCoverageTests'
swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneTests
swift test --package-path Packages/ExperiencesRound03 --filter SnowflakeFoundrySceneProbeTests
```

Expected: 22 new tests among the five suites of the lift; 44 tests in the scene target (40 scene, 3 probe, 1 pin set).
Compare the probe with the model in a shell step:
`grep '^PROBE ' <log> | grep -v 'compile-ms\|scene-digest' | diff - .autonomy/private/lead-scripts/g2404/probe.txt`
prints nothing.

A new pin: run `host-scene` and `host-scene-a2`, copy the five digests only when both logs agree, then run
`host-scene-r2` and `pin-set`.

## Simulator (iOS 27.2) and stills

```bash
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing
python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 \
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action test \
  --only-testing SnowflakeFoundrySceneTests SnowflakeFoundryExperienceTests --result-name r03g2404-sim-27
```

`TEST_RUNNER_VC_WRITE_STILLS` is unset for `sim-27` and exported in the shell for `stills-27`; it never stands in an
argv. Then copy the five PNGs to `docs/apps/snowflake-foundry/stills/ios27`, write `SHA256SUMS`, compare, and look at
each picture: hexagonal mould with north up, plinths under the spires, six dials with one to six tall tiles, a closed
frame. Copy the stills out before the export is refreshed. Every rerun takes a new `--result-name`.

## Using the scene

```swift
let cache = SnowflakeFoundrySceneCache(level: level)
let last = try cache.snapshot(rule: rule, tick: level.ticks, tier: 0)
let camera = SnowflakeFoundrySceneCompiler.camera(last, aspect: 390.0 / 844.0)
let dial = SnowflakeFoundrySceneCompiler.dialPoint(level, 2)
```

## When something differs

| Sign | Look at |
|---|---|
| all scenes of a row differ by a constant | the piece line of that row in the probe |
| only scenes with many ticks differ | ages: `frozenAt` must restart after a thaw |
| records agree, counts differ | detail row, or a merged shape missing |
| host and iOS digests differ | the build configuration first: mesh digests hold in debug only |
| a game's catalog digest moved | the lift; stop, and compare the band's rejection counts |
