# Data model: R03-G12-01 — Neon Mosaic Route

## NeonMosaicRouteLevel (stored, schema 1)

| Field | Type | Validation (reason code `r3-g12.<code>`) |
|---|---|---|
| version | Int | 1 (`version`) |
| id | String | slug ≤ 32 (`id`) |
| rows, columns | Int | 2 … 6 each (`size`) |
| walls | [Int] | sorted, distinct, inside the board; open squares ≥ 2 and `CellGrid.isConnected` (`wall`) |
| delta | Int | 1 … 11 (`delta`) |
| source | Int | an open square (`source`) |
| hues | [Int] | one per open square in row-major order, each 0 … 11 (`hue`) |
| pinned | [Int] | sorted, distinct, open, containing the source (`pinned`) |
| budget | Int | 1 … 60 (`budget`) |
| certifiedImpossible | Bool | needs at least one swap at the start (`impossibleFlag`) |
| (derived) arrangements | Int | `TileArrangements.count` of the movable hues ≤ 1,000,000 (`arrangements`) |

11 reason codes: `version`, `id`, `size`, `wall`, `delta`, `source`, `hue`, `pinned`, `budget`, `impossibleFlag`,
`arrangements`; and `encoding` for decode-only failures (unreadable or non-canonical bytes).

## Squares and ids

A square is a `CellGrid` cell (row-major index). Its id is `r<row>c<column>`, both decimal without sign or leading
zero (`r0c1`, `r2c2`); ids are matched exactly in canonical form, and a wall square has no id in play.

## MosaicArrangement

`hues: [Int]`, one per open square in row-major order of the open squares (pinned squares at their level hue).
Hashable; its canonical line for digests is the hues joined by `,`. `hue(at: square)` returns nil for a wall.

## MosaicWave and MosaicReadout

- **MosaicWave:** `route` ([Int], squares in the order lit, starting with the source), `ending`: `complete` (every
  open square lit), `stalled` (no qualifying neighbour, squares left), `forked(candidates: [Int])` (two or more, in
  `CellGrid` order).
- **MosaicReadout:** per square (all rows · columns, row-major): `isWall`, `hue` (nil for a wall), `glyph`
  (`HueGlyph` of the hue), `isPinned`, `isSource`, `routeIndex` (its position in the route or nil); plus the wave.

## MosaicJudgement

`solved` · `forked(at: square, squares: [square])` · `stalled(at: square, covered: count)` · `impossible`. The first
failure in the order of research S5.

## Play state

`arrangement`, `moves`, `tick`, `outcome` (`open`, `failedCommit(MosaicJudgement)`, `solved`, `impossible`), and the
`SnapshotHistory` of (arrangement, moves). Transitions:

- swap (open or after a failed commit): checks in the order of spec §Replay, then the swapped arrangement, moves + 1,
  the outcome back to `open`;
- undo / redo: the snapshot, outcome `open`;
- restart: the start arrangement, moves 0, undoable (accepted even at the start);
- every accepted swap and every restart clears the redo stack;
- commit: the judgement; solved and impossible end play (`levelEnded` afterwards).

## Constraints (prefix form)

Variables: the movable open squares in row-major order. Domain: the sorted distinct movable hues. Constraint 0: a hue
used more often than the movable tiles hold it. Constraint 1: the wave, followed while every unlit neighbour of the
current square is decided, forks or stops with squares unlit. `certifiedImpossible` is not a constraint.
