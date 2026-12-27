# Quickstart: R03-G20-05 — validate the Time-Lock Labyrinth look

Run from the repository root. Each step names its run-check rows in [plan.md](plan.md) §Run-checks; the attested runs go
through `migration_ledger.py run-check`. `<export>` is defined in plan §Simulator route. Expected values of the model
are predictions until a run confirms them.

## Prerequisites

- `python3 scripts/verify_environment.py` passes; the iOS 27.2 runtime is installed.
- `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing.
- R03-G19-05 is recorded before step 2 (the lift window). R03-G20-04 is recorded before step 4 (the scene install). The
  model, the manifest, the probe and every draft need neither record (P6).

## Steps

1. **Model** (row 2). `python3 -I -B .autonomy/private/lead-scripts/g2005/run_all.py .`
   Expect prediction digest `28f8c8427b32f35984e51355f822b042d9e0f47f3e736c68c1dcf90d3485a72d` and "0 self-checks failed
   of 220", in about 15 s.
2. **Lift** (rows 6 … 11, 42 and 14; rows 12 and 13 after the push of step 3). `timeout 540 swift test --package-path
   Packages/VisualCore --filter GhostTrailTests`. Expect 6 tests; `python3 scripts/check_public_api.py` reads N + 6 (N
   from row 4), 0 undocumented.
3. **Pendulum Timeglass unchanged** (rows 15 … 19). Expect its look digest as pinned and five stills with maxdiff 0/255.
4. **Look on the host** (rows 22 … 25). `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   TimeLockLabyrinthLook --skip TimeLockLabyrinthLookPinTests`, then the pin suite (row 24). Expect `PROBE
   tl-look-digest 87c5d40e…36e64`, `PROBE codes 200 1056648 0`, `PROBE reversible 129675 0 naive=7468`, and every
   glowing class in 0.55 … 0.96 at rest.
5. **Scene unchanged** (rows 26, 27): both exit 0.
6. **Simulator** (rows 31 … 33): build once in the export, then the look and the safety runs, without the write switch.
   Expect 27 parity grids within 2/255, motion within 0.5 px, at most 32 uniform vectors per program (20 declared), at
   most 3 flashes per window (6 or 7 swings) with the control series beside them, 0 leaked GPU objects.
7. **Stills** (rows 34 … 36): set `TEST_RUNNER_VC_WRITE_STILLS` in that shell to the absolute path of the export's
   `docs/apps/time-lock-labyrinth/stills-lit/ios27` and run `TimeLockLabyrinthLitStillTests` alone; copy the PNGs, write
   `SHA256SUMS`, compare with limit 0. The glow band is judged at 1,024 px, at least 0.02 on all five levels (P1).
8. **Look at the five stills** at full size and record one sentence each:

   | Still | Must be readable |
   |---|---|
   | tl-001 (aurora) | one door, closed, with one bright slat of three (†); the traveler on the lit goal; round rings |
   | tl-021 (verdigris) | two dials and no pane; at least one lit lintel; no echo above the cursor |
   | tl-041 (verdigris) | one closed and one open door, told apart by pane and lintel |
   | tl-061 (ember) | three closed panes, two with the same slats and one with others; two sentinels with different glyphs (†) |
   | tl-081 (aurora) | three doors, two closed; three sweeps that do not hide the path |

   † Not readable at 256 px (research.md); judged at full screen in R03-G20-10.

9. **Drawn checks**: tl-001 step 4 → 5 at N = 18, frames 9 and 15, byte-equal in both directions; tl-001's start at tick
   4 with a red square frame and a dim goal; tl-063's swap at frame 9; tl-002 in brass.
10. **Close**: rows 37 … 48 in order; the CI mirror and the script tests each run alone; row 49 (`catalog`) last.

## Failure hints

- A different look digest: compare `lines()` line by line with the model's table; the first suspects are the order of
  light, stops and backdrops (R5). Do not pin.
- `codeReason` set on a curriculum level: a run length changed; read the probe's lengths first.
- Closed and open sectors alike in a dial: the closed cap is 0.25 instead of 0.1625 (R1).
- A thin sheet under an open lintel: the clip rule for closure 0 is missing in the pane's vertex stage.
- Slats mirrored on doors of one direction only: the sign of the across coordinate (contracts/shaders.md, pane).
- More than 3 flashes in `opposingStepsDoNotFlash`: check the 6 resting frames before touching the look (R3).
- A run that prints nothing for minutes: log tail and process list first; then the `<clone>` route.

## Device note

No device step. The device campaign after `ImplementationLock-100` reuses the still and safety suites; D3 stays on
iPadOS 26.5. iOS 26.5 simulator evidence belongs to X-R03-G20.
