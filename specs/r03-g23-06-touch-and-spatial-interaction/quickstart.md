# Quickstart: R03-G23-06

`<export>`: a `git archive HEAD` copy outside the Documents folder. `<clone>`: an APFS clone of the working tree outside
the Documents folder. `<base>`: the commit before the first change of this gate. `<scratch>`: a folder outside the
repository. All commands run from the repository root. For this plan only the models were run, and stubs in a scratch
copy.

## Models (predictions)

```bash
python3 -B .autonomy/private/lead-scripts/g2306/agbound.py
python3 -B .autonomy/private/lead-scripts/g2306/run_bound.py 4 0 50 1 start 36,16,0
python3 -B .autonomy/private/lead-scripts/g2306/run_trace.py 2 start 36,16,0
python3 -B .autonomy/private/lead-scripts/g2306/run_frames.py
python3 -B .autonomy/private/lead-scripts/g2306/run_arrows.py
```

Without `-I`, because that option hides the neighbouring files. They need `cc`. `bash …/all.sh` repeats every case in 16
chunks with four processes; a chunk took 100 … 280 s on a busy machine. A gap is written "after a step, after a cut, 1
when a step may bring a new light, else 0".

## Shared part (the VisualCore window)

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter 'SphereViewTests|SphereFram|CarrySessionTests'
timeout 540 swift test --package-path Packages/VisualCore --filter BlendPacerTests
python3 scripts/check_public_api.py --update && python3 scripts/check_public_api.py
```

Then `reference-1` and `reference-2-x` of [plan.md](plan.md), then the push.

## Host

```bash
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeHighlightTwinTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodePickingTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeInteractionTests
timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodePacingTests
```

A filter that matches nothing ends with exit 0. A run counts only when its log shows more than 0 tests.

## Simulator (iOS 27.2, one build)

1. Commit, then export: `git archive HEAD` into `<export>`.
2. Clone the built `External/projectm-ios/Build/ANGLEFrameworks` into the export.
3. `sim-build-27` of [plan.md](plan.md) §Run-checks.
4. In this order, one after the other: `sim-27-base`, `sim-27-lit`, `sim-27-pacing`, `sim-27-look`, `sim-27`.
5. Only for `sim-27-look`: set `TEST_RUNNER_VC_WRITE_LOOK` in the shell to `<scratch>`. Somebody who does not know the
   selection writes down for each of the six pictures of ag-088 which light is lit. The key is read afterwards. After a
   wrong answer step 6 waits.
6. Only for `sim-27`: set `TEST_RUNNER_VC_WRITE_STILLS` in the shell to the export's still folder. In any other row it
   would let the older still suites write there too.
7. Look at the nine stills, copy them to `docs/apps/aurora-geode/stills-input/ios27/`, write `SHA256SUMS`.
8. `stills-copy-equal`.

Stills: 256 × 256, gain 1.0, level camera, the level's start, at rest, free light with the lowest number: `…-aim` with
"aim" selected, `…-move` with "move" selected, `…-preview` with the first step of the stored solution previewed.

## By hand (optional, simulator)

There is no screen for this game before R03-G23-10. The stills and the hosted rows in the test are what can be looked at
in this gate.

## Measured values (fill in at implement)

| Value | Predicted | Measured |
|---|---|---|
| flashes in each of the six cases, with and without Reduce Motion | at most 2 | RECORD |
| flashes of case 2 with gaps of 30 and 12 (record only) | 3 | RECORD |
| largest region change of the set | 0.385 | RECORD |
| uniform vectors of classes 9 and 10 | at most 26 | RECORD |
| halo: least contrast, least pixels, all lights of the four levels | 4.48, 68 | RECORD |
| blind look at ag-088, six pictures | the lit light is named | RECORD |
| accessibility frames under 44 points or outside | 0 | RECORD |
| overlapping "move" frames of two lights | recorded only | RECORD |
| largest angle between arrow and picture | 35.7 degrees | RECORD |
| height of the two rows at 390, 375 and 320 points | not predicted | RECORD |
| interaction digest | — | RECORD |
| new public declarations of VisualCore | about 20 | RECORD |
| time of CI group h | 331 … 371 s | RECORD |
