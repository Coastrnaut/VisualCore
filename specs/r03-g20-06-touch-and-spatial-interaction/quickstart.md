# Quickstart: R03-G20-06

How to check this gate. All rows with their exact calls stand in [plan.md](plan.md) §Run-checks. `<export>` is a
`git archive` copy outside the Documents folder, `<base>` the commit before this gate's first change. The model writes
into `.build/r03g2006-model/`, which git ignores.

## Before the start

```bash
python3 scripts/migration_ledger.py next
git grep -n -E -e "public struct (TickPacer|TickScrub(Session)?|DrawnStatePacer|Puzzle(Slot|Time)Strip)[<: ]" \
  -e "static let finished" -- Packages/VisualCore/Sources Packages/VisualCoreRendering/Sources
```

Seven lines are expected; they were there on 2026-12-27.

## Model

From the repository root. Each call stays under 290 s when it has the machine to itself.

```bash
M=.autonomy/private/lead-scripts/g2006
python3 -I -B $M/still_check.py
python3 -I -B $M/quarter_turn.py
python3 -I -B $M/gain_model.py
python3 -I -B $M/find_model.py
python3 -I -B $M/pane_order.py
python3 -I -B $M/memory_model.py
```

`still_check.py` comes first: it compares the model's picture with the five recorded lit stills. If it fails, no other
figure of the model counts (corrected at analyze, 2026-12-27).

The mixed series needs its frames first, in parts:

```bash
mkdir -p .build/r03g2006-model/frames
python3 -I -B $M/mixed_series.py frames .build/r03g2006-model/frames 0 20 14
python3 -I -B $M/mixed_series.py frames .build/r03g2006-model/frames 20 50 14
python3 -I -B $M/mixed_series.py frames .build/r03g2006-model/frames 50 64 14
python3 -I -B $M/mixed_series.py frames .build/r03g2006-model/frames 64 74 14
python3 -I -B $M/mixed_series.py frames .build/r03g2006-model/frames 74 82 14
python3 -I -B $M/mixed_series.py frames .build/r03g2006-model/frames 82 88 14
python3 -I -B $M/mixed_series.py frames .build/r03g2006-model/frames 88 94 14
python3 -I -B $M/mixed_series.py frames .build/r03g2006-model/frames 94 100 14
python3 -I -B $M/mixed_series.py series .build/r03g2006-model/frames 12
python3 -I -B $M/mixed_series.py ordered .build/r03g2006-model/frames 0 100 1 12
python3 -I -B $M/mixed_series.py ordered .build/r03g2006-model/frames 0 100 2 12
mkdir -p .build/r03g2006-model/toggles
python3 -I -B $M/mixed_series.py toggles .build/r03g2006-model/toggles 71 14
python3 -I -B $M/mixed_series.py toggles .build/r03g2006-model/toggles 43,78,68 14
python3 -I -B $M/mixed_series.py toggles .build/r03g2006-model/toggles 79,32 14
python3 -I -B $M/mixed_series.py toggles .build/r03g2006-model/toggles 6,38,72,44,50 14
python3 -I -B $M/mixed_series.py toggles .build/r03g2006-model/toggles 75,91 14
python3 -I -B $M/mixed_series.py toggles .build/r03g2006-model/toggles 95 14
python3 -I -B $M/mixed_series.py toggles .build/r03g2006-model/toggles 4,5,13,19,15,47,59 14
python3 -I -B $M/mixed_series.py toggles .build/r03g2006-model/toggles 64,67,80 14
python3 -I -B $M/mixed_series.py toggles .build/r03g2006-model/toggles 100 14
python3 -I -B $M/mixed_series.py ordered .build/r03g2006-model/toggles 0 100 1 12
```

Expected with the rests of 16 and 16: no series above 7 swings, 3 flashes; 7 only on tl-071 in the `ordered` calls.
`PACE=6,10` before a call gives the spec's rests, and 8 swings there (corrected at analyze, 2026-12-27).

## Host

```bash
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthHighlightTwinTests
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthPickingTests
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthPacingTests
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthInteractionTests
swift test --package-path Packages/ExperiencesRound03 --filter TimeLockLabyrinthSceneTests
```

Read the number of tests in each log. A filter that matches nothing also ends with exit 0.

## Simulator, iOS 27.2

One pass from `<export>`, in this order: build, base, lit, pacing, input. If `sim-27-base` fails, stop there.

| Look at | Expected |
|---|---|
| `tl-001-selection`, `tl-041-selection`, `tl-081-selection` | frame, floor tile and dial of the selected gate are brighter, at least 60 pixels by 0.05 (the test counts them); an open lintel and the exit ring are not darker |
| `…-slot` | the chosen slot is brighter than on the selection still of the same gate; a slot that acts next, or an open one, may still be brighter |
| `…-scrub` | traveler, sentinels and rail stand between two ticks: frame 8 of 16 (tl-001), 10 of 19 (tl-041, tl-081) |

Before any still is committed: look at gate 0 of tl-098, the most crowded level, and at gate 1 of tl-082, which has the
fewest lit pixels (40 [M]), at 256 × 256 and at 390 × 844. The pictures are for the eye and are not stored.

## By hand, on the simulator

1. Tap a door. The strip names the gate and shows its slots.
2. Press a slot button. The slot's word changes at once, the picture follows, one edit is spent.
3. Drag up from an echo. Time goes forward; down goes back. Sideways changes nothing.
4. During the drag put a second finger down. The tick returns, the pinch moves the camera.
5. Tap the empty board. The strip goes; "Earlier" and "Later" stay.
6. Orbit to the other side. No pane covers a nearer one.

## Values to be measured

Nothing below is known yet; each is filled from a run-check log.

| Value | Prediction | Measured |
|---|---|---|
| flashes, the simulator cases | at most 3 [M] | RECORD |
| rise at gain 0.16, mean over the whole selection, SC-008 levels | 0.094 at least [M] | RECORD |
| pixels up by 0.05 or more, selection stills | 635, 153, 111 [M] | RECORD |
| room between 0.16 and 0.8 | 0.019 (tile), 0.026 (chosen slot) [M] | RECORD |
| vectors of classes 10, 11 and 12 | 23, 18, 19 | RECORD |
| pickables, most in the curriculum | 41 [M] | RECORD |
| new host tests together | 30 s or less | RECORD |
| CI group of this game | 384 … 444 s (estimate) | RECORD |
| transcript digest | — | RECORD |
