# Quickstart: R03-G19-06

`<export>`: a `git archive HEAD` copy outside the Documents folder. `<base>`: the commit before the first change of this
gate. All commands run from the repository root. None was run for this plan except the model.

**Corrected at checklist, 2026-12-27**: F1 (L5 named), F14 (byte equality first), F18 (test counts), F20 (gain 0.2).
**At tasks, 2026-12-27**: K1 (what the host tests need), K4 (stills switch), K5 (order), K6 (build of the strip).

## Model (predictions)

```bash
python3 -I -B .autonomy/private/lead-scripts/g1906/flash_search.py
python3 -I -B .autonomy/private/lead-scripts/g1906/pacer_series.py 10
python3 -I -B .autonomy/private/lead-scripts/g1906/pacer_worst.py 10
python3 -I -B .autonomy/private/lead-scripts/g1906/pacer_reset.py 10
```

On 2026-12-27 they took 401, 96, 84 and 109 seconds. The last number is the count of processes.

## Host

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter 'TickPacerTests|TickScrubTests'
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassHighlightTwinTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassInteractionTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassPacingTests
```

`TickPacerTests` and `PendulumTimeglassPacingTests` need `DrawnStatePacer` from R03-G18-06.
`PendulumTimeglassInteractionTests` needs L3, L4 and L5 of R03-G17-06 (in HEAD, `40a437737`), `TickScrub` of this gate
and `SceneAnnouncements.finished` of R03-G18-06. Only `PendulumTimeglassHighlightTwinTests` needs none of them.

A filter that matches nothing ends with exit 0. A run counts only when its log shows more than 0 tests.

## Simulator (iOS 27.2, one build)

1. Commit, then export: `git archive HEAD` into `<export>` (own folder `vc-export-g1906`).
2. Clone the built `External/projectm-ios/Build/ANGLEFrameworks` into the export.
3. `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`
4. With `TEST_RUNNER_VC_WRITE_STILLS` **unset**, the rows of [plan.md](plan.md) §Run-checks one after the other:
   `sim-27-base` first (it compares the bytes of the five recorded stills), then `sim-27-lit`, then `sim-27-pacing`. The
   lit suite would write its own stills into the folder of the switch.
5. Set the switch to the absolute path of the export's `stills-input/ios27` folder, run `sim-27`, clear the switch. Then
   `sim-27-strip`.
6. Look at the nine stills, copy them to `docs/apps/pendulum-timeglass/stills-input/ios27/`, write `SHA256SUMS`.
7. `stills-copy-equal`.

The strip's own tests run in `VisualCoreRendering-Package` (row `sim-27-strip`). No host row compiles VisualCoreUI, so
that package is built once for iOS in the VisualCore window, before the shared commit is pushed (row
`sim-build-27-ui`).

## By hand (optional, simulator)

There is no screen for this game before R03-G19-10. The nine stills and the hosted strip in the test are what can be
looked at in this gate.

## Measured values (fill in at implement)

| Value | Predicted | Measured |
|---|---|---|
| flashes, pt-033 target 2 ↔ 3, rest 6 | 1 | RECORD |
| flashes, pt-013 start 1 ↔ 2, rest 6 | 2 | RECORD |
| flashes, pt-032 target 1 ↔ 2, rest 6 | 1 | RECORD |
| flashes, pt-053 edits | 3 | RECORD |
| flashes, pt-013 edits | at most 3 | RECORD |
| largest region change of the set | 0.175 | RECORD |
| uniform vectors of programs 8 and 9 | 22, 19 | RECORD |
| luminance gain at 0.2 and at `contrastGain`, least of all parts | 0.055, and more | RECORD |
| widths of the strip at L 8 on 390 points | 352 | RECORD |
| pickables, largest level | at most 77 | RECORD |
| interaction digest | — | RECORD |
| time of CI group e | 354 … 384 s | RECORD |
