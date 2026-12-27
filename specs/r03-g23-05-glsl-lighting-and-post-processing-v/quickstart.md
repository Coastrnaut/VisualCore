# Quickstart: R03-G23-05 — validate the Aurora Geode look

Run from the repository root. Each step names its run-check row in [plan.md](plan.md) §Run-checks; attested runs go
through `migration_ledger.py run-check`. `<export>` is defined in plan §Simulator route.

## Prerequisites

- Rulings R1 … R6 are written into the spec. Row 4 lists the four adopted shared pieces, row 5 `TickBlend.windowShare`
  in source and API baseline; without it nothing is installed.
- `python3 scripts/verify_environment.py` passes; the iOS 27.2 runtime is installed.
- `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing.

## Steps

1. **Model** (row 2): `python3 -I -B .autonomy/private/lead-scripts/g2305/run_all.py`. Expect `99 checks, 0 missed` and
   three lines that begin with `FINDING`. With the argument `0` it leaves out the ray cast and takes about 20 s.
2. **Look on the host** (rows 8 … 10): 34 tests twice, the same `PROBE ag-look-digest`, then the pin and 1 test. The
   model predicts `605423a7…0ad07d`.
3. **Scene unchanged** (rows 11 … 13): 74 tests of the scene target pass, the five scene digests stand.
4. **Simulator** (rows 21 … 24): build once in the export; push only after it passed. Then look (13 and 5 tests),
   readable (1) and safety (11), without the write switch.
5. **Stills** (rows 25 … 28): set `TEST_RUNNER_VC_WRITE_STILLS` in that shell to the export's
   `docs/apps/aurora-geode/stills-lit/ios27` and run `AuroraGeodeLitStillTests` alone (4 tests). Copy the five PNGs by
   name, write `SHA256SUMS`, compare with limit 0.
6. **Look at the five stills** at full size and at the two unsolved scenes, which the write switch leaves in the export
   as `ag-001-start.png` and `ag-082-start.png`; one sentence each:

   | Still | Must be readable | |---|---| | ag-001 target (quartz) | one ball with one dot; three curtains on W and all
   three signs behind them; the ring | | ag-021 target (obsidian) | two lights with one and two dots; nine lit signs;
   caustic lines under the rays | | ag-041 target (amethyst) | two lights; rays white at the light and coloured at the
   exit | | ag-061 target (quartz) | three lights; fourteen lit signs, also on the short N side | | ag-081 target
   (quartz) | one, two and three dots; thirteen lit signs on a cut crystal | | ag-001 start (not stored) | three dim
   signs without curtains; the frame around one of them, the sign inside it whole | | ag-082 start (not stored) | two
   curtains broken into bars; one dark mark on a reddish plate |

7. **Close**: rows 29 … 39 in order; script tests and the CI mirror each run alone; `catalog` last.

## Expected probe lines

`PROBE ag-look-digest 605423a7…`; `PROBE codes <vertices> 0`; `PROBE curtain-order 35367 0`; `PROBE reversible <pairs>
0`; `PROBE contrast-least matched <tier> 3.24 1289` and `PROBE contrast-least dark <tier> 2.43 343` for tiers 0 … 3;
`PROBE red-share classes 0.68`. On the simulator also `lit-still`, `badge-contrast`, `lit-order`, `glow-band`, `flash`,
`red-share` and `uniform-vectors`. The contrast may differ from the model in the second decimal, since the model leaves
out bevels; a larger difference is explained first.

## Failure hints

- A different look digest: compare `lines()` line by line with the model's `aglook.lines()`; do not pin.
- A dark badge below 2.4 : 1 at a start scene: the frame has not dropped (R1).
- Curtains that shift during a step: the still camera is used instead of the level camera (R3). A picture that shifts
  once and sets `fallbackReason`: the flat drawing has its own camera.
- A curtain brighter from behind: the order is reversed. A curtain that blinks: its lane is missing in the union.
- Three dots counted as one region: the draw has smoothing or the size is not 1,024 px.
- Rows 1 and 28 fail at once: `<base>` is older than the stored flat stills.
- A bed that looks like a dome: the mesh normals are used on its top.

## Device note

No device step. After `ImplementationLock-100` the still and safety suites are reused; D3 stays on iPadOS 26.5.
iOS 26.5 simulator evidence belongs to X-R03-G23.
