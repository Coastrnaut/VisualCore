# Quickstart: R03-G21-05 — validate the Phase Garden look

Run from the repository root. Each step names its run-check row in [plan.md](plan.md) §Run-checks; attested runs go
through `migration_ledger.py run-check`. `<export>` is defined in plan §Simulator route.

## Prerequisites

- `GhostTrail` in HEAD (row 4 lists both halves). While row 4 exits 1 only rows 1, 2, 3 and 5 can run (plan §GhostTrail
  branches). R03-G21-04's record and the green proofs of the adopted pieces are needed for the close, not before.
- `python3 scripts/verify_environment.py` passes; the iOS 27.2 runtime is installed.
- `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing.

## Steps

1. **Model** (row 2): `python3 -I -B .autonomy/private/lead-scripts/g2105/run_all.py`. Expect `74 of 74 checks passed`
   and prediction digest `c3ca26672538b13987dcc8a2763077e7746fdeb2780e30f9e2a82a2303443516`, in about 21 s.
2. **Look on the host** (rows 9 … 11): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   PhaseGardenLookTests --skip PhaseGardenLookPinTests` (row 11 pins: `--filter PhaseGardenLookPinTests`). Expect 23
   tests and look digest `7e22c576…7e38a35`, twice, before the pin. Exit 0 without the
   line `Test run with 23 tests` proves nothing.
3. **Scene unchanged** (rows 12 … 14): 63 tests of the scene target pass, the five scene digests stand.
4. **Simulator** (rows 22 … 24): build once in the export, the first compile of the iOS files; push only after it
   passed. Then the look and the safety run, without the write switch: 24 and 5 tests, then 12. Expect 28 grids within
   2/255, moved vertices within 0.5 px, at most 32 uniform vectors, at most 3 flashes per window, 0 leaked GPU objects.
   Read `.export-head` before each of rows 22 … 26. A rerun of rows 23 … 25 takes a new `--result-name` suffix.
5. **Stills** (rows 25 … 28): set `TEST_RUNNER_VC_WRITE_STILLS` in that shell to the absolute path of the export's
   `docs/apps/phase-garden/stills-lit/ios27` and run `PhaseGardenLitStillTests` alone (5 tests). Copy the PNGs, write
   `SHA256SUMS`, compare with limit 0. Read `lit-order` and `glow-band` in the log: at least 0.02 at 1,024 px
   in all five.
6. **Look at the five stills** at full size and record one sentence each:

   | Still | Must be readable |
   |---|---|
   | pg-001 tick 3 (nightbloom) | two open heads of light over a low ring of petals; the lit bead of tick 3 on each trail |
   | pg-021 tick 4 (meadow) | three lit heads; one calm sector lower and greyer than the windy ones |
   | pg-041 tick 5 (dawn) | glass heads with 7, 6 and 4 raised petals in several colours; nothing lit but three beads |
   | pg-061 tick 10 (meadow) | three lit heads; the sync ring brighter than the thin hold ring outside it |
   | pg-081 tick 7 (lilac) | 26 of 30 petals raised, the newest brightest; three lit beads |

7. **Drawn checks** (row 25, not stored): pg-042's step 6 → 7 at frames 9 and 15 is byte-equal both ways; at 9 the
   missing petals have risen by 0.83 and nothing is open (the ring is full from frame 11), at 15 the head is light;
   pg-022 at tick 1 and pg-005's start at tick 4 have open dark corollas; pg-061's start at tick 6 has a red frame and a
   grey flower; pg-001 at tick 4 has a lit hold ring.
8. **Close**: rows 29 … 39 in order; before row 30 touch this gate's Swift files, and its log must name
   `PhaseGardenScene` as compiled; script tests and the CI mirror each run alone; `catalog` last.

## Failure hints

- A different look digest: compare `encoded()` line by line with the model's `pg_look.lines()`; do not pin.
- `codeReason` on a curriculum level: a run length changed; read the probe's lengths first.
- A petal part that is rebuilt every frame: the eye moves in the last bits; compare the permutation, not the eye.
- A head brighter from behind than from the front: the petal order is reversed.
- A still digest that changes between two runs on one runtime: a beat or a share is not reset.

## Device note

No device step. After `ImplementationLock-100` the still and safety suites are reused; D3 stays on iPadOS 26.5. iOS
26.5 simulator evidence belongs to X-R03-G21.
