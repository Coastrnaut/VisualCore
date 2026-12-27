# Quickstart: R03-G21-06

`<export>`: a `git archive HEAD` copy outside the Documents folder. `<base>`: the commit before the first change of this
gate. All commands run from the repository root. None was run for this plan except the models.

## Models (predictions)

```bash
python3 -I -B .autonomy/private/lead-scripts/g2106/walks.py start own 10
python3 -I -B .autonomy/private/lead-scripts/g2106/walks.py target own 10
python3 -I -B .autonomy/private/lead-scripts/g2106/series.py 0.8 0 12 10
python3 -I -B .autonomy/private/lead-scripts/g2106/series.py 0.8 12 24 10
python3 -I -B .autonomy/private/lead-scripts/g2106/hl_gains.py
python3 -I -B .autonomy/private/lead-scripts/g2106/petals_all.py
python3 -I -B .autonomy/private/lead-scripts/g2106/ray_model.py
```

The first four took 115, 80, 57 and 66 seconds on 2026-12-27 with 12 to 14 processes; the last number is the count of
processes. `hl_gains.py` took 15 seconds, `petals_all.py` and `ray_model.py` a few seconds each.

## Host

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenHighlightTwinTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenInteractionTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhaseGardenPacingTests
```

The first needs nothing new. The second needs `TickScrub` and `SceneAnnouncements.finished`, the third `TickPacer`; all
three are committed, and so are `TickScrubSession` and `PuzzleTimeStrip` (second lift of R03-G19-06).

A filter that matches nothing ends with exit 0. A run counts only when its log shows more than 0 tests.

## Simulator (iOS 27.2, one build)

1. Commit, then export: `git archive HEAD` into `<export>` (own folder `vc-export-g2106`).
2. Clone the built `External/projectm-ios/Build/ANGLEFrameworks` into the export.
3. `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`
4. The `sim-27-*` rows of [plan.md](plan.md) §Run-checks, one after the other. `sim-27-base` comes first: it compares
   the bytes of the five recorded stills. Then `sim-27-lit`, `sim-27-pacing` and `sim-27`.
5. Only for `sim-27`: set `TEST_RUNNER_VC_WRITE_STILLS` in the shell to the export's still folder.
6. Look at the nine stills, copy them to `docs/apps/phase-garden/stills-input/ios27/`, write `SHA256SUMS`.
7. `stills-copy-equal`.

Stills: slot 1, 3 and 4 and flower 1 on pg-001, pg-041 and pg-081 at the start's first tick; the scrub stills show the
last tick (4, 7, 11).

## By hand (optional, simulator)

There is no screen for this game before R03-G21-10. The nine stills and the hosted rows in the test are what can be
looked at in this gate.

## Measured values (fill in at implement)

| Value | Predicted | Measured |
|---|---|---|
| flashes, pg-019 target 2 ↔ 3, with and without Reduce Motion | at most 3 | RECORD |
| flashes, pg-002 target 3 ↔ 4 | at most 3 | RECORD |
| flashes, pg-002 start 3 ↔ 4 | at most 3 | RECORD |
| flashes, pg-001 edits of slot 0 at tick 3 | at most 3 | RECORD |
| flashes, pg-001 ↔ pg-002 targets at tick 3 | at most 3 | RECORD |
| largest region change of the set | 0.47 | RECORD |
| uniform vectors of programs 10 … 14 | 20, 16, 13, 21, 17 | RECORD |
| luminance gain at 0.2, mean of the whole selection, least of the six selection stills | 0.063 | RECORD |
| luminance gain at 0.8, least of the same | 0.134 | RECORD |
| least badge : sector, top faces, at 0.2 and 0.8 | 1.64, 1.54 | RECORD |
| least mean raised : mean low petal, at 0.2 and 0.8 | 2.33, 2.34 | RECORD |
| height of the three rows at 390 and at 320 points, L 8 | not predicted | RECORD |
| pickables, pg-096 | at most 81 | RECORD |
| interaction digest | — | RECORD |
| time of CI group g | 363 … 393 s | RECORD |
