# Data model: R03-G04-01 — Harmonic Archipelago

## Shared (VisualCoreMath)

- **`GridPoint`**: x, y, z: Int, in grid units (1,024 per world unit). Levels check the ranges.
- **`StandingMode`**: mode 1 … 8, amplitude even 2 … 32,768, phase 0 … 65,535. Each tick it gives two kernel terms;
  it vanishes at k = 0 and k = M.

## Level (schema 1)

- **`ArchipelagoIsland`**
  - Fields: anchor (GridPoint), amplitude, modes (sorted distinct values 1 … 8, 1 … 8 entries), startMode, steps
    (1, 4, 8 or 16), startStep, phase.
  - Adjustable when it has more than one mode or more than one step.
- **`ArchipelagoBridge`**
  - Fields: from and to (different islands; each pair at most once), segments (8, 16 or 32), and 0 … 2 fixed
    `StandingMode`s.
  - Island modes are measured from their own end.
- **`ArchipelagoStone`**
  - Fields: bridge, order (contiguous from 0, at most 5), centre (GridPoint), radius 1 … 100,000.
  - At most 6 per bridge and 24 in all.
- **`ArchipelagoVolume`**
  - Fields: a and b (GridPoint), radius 1 … 100,000.
  - a = b is a sphere. At most 16.
- **`HarmonicArchipelagoLevel`**
  - Fields: schema 1, id, islands (2 … 8), bridges (1 … 8), stones, volumes, clearance 0 … 100,000, drift 0 … 512,
    budget 1 … 50, hold 7, certifiedImpossible.
  - Encoded as canonical JSON (sorted keys, LF). The fingerprint is its SHA-256.

## Play

- **`ArchipelagoSettings`**: per island, its mode index and phase step. This is the `PuzzleRules` state.
- **`HarmonicArchipelagoState`**
  - Fields: level fingerprint, settings, moves spent, last tick, status.
  - Status is one of `playing`, `solved`, `blocked(reason)`, `failed(reason)`.
- **`HarmonicArchipelagoAction`**
  - Kinds: tuneMode, tunePhase, setMode, setPhase, undo, redo, restart, commit.
  - Each carries a control id, an amount or value, and a tick.
  - Validated in the order of FR-R03G0401-008.
- **`ArchipelagoRejection`**
  - Reasons: unknownControl, fixedIsland, amount, indexOutOfRange, stepOutOfRange, levelEnded, staleTick,
    budgetExhausted, nothingToUndo, nothingToRedo.
  - Cues: shakeIsland, lockIsland, flashBudget, none.
  - The state is unchanged.
- **`ArchipelagoJudgement`**
  - Fields: heldTicks 0 … 7, failingTick (optional), per bridge the stone entries and whether they are in order, the
    first volume contact, the first crossing, and the reason.
  - One reason: missedStone, otherwise touchedVolume, otherwise crossing.

## State transitions

- `playing` → (commit) `solved`, `blocked(reason)`, or `failed(.noMovesLeft | .impossible)`.
- `blocked` → (tune or set) `playing`.
- From any status, undo restores the previous snapshot and restart returns to the start.
- After `solved` or `failed`, a tune, set or commit is rejected with `levelEnded`.
