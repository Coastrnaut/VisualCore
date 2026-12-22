# Data model: R03-G13-01 — Spectrum Garden

Beds are `CellGrid` cells (row-major). All values are integers or booleans.

## SpectrumGardenLevel (schema 1, stored)

| Field | Rule (checked in this order; the code names the first failure) |
|---|---|
| `version` | 1 (`version`) |
| `id` | `CurriculumText.isSlug(id, maxLength: 32)` (`id`) |
| `rows`, `columns` | 2 … 6 each (`size`) |
| `lamps`, `flowers` | each sorted, distinct, inside the grid, at least one; no bed in both (`beds`) |
| (derived) panes | `grid.pairs(between: lamps, and: flowers)`; every lamp and flower in a pair (`isolated`) |
| `lampHues` | one per lamp, 0 … 11 (`hue`) |
| `pinned` | sorted, distinct, each a lamp (`pinned`) |
| `blooms` | one per flower, 0 … 11 (`bloom`) |
| `pattern` | sorted, distinct, each a flower, at least one (`pattern`) |
| `panes` | one transfer per derived pane, 0 … 11 (`pane`) |
| `budget` | 1 … 60 (`budget`) |
| (derived) turnable lamps | 1 … 5 lamps not pinned (`arrangements`) |
| (derived) start | the start setting does not solve (`startSolved`) |
| `certifiedImpossible` | boolean; not checked at load (the solver proves it, R03-G13-02) |

Decoding refuses bytes that are not the canonical encoding of a valid level (`encoding`, decode-only).

## GardenSetting

`hues: [Int]`, one per lamp in `lamps` order, each 0 … 11. `line` is its canonical text (hues joined by `,`).

## GardenReadout

- `beds`: one entry per grid cell: role (`lamp`, `flower`, `soil`); for a lamp its hue, glyph and pin; for a flower
  its bloom hue, mix, both glyphs, `isMarked` and `isOpen`.
- `panes`: one entry per pane: lamp bed, flower bed, transfer.

## GardenJudgement

`solved` | `mismatched(closed: [Int], stray: [Int])` (flower beds, row-major) | `impossible`.

## SpectrumGardenPlay

`level`, `setting`, `moves` (0 … budget), `tick: Int?`, undo and redo stacks of (setting, moves) snapshots,
`outcome`: `open` | `failedCommit(GardenJudgement)` | `solved` | `impossible`.

Transitions: turn (setting and moves change, redo cleared), undo, redo, restart (start setting, moves 0, undoable,
redo cleared) each set the outcome to `open`; commit judges and records nothing in the history: solved or impossible
ends play, a mismatch sets `failedCommit` and leaves the setting, moves and history unchanged.

## SpectrumGardenAction

`turn(lamp: String, direction: Int, tick: Int)`, `undo(tick:)`, `redo(tick:)`, `restart(tick:)`, `commit(tick:)`.
Rejections in check order: `levelEnded`, `staleTick`, `unknownLamp`, `badDirection`, `pinnedLamp`, `budgetExhausted`,
`nothingToUndo`, `nothingToRedo`; cues `shakeLamp`, `lockLamp`, `flashBudget`, `none`.
