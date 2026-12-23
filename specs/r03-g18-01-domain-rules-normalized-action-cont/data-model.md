# Data model: R03-G18-01 — Wavefront Weaver

The lattice has sides (x, y, z), each 1 … 4, and 2 … 64 cells; a cell is a `GridPoint` with 0 ≤ coordinate < side,
indexed x fastest, then y, then z (index x + sx · (y + sy · z)). Sources, rocks, targets and forbidden cells are
indexed in stored order. Axes are `LatticeAxis` raw values 0 … 5 (+x, +y, +z, −x, −y, −z); phases are twelfths of a
turn, 0 … 11. All values are integers or booleans.

## WavefrontWeaverLevel (schema 1, stored)

| Field | Rule (checked in this order; the code names the first failure) |
|---|---|
| `version` | 1 (`version`) |
| `id` | `CurriculumText.isSlug(id, maxLength: 32)` (`id`) |
| `size` | 3 entries, each 1 … 4, product 2 … 64 (`size`) |
| `wavelength` | one of 2, 3, 4, 6, 12 (`wavelength`) |
| `sourceCells`, `sourcePhases` | 1 … 4 entries each, one length; phases 0 … 11 (`sources`) |
| `anchored` | sorted, distinct source indices (`anchored`) |
| `locked` | sorted, distinct source indices; some source is in at most one of `anchored` and `locked` (`locked`) |
| `rockCells` | 0 … 16 entries (`rocks`) |
| `targetCells` | 1 … 8 entries (`targets`) |
| `forbiddenCells` | 0 … 8 entries (`forbidden`) |
| every cell | 3 entries, inside; distinct within each list; no source, target or forbidden cell on a rock (`cells`) |
| (cells, cont.) | no cell both a target and forbidden (`cells`) |
| `budget` | 1 … 60 (`budget`) |
| (derived) start | the start state does not weave the contour (`startSolved`) |
| `certifiedImpossible` | boolean; not checked at load (the solver proves it, R03-G18-02) |

The thirteen codes are those of FR-R03G1801-003; this table fixes their order (`cells` is checked after every list's
length is known). Decoding refuses bytes that are not the canonical encoding of a valid level (`encoding`,
decode-only; not one of the thirteen load codes).

## WeaveState

`positions: [GridPoint]` and `phases: [Int]`, one each per source in stored order (anchored sources keep their
start cell, locked sources their start phase). `line` is its canonical text: per source `<x>,<y>,<z>p<φ>` joined by `;`.

## WavefrontReadout

- `cells`: per lattice cell (in index order) every source's Manhattan distance d and arrival
  (waveNumber · d + φ) mod 12, the intensity Σ cosineTable[arrival] (−32 … 32) and whether it is a node (every arrival
  0, equivalently intensity = 8 · sources).
- `targets`: per target `lit` (a node) or `dark`; `forbidden`: per forbidden cell `burning` (a node) or `quiet`.

## WeaveJudgement

`woven`, `unwoven(missing: [Int], burning: [Int])` (target and forbidden indices, ascending) or `impossible`.

## WavefrontWeaverPlay (not stored here)

The level, the state, moves spent, outcome (`open`, `failedCommit`, `solved`, `impossible`), the last tick and a
`SnapshotHistory` of (state, moves). Transitions: an accepted move steps one source one cell, an accepted turn steps
one phase; each spends one move. Restart returns to the level's start with 0 moves; undo and redo move through the
history; a commit judges (solved and impossible end play, failedCommit leaves it open).

## Limits and memory

At most 64 cells, 4 sources, 16 rocks, 8 targets, 8 forbidden cells and budget 60. A readout holds 64 cells of 4
distances and 4 arrivals (under 10 KB); a state has at most 4 · (6 + 2) = 32 moves. The digest visits at most 4,096
states (the fixture has 3,264).
