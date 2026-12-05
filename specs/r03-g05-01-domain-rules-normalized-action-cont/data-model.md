# Data model: R03-G05-01 — Color Alchemy Spires

## Shared (VisualCoreMath)

- **`CellGrid`**: rows ≥ 1, columns ≥ 1, rows · columns ≤ 65,536. Cell = row · columns + column; row 0 is north.
- **`CellPair`**: first < second, orthogonal neighbours; second = first + 1 (east) or first + columns (south).

## Level (schema 1)

- **`SpireCell`**: kind (`plinth`, `rock`, `fixed`) and stack (disc kinds bottom to top).
  - A rock has no discs; a fixed spire has 1 … heights discs; a plinth's stack is its starting stack.
- **`DiscKind`**: transfer 1 … 11, count 1 … 9. Kinds are list indices; transfers distinct and ascending; 1 … 6 kinds.
- **`SpireBeam`**: axis (`row` or `column`), index, height, source (HueStep), target (HueStep).
  - At most one beam per line per height; 1 … 12 beams.
- **`ColorAlchemySpiresLevel`**
  - Fields: schema 1, id (lowercase slug ≤ 64), rows 2 … 6, columns 2 … 6, heights 1 … 3, cells, tray, beams,
    budget 1 … 50, hold 7, certifiedImpossible.
  - Encoded as canonical JSON (sorted keys, LF). The fingerprint is its SHA-256.

## Play

- **`SpireStacks`**: every cell's stack. This is the `PuzzleRules` state.
- **`ColorAlchemySpiresState`**
  - Fields: level fingerprint, stacks, tray left (per kind), moves spent, last tick, status.
  - Status is one of `playing`, `solved`, `blocked(reason)`, `failed(reason)`.
- **`ColorAlchemySpiresAction`**
  - Kinds: place(cell, kind), lift(cell), undo, redo, restart, commit; each with a tick.
  - Control ids: `cell.<n>.place.<k>`, `cell.<n>.lift`, `undo`, `redo`, `restart`, `commit`.
  - Validated in the order of FR-R03G0501-008.
- **`ActionRejected`**
  - Reasons: levelEnded, staleTick, unknownControl (a cell outside the board), rock, fixedSpire, unknownKind,
    trayEmpty, stackFull, stackEmpty, budgetExhausted, nothingToUndo, nothingToRedo.
  - Cues: shakeSpire, lockSpire, flashTray, flashBudget, none.
  - The state is unchanged.
- **`SpireJudgement`**
  - Fields: arrivals (one HueStep per beam), matches (one Bool per beam), conflicts (`SpireConflict`: pair, height),
    reason.
  - One reason: wrongHue(beam), otherwise conflict(first, second, height).

## State transitions

- `playing` → (commit) `solved`, `blocked(reason)`, or `failed(.noMovesLeft | .impossible)`.
- `blocked` → (place or lift) `playing`.
- From any status, undo restores the previous snapshot and restart returns to the start.
- After `solved` or `failed`, a place, lift or commit is rejected with `levelEnded`.
