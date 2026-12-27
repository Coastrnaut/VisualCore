# Quickstart: R03-G22-06

`<export>`: a `git archive HEAD` copy outside the Documents folder. `<base>`: the commit before the first change of this
gate. `<scratch>`: a folder outside the repository. All commands run from the repository root. None was run for this
plan except the models.

## Models (predictions)

```bash
python3 -B .autonomy/private/lead-scripts/g2206/pacing_model.py 2
python3 -B .autonomy/private/lead-scripts/g2206/orders_model.py cases
python3 -B .autonomy/private/lead-scripts/g2206/frames_model.py
python3 -B .autonomy/private/lead-scripts/g2206/highlight_model.py
python3 -B .autonomy/private/lead-scripts/g2206/input_model.py
python3 -B .autonomy/private/lead-scripts/g2206/picture_model.py <scratch> mo-082 2 1 256 256
```

`base.py` lies beside them and reads the model of R03-G22-05 in `.autonomy/private/lead-scripts/g2205`. Without `-I`,
because that option hides `base.py`. `pacing_model.py 2` took 346 seconds with two processes on 2026-12-27.
`orders_model.py 4 1` is the search behind the three cases; it took about ten minutes, and its output lies beside it as
`orders_output.txt`.

## Host

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySkyTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryHighlightTwinTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryInteractionTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryPacingTests
```

A filter that matches nothing ends with exit 0. A run counts only when its log shows more than 0 tests.

## Simulator (iOS 27.2, one build)

1. Commit, then export: `git archive HEAD` into `<export>` (own folder `vc-export-g2206`).
2. Clone the built `External/projectm-ios/Build/ANGLEFrameworks` into the export.
3. `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action build-for-testing`
4. The rows of [plan.md](plan.md) §Run-checks in this order, one after the other: `sim-27-base`, `sim-27-lit`,
   `sim-27-pacing`, `sim-27-look`, `sim-27`.
5. Only for `sim-27-look`: remove `<scratch>/look` and set `TEST_RUNNER_VC_WRITE_LOOK` in the shell to it. It gets all
   eight dials in both sizes, each named by the first eight hex digits of its own SHA-256, and the key in a folder of
   its own, which is moved away unread. The first two names of each size are copied into a folder that holds nothing
   else. The look is a task of its own: somebody who has seen neither tasks, test, log nor key is shown these four
   pictures only, is told how the eight dials are named, and is not told that the mark is a light. For each picture this
   person writes down which dial is selected, how sure, by what, and how many stars can be told apart. The key is read
   afterwards. After a wrong or unsure answer step 6 waits: the selection shape of R03-G22-07 is brought forward (spec
   SC-007).
6. Only for `sim-27`: remove the export's folder `docs/apps/moire-observatory/stills-input/ios27`, make it empty and set
   `TEST_RUNNER_VC_WRITE_STILLS` in the shell to it. In any other row it would let the older still suites write there
   too.
7. Look at the nine stills, copy them to `docs/apps/moire-observatory/stills-input/ios27/`, write `SHA256SUMS`.
8. `stills-copy-equal`.

Stills: 256 × 256, gain 1.0, authored view, the level's start, at rest. `mo-001-turn`, `mo-001-shift` and
`mo-001-preview` show the turn dial of layer 0, its shift dial, and the turn dial previewed four places on; the same for
mo-041 and mo-081.

## By hand (optional, simulator)

There is no screen for this game before R03-G22-10. The stills and the hosted rows in the test are what can be looked at
in this gate.

## Measured values (fill in at implement)

| Value | Predicted | Measured |
|---|---|---|
| flashes, mo-001 layer 0 between 5 and 4, with and without Reduce Motion | at most 2 | RECORD |
| flashes, mo-001 seeded walk with selections | at most 2 | RECORD |
| flashes, mo-016 layer 0 between 4 and 0 | at most 2 | RECORD |
| flashes, mo-082 selection between two dials | at most 2 | RECORD |
| flashes, mo-001 ↔ mo-021 | at most 2 | RECORD |
| flashes (swings), mo-015 edit, then restart and undo | at most 2 (5) | RECORD |
| flashes (swings), mo-026 edit, then restart and undo | at most 2 (5) | RECORD |
| flashes (swings), mo-015 edit, light and restart mixed | at most 2 (4) | RECORD |
| largest region change of the set | 0.21 | RECORD |
| uniform vectors of program 10 | 15 | RECORD |
| rise of the lit dial, least, normal and Increase Contrast | 0.134, 0.102 | RECORD |
| lit dial over the lightest unlit one, least; at least 0.04 | 0.078, 0.054 | RECORD |
| raised : low sector, least | 2.30 | RECORD |
| blind look at mo-082, both sizes | the lit dial is named | RECORD |
| overlapping dial frames, 390 × 844, 844 × 390, 1,024 × 768 | 65, 516, 0 (ring boxes) | 341, 656, 300 (world boxes) |
| height of the two rows at 390, 375 and 320 points | not predicted | RECORD |
| pickables at rest and during a blend, most in the curriculum | at most 47 and 66 | RECORD |
| rebuild time on the host, seeded walk | not predicted | RECORD |
| interaction digest | — | RECORD |
| CPU time of the three new host suites | limit 60 s | RECORD |
| time of CI group i, Moire Observatory alone | 250 … 280 s | RECORD |
| time of CI group g, Phase Garden alone | 220 … 250 s | RECORD |
