# Quickstart: R03-G23-06

**Corrected at analyze, 2026-12-27**: A7, A9, A12, A15; the list stands at the end of [plan.md](plan.md).

`<export>`: a `git archive HEAD` copy outside the Documents folder. `<clone>`: an APFS clone of the working tree outside
the Documents folder. `<base>`: the commit before the first change of this gate. `<scratch>`: a folder outside the
repository. All commands run from the repository root. For this plan only the models were run, and stubs in a scratch
copy.

## Models (predictions)

```bash
python3 -B .autonomy/private/lead-scripts/g2306/agbound.py
python3 -B .autonomy/private/lead-scripts/g2306/run_bound.py 4 0 100 1 start 36,16,0
python3 -B .autonomy/private/lead-scripts/g2306/run_trace.py 2 start 36,16,0
python3 -B .autonomy/private/lead-scripts/g2306/near_model.py
python3 -B .autonomy/private/lead-scripts/g2306/run_frames.py
python3 -B .autonomy/private/lead-scripts/g2306/run_arrows.py
```

`run_bound.py` ends with exit 1 above 5 swings (`most=<n>` sets another limit), `run_frames.py` for a frame under 44
points or outside the window, `run_arrows.py` above 40 degrees, `near_model.py` when a figure of research D2 does not
come out. Without `-I`, because that option hides the neighbouring files. They need `cc`. `bash …/all.sh` repeats every
case in 16
chunks with four processes; a chunk took 100 … 280 s on a busy machine. A gap is written "after a step, after a cut, 1
when a step may bring a new light, else 0".

## Shared part (the VisualCore window)

```bash
timeout 540 swift test --package-path Packages/VisualCore --filter 'SphereViewTests|SphereFram|CarrySessionTests|TwistSessionReframe'
timeout 540 swift test --package-path Packages/VisualCore --filter BlendPacerTests
python3 scripts/check_public_api.py --update && python3 scripts/check_public_api.py
```

Then `reference-1`, `clone-equal-vc` and `reference-2-x` of [plan.md](plan.md), then the push.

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
5. Only for `sim-27-look`: remove `<scratch>/look` and set `TEST_RUNNER_VC_WRITE_LOOK` in the shell to it. The row
   writes `look-1.png` … `look-6.png` and, in a folder of its own, the key, which is moved away unread and is not
   printed in the log. Each size is ordered by the SHA-256 of the files' bytes, so neither the committed test nor its
   author tells which light comes when. The look is a step and a task of its own, with the order of SC-007: somebody who
   has seen neither
   tasks, test, log nor key writes down for each picture which light is selected, how sure, and by what. The key is read
   afterwards. After a wrong or unsure answer step 6 waits.
6. Only for `sim-27`: remove the export's folder `docs/apps/aurora-geode/stills-input/ios27`, make it empty and set
   `TEST_RUNNER_VC_WRITE_STILLS` in the shell to it. In any other row it would let the older still suites write there
   too.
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
| largest region change of the set, cases 1 … 5 | 0.31 | RECORD |
| flashes of case 2 at 1.2 radii and pitch 0.6, cuts only | at most 2 | RECORD |
| uniform vectors of programs 10 and 11 | at most 26 and 16 | RECORD |
| halo: least contrast, least pixels, all lights of the four levels | 4.48, 68 | RECORD |
| blind look at ag-088, six pictures | the lit light is named | RECORD |
| accessibility frames under 44 points or outside | 0 | RECORD |
| overlapping "move" frames of two lights | recorded only | RECORD |
| largest angle between arrow and picture | 35.7 degrees | RECORD |
| height of the two rows at 390, 375 and 320 points | not predicted | RECORD |
| interaction digest | — | RECORD |
| new public declarations of VisualCore | about 14 | RECORD |
| CPU time of the four new host suites | limit 60 s | RECORD |
| time of CI group h | 331 … 371 s | RECORD |
