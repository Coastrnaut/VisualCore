# Quickstart: R03-G22-05 — validate the Moire Observatory look

Run from the repository root. Each step names its run-check rows in [plan.md](plan.md) §Run-checks; the attested runs go
through `migration_ledger.py run-check`. `<export>` is defined in plan §Simulator route. Values of the model are
predictions until a run confirms them.

## Prerequisites

- `python3 scripts/verify_environment.py` passes; the iOS 27.2 runtime is installed.
- `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing.

## Steps

1. **Model** (row 2). `python3 -I -B .autonomy/private/lead-scripts/g2205/run_all.py .`
   Expect "60 of 60 checks passed", the look digest `4943cfa0…af4427` and prediction digest `1c8d0923…db34dc1d4`, in
   about 130 s. `--quick` leaves out the forbidden points and then prints another prediction digest.
2. **Window share** (row 4). One line: adopt `TickBlend.windowShare` (the plan, R9). None: R03-G20-05 has not
   installed it yet; wait, or plan §Window share branches.
3. **Look on the host** (rows 9, 11, 12). `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   MoireObservatoryLook --skip MoireObservatoryLookPinTests`, twice; then the pin suite (row 13). Expect the eight lines
   of contracts/look.md §Expected probe lines.
4. **Scene unchanged** (rows 15, 16): both exit 0.
5. **Simulator** (rows 23 … 25): build once in the export, then the look and the safety runs, without the write switch.
   Expect 31 parity grids within 2/255, vertices within 0.5 px, at most 20 uniform vectors, at most 3 flashes, 0 leaks.
6. **Stills** (rows 26 … 29): set `TEST_RUNNER_VC_WRITE_STILLS` in that shell to the absolute path of the export's
   `docs/apps/moire-observatory/stills-lit/ios27` and run `MoireObservatoryLitStillTests` alone; copy the PNGs, write
   `SHA256SUMS`, compare with limit 0.
7. **Look at the five stills** at full size and record one sentence each:

   | Still | Must be readable |
   |---|---|
   | mo-001 (dusk) | the stars at once; two lattices; round pools only under the stars |
   | mo-021 (deepfield) | bars unbroken; a hand on each offset dial |
   | mo-041 (aurora) | three layers told apart by glyph and height, not only by colour |
   | mo-061 (aurora) | stars before a dense lattice; rods as a frame, darker than the stars |
   | mo-081 (aurora) | all three stars, although each cap has only 11 or 12 pixels; the console quieter than the stars |

8. **Drawn checks**, not stored: mo-082's target, mo-004's start, mo-061 at `0/0,0/0,6/2`, mo-019 at `2/1,0/0`, mo-066's
   target and the same sky with one dial one step off (do the pools show the way?), mo-081 with increased contrast and
   at tier 3, two edits in change. Of these, mo-082, mo-004 and the two mo-081 variants are measured, not drawn (D11).
9. **Close**: rows 30 … 40 in order; the CI mirror and the script tests each run alone; `catalog` last.

## Failure hints

- Another look digest: compare `lines()` line by line with the model's; first suspects are the order "all palettes, then
  all backdrops", the place of the 14 contrast values, and integers with a point. Do not pin.
- A program does not compile, "u_sky redefined": an own uniform took a name of the shared light; the half sizes are
  `u_grid`.
- A pool of light on the frame of the board: the fringe was not ended half a cell beyond the outermost sky points.
- Balls look angular: their vertices were not placed 1 ÷ 0.84 farther out.
- A hoop breathes in at every edit: an unchanged verdict was given the shares of the stars.
- Bars vanish or double: `round` found the wrong line; check that the sky offset (W − 1) ÷ 2 is added before it.
- Bars too thick on a phone: the view size reached the shader in points instead of pixels.
- A ball without a disc: its rear half was kept and drawn after the front; check the winding after flattening.
- Stars flicker at the start of a change: the shares were taken from the direction, not from lower to upper.
- The band gain is below 0.02: measured at 256 px instead of 1,024 px. If it is short at 1,024 px, explain it; do not
  raise a level (plan, ruling R10).
- A used and a free pip look alike: the free pip has the cap of the console instead of the low sector (R2).
- A run that prints nothing for minutes: log tail and process list first.

## Device note

No device step. The device campaign after `ImplementationLock-100` reuses the still and safety suites; D3 stays on
iPadOS 26.5. iOS 26.5 simulator evidence belongs to X-R03-G22.
