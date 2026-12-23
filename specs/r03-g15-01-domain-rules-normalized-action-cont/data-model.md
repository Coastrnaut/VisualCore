# Data model: R03-G15-01 — Interference Orchard

Cells are integer pairs (x, y) with 0 ≤ x < width and 0 ≤ y < height; inside the kernel they are
`GridPoint(x:y:z: 0)`. All values are integers or booleans.

## InterferenceOrchardLevel (schema 1, stored)

| Field | Rule (checked in this order; the code names the first failure) |
|---|---|
| `version` | 1 (`version`) |
| `id` | `CurriculumText.isSlug(id, maxLength: 32)` (`id`) |
| `width`, `height` | each 1 … 8 (`grid`) |
| `emitterCells`, `powers`, `phases` | 1 … 4 emitters; equal lengths; distinct cells inside the grid (`emitters`) |
| `powers` | each 0 … 3 (`power`) |
| `phases` | each 0 … 11 (`phase`) |
| `pinned` | sorted, distinct emitter indices; 1 … 3 emitters not pinned (`pinned`) |
| `spotCells`, `growth` | 1 … 12 spots; equal lengths; cells pairs inside the grid; at least one growth spot; |
| | spot cells distinct from each other and from every emitter cell (`spots`) |
| `waveNumber` | 1 … 6 (`waveNumber`) |
| `lightThreshold`, `scorchCap` | 1 ≤ lightThreshold ≤ scorchCap ≤ 192 (`thresholds`) |
| `budget` | 1 … 60 (`budget`) |
| (derived) start | the start setting does not solve (`startSolved`) |
| `certifiedImpossible` | boolean; not checked at load (the solver proves it, R03-G15-02) |

Decoding refuses bytes that are not the canonical encoding of a valid level (`encoding`, decode-only; not one of the
twelve load codes of FR-R03G1501-003, as in R03-G14-01).

## OrchardSetting

`powers: [Int]` and `phases: [Int]`, one each per emitter in stored order (pinned emitters keep the level's values).
`line` is its canonical text: `a<k>=<power>,p<k>=<phase>` pairs joined by `;` in emitter order.

## OrchardReadout

- `emitters`: per emitter its cell, power, phase and pinned flag.
- `spots`: per spot its cell, growth flag, distances to every emitter, contributions (one per emitter, in emitter
  order), intensity (their sum) and state (`scorched` above S, `lit` at T … S, `dark` below T).

## OrchardJudgement

`solved`, `unripe(scorched: [Int], unlit: [Int], woken: [Int])` (spot indices, each sorted; a scorched spot only in
`scorched`) or `impossible`.

## InterferenceOrchardPlay (not stored here)

The level, the setting, moves spent, outcome (`open`, `failedCommit`, `solved`, `impossible`), the last tick and a
`SnapshotHistory` of (setting, moves). Transitions: an accepted turn changes one dial and spends one move; restart
returns to the level's start with 0 moves; undo and redo move through the history; a commit judges (solved and
impossible end play, failedCommit leaves it open).

## Limits and memory

At most 8 × 8 cells, 4 emitters (3 turnable, 110,592 settings), 12 spots; one judgement sums at most 48 table terms;
the digest visits at most 4,096 settings.
