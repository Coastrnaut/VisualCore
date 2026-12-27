# Quickstart: R03-G19-05 — validate the Pendulum Timeglass look

Run from the repository root. Each step names its run-check row in [plan.md](plan.md) §Run-checks; the attested runs go
through `migration_ledger.py run-check`. `<export>` is defined in plan §Simulator route.

## Prerequisites

- `python3 scripts/verify_environment.py` passes; the iOS 27.2 runtime is installed.
- `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing.

## Steps

1. **Model** (row 2). `python3 -I .autonomy/private/lead-scripts/g1905/run_all.py .`
   Expect prediction digest `fd0873c85830850d8349dc8824283e15c823f2550d7db9053fbcab4e4b7cb695`.
2. **Lift** (rows 5, 10).
   `timeout 540 swift test --package-path Packages/VisualCore --filter TickBlendTests`
   Expect 6 tests, 11,400 mirrored pairs with 0 mismatches; `python3 scripts/check_public_api.py` reads N + 8
   (N from row 3), 0 undocumented.
3. **Look on the host** (rows 15 … 18).
   `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PendulumTimeglassLook`
   Expect `PROBE pt-look-digest 79133aac…c756d`, `PROBE coded row=0 scenes=200 vertices=407978 mismatches=0`,
   five `PROBE pt-reversible N <n> pairs … mirrored 0 travel …` lines (64,030 pairs, 5,794 travel in all), and every
   glowing class in 0.55 … 0.96 at rest.
4. **Scene unchanged** (rows 19, 20): both exit 0.
5. **Simulator** (rows 25 … 27): build once in the export, then the look and the safety runs, without the write switch.
   Expect 20 parity grids within 2/255, deformation within 0.5 px, at most 32 uniform vectors per program, at most 3
   flashes per window, 0 leaked GPU objects.
6. **Stills** (rows 28 … 30): set `TEST_RUNNER_VC_WRITE_STILLS` in that shell to the absolute path of the export's
   `docs/apps/pendulum-timeglass/stills-lit/ios27` and run `PendulumTimeglassLitStillTests` alone; copy the PNGs, write
   `SHA256SUMS`, compare with limit 0. Read `glow-band` (at least 0.02) and `lit-order` in the log; both come from
   draws that are not stored, `lit-order` at 512 px and `glow-band` at 1,024 px (the 512-px gains are printed only).
7. **Look at the five stills** at full size and record one sentence each:

   | Still | Must be readable |
   |---|---|
   | pt-001 (nocturne) | one held pendulum: a sphere at tick 0, then ten boxes, the glowing one at the cursor |
   | pt-021 (aurora) | two pendulums, one steel; sand sectors tall in the dials |
   | pt-041 (sandglass) | ten ticks of ghosts fading, never vanishing |
   | pt-061 (nocturne) | three pendulums, a ring around each of the three glowing echoes |
   | pt-081 (aurora) | four pendulums; every shadow a dark disc on a lit badge (corners show on all but the circle) |

8. **Transition and future**: the still suite draws pt-058 from tick 0 to 1 at N = 18, frame 9, forward and backward:
   byte-equal, the two bobs meeting at X(4.5), the x of the red frame behind them. This draw and pt-093 at tick 9 are
   the only ones with future echoes (clear glass, no pulse); no stored still holds one.
9. **Close**: rows 31 … 42 in order; the script tests and the CI mirror each run alone; row 43 (`catalog`) last. Row 44
   (`level-lift`) ran before step 3: it must print a line for the Swift and one for the GLSL function.

## Failure hints

- A different look digest: compare `encoded()` line by line with the model's table; do not pin.
- `codeReason` set on a curriculum level: a run length changed; read the probe's lengths first.
- A run that prints nothing for minutes: log tail and process list first; then the `<clone>` route.
- A still digest that changes between two runs on one runtime: look for a beat or a share that is not reset.

## Device note

No device step. The device campaign after `ImplementationLock-100` reuses the still and safety suites; D3 stays on
iPadOS 26.5. iOS 26.5 simulator evidence belongs to X-R03-G19 (plan O3).
