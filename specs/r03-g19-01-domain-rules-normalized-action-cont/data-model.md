# Data model: R03-G19-01 — Pendulum Timeglass

Integers only. Interfaces: [contracts/pendulum-timeglass-core.md](contracts/pendulum-timeglass-core.md).

## PendulumTimeglassLevel (schema 1, immutable)

| Field | Type | Rule (checked in this order; the first failure throws its code) |
|---|---|---|
| `version` | Int | equals 1 (`version`) |
| `id` | String | slug of at most 32 characters, `CurriculumText.isSlug(_:maxLength: 32)` (`id`) |
| `width` | Int | 2 … 24 (`width`) |
| `pivots`, `amplitudes`, `offsets`, `directions`, `marks` | [Int] | 1 … 4 entries each, equal lengths (`pendulums`) |
| `amplitudes` | | each 1 … 4 (`amplitudes`) |
| `pivots` | | each track inside the line: pivot − A ≥ 0 and pivot + A ≤ width − 1 (`tracks`) |
| `offsets` | | each −A … +A (`offsets`) |
| `directions` | | each +1 or −1, and inward at an end (−1 at +A, +1 at −A) (`directions`) |
| `marks` | | distinct, each on its own pendulum's track: |mark − pivot| ≤ A (`marks`) |
| `loop` | Int | 2 … 8 (`loop`) |
| `startHolds` | [[Int]] | exactly `loop` lists, each sorted and distinct, every index 0 ..< n (`holds`) |
| `locked` | [Int] | sorted, distinct, every index 0 ..< n, at most n − 1 entries (`locked`) |
| `horizon` | Int | 1 … 120 (`horizon`) |
| `window` | [Int] | two entries, 0 ≤ first ≤ last ≤ horizon (`window`) |
| `budget` | Int | 1 … 40 (`budget`) |
| (start run) | | no two bobs share a position at tick 0 (`startContact`) |
| (start run) | | the start schedule is not `synced` (`startSolved`) |
| `certifiedImpossible` | Bool | not validated; the level pipeline (R03-G19-02 … 03) certifies it |

`decode` adds `encoding` for bytes that are not valid JSON of this shape or not byte-identical to `canonicalData()`.

## TimeglassSchedule (the puzzle state)

`holds[s]`: the sorted, distinct pendulums held during every step from tick t to t + 1 with t mod loop = s. A
locked pendulum's holds are those of the start schedule and never change.

## Run

For tick t = 0 … horizon − 1, every pendulum not in `holds[t mod loop]` takes one `ShuttleStep.stepped()`; a held
pendulum keeps offset and direction. Position = pivot + offset. Bounds: at most 4 pendulums × 120 steps = 480 steps and
6 pairs × 121 ticks = 726 pair tests per run.

## Judgement (decision 4)

Scanning t = 0 … horizon: first `BodyContact.first(previous: positions[t − 1] (nil at 0), current: positions[t])`;
a contact gives `contact(t, first, second)`. Otherwise, if first ≤ t ≤ last and every position equals its mark,
`synced(t)`. Neither by the horizon: `unsynced`. `judge` returns `impossible` on a `certifiedImpossible` level before
the run; `physicalJudge` always runs.

## Play state

| Field | Meaning |
|---|---|
| `schedule` | the current schedule |
| `edits` | edits spent, 0 … budget |
| `outcome` | `open`, `failedCommit(judgement)`, `solved`, `impossible` |
| `tick` | the last accepted action's tick, nil before the first |
| history | `SnapshotHistory` of (schedule, edits) |

## State transitions

`open` → toggle/undo/redo/restart → `open`; `open` → commit → `solved` (ends) | `impossible` (ends) |
`failedCommit` (open; the next accepted action returns to `open`). An ended level refuses every action
(`levelEnded`).

## Fixed levels (proposal; values from the independent model, 2026-12-23)

| Id | Width | Pendulums (pivot, A, offset, direction, mark) | Loop | Horizon | Window | Budget | Locked | Start |
|---|---|---|---|---|---|---|---|---|
| `r03-g19-fx-small` | 11 | (7,2,0,+1,8) (5,1,0,−1,4) (9,1,−1,+1,10) | 4 | 16 | 8–16 | 6 | – | contact:6:0,1 |
| `r03-g19-cx-swap` | 6 | (3,2,0,−1,2) (2,2,2,−1,1) | 2 | 7 | 4–7 | 4 | – | contact:3:0,1 |
| `r03-g19-cx-repeat` | 5 | (2,2,1,+1,1) | 2 | 5 | 5–5 | 4 | – | unsynced |
| `r03-g19-cx-after` | 6 | (3,1,−1,+1,4) (2,1,−1,+1,2) | 2 | 6 | 3–6 | 4 | – | unsynced |
| `r03-g19-solo` | 7 | (3,2,1,+1,5) | 3 | 9 | 4–8 | 3 | – | unsynced |
| `r03-g19-pair` | 9 | (2,2,−2,+1,3) (6,2,2,−1,6) | 2 | 12 | 2–12 | 4 | – | contact:4:0,1 |
| `r03-g19-locked` | 11 | (2,2,0,+1,0) (6,1,1,−1,5) (9,1,0,−1,10) | 3 | 18 | 6–18 | 5 | 1 (held in slot 0) | unsynced |
| `r03-g19-quad` | 16 | (2,2,0,+1,4) (6,2,−1,−1,5) (10,2,2,−1,9) (13,2,0,+1,15) | 4 | 24 | 10–24 | 8 | – | unsynced |
| `r03-g19-wide` | 24 | (3,3,0,+1,0) (11,4,−4,+1,15) (20,3,1,−1,23) | 8 | 120 | 60–120 | 40 | – | unsynced |
| `r03-g19-tight` | 6 | (1,1,0,+1,2) (4,1,0,−1,3) | 2 | 4 | 3–4 | 1 | – | unsynced |

All start schedules are empty except `r03-g19-locked` ([[1], [], []]). `certifiedImpossible` is true for
`r03-g19-cx-swap` and `r03-g19-cx-repeat` only. Every level passes validation in the model.
