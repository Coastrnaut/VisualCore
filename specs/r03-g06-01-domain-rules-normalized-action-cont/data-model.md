# Data model: R03-G06-01 — Gradient Locksmith

## Shared (VisualCoreMath)

- **`DriveTree`** (new): `parents` (one `Int?` per node, each parent in 0 ..< index) and `signs` (±1 per node, +1 for
  a root); at most 64 nodes. Derived: root, depth, sign relative to the root (product of link signs), followers
  (ascending). Invalid input gives nil.
- **`CellGrid`** (existing): rows = wheels (row 0 the core), columns = spokes; cell = wheel · S + spoke. A seam place
  (s, p) is the south pair (s · S + p, (s + 1) · S + p).
- **`HueStep`**, **`HueGlyph`**, **`RingTurns`**, **`StableHash`** (existing), used unchanged.

## Level (schema 1)

- **`WheelKind`**: `fixed`, `free`, `geared` (raw names in the stored form).
- **`LockWheel`**: hues (S `HueStep`s, sector 0 … S − 1), kind, driver (`Int?`, only `geared`), sign (`Int?`, ±1,
  only `geared`), start (0 … S − 1; 0 for `fixed`).
- **`LockPin`**: seam (0 … W − 2, between wheel s and wheel s + 1), spoke (0 … S − 1), delta (1 … 11);
  `demand(inner:)` is `inner.adding(delta)`.
- **`GradientLocksmithLevel`**
  - Fields: schema 1, id, sectors S, wheels, pins, budget, hold 8, certifiedImpossible.
  - Derived: `grid` (`CellGrid(rows: W, columns: S)`), `drives` (`DriveTree`: geared → driver with sign σ; fixed and
    free wheels are roots with +1), `startOffsets`, `freeWheels` (ascending).
  - Encoded as canonical JSON (sorted keys, no whitespace, one LF). The fingerprint is its SHA-256.

### Validation rules (the spec's input schema; first failure thrown, plan §Fail-closed order)

| Field | Rule | Reason code |
|---|---|---|
| schema | 1 | `r3-g06.schema` |
| id | lowercase slug `[a-z0-9-]`, 1 … 64 characters | `r3-g06.id` |
| sectors | S in 3 … 12, the same for every wheel | `r3-g06.sectors` |
| wheels | 2 … 6 entries, innermost first | `r3-g06.wheels` |
| each wheel, in order | painting length S; hues 0 … 11; neighbouring sectors differ (S − 1 next to 0 included); no turn of 1 … S − 1 maps the painting onto itself; known kind; driver and sign present exactly for `geared`, sign ±1; start 0 … S − 1, 0 for `fixed` | `r3-g06.wheel` |
| core | wheel 0 is `fixed` | `r3-g06.core` |
| free | at least one `free` wheel | `r3-g06.free` |
| drive tree | driver inside the lock, smaller index than its wheel (no self, no cycle), never `fixed`; chain of at most 4 links | `r3-g06.drive` |
| pins | 1 … 60; seam 0 … W − 2; spoke 0 … S − 1; delta 1 … 11; sorted by seam, then spoke; one per seam place | `r3-g06.pin` |
| fixed seams | no unmet pin and no conflicting unpinned seam place between two fixed wheels | `r3-g06.fixed` |
| budget | 1 … 60 | `r3-g06.budget` |
| hold | 8 | `r3-g06.hold` |
| start | the start offsets do not already open the lock | `r3-g06.start` |
| encoding | readable JSON with every field typed; bytes equal to the canonical re-encoding | `r3-g06.encoding` |

`certifiedImpossible` is `false` except in negative fixtures.

## Lock (pure functions of a level and offsets)

- **`LockOffsets`**: `wheels: [Int]`, one offset per wheel in wheel order, each 0 … S − 1, wheel 0 always 0, geared
  wheels included (clarification 5). This is the `PuzzleRules` state and the play's board.
- **Shown hue** of wheel w at spoke p: `hues[w][(p − offsets[w]) mod S]`.
- **`LockPinState`**: pin index, inner (`HueStep`), outer (`HueStep`), holds (`Bool`).
- **`LockReason`**: `pinUnmet(seam:spoke:)` or `conflict(seam:spoke:)`.
- **`LockJudgement`**
  - Fields: pins (one `LockPinState` per pin, pin order), conflicts (every unpinned seam place showing one hue on both
    sides, as `LockReason.conflict`, seam-major then spoke), reason (`LockReason?`).
  - One reason: the first unmet pin in pin order, otherwise the first conflict; nil exactly when the lock is open.
- **`LockViolation`**: reason (`LockReason`) and constraint (`Int`: pin i is i, seam place (s, p) is
  pins.count + s · S + p), the prefix form's answer for `ProductSearch`.
- **`LockMove`**: wheel and direction (±1), a puzzle move; listed per free wheel in wheel order, +1 then −1.

## Play

- **`GradientLocksmithAction`**
  - Kinds: `turn(wheel:direction:control:tick:)`, `undo(control:tick:)`, `redo(control:tick:)`,
    `restart(control:tick:)`, `commit(control:tick:)`.
  - Control ids: `wheel.<w>` for a turn of wheel w; `undo`, `redo`, `restart`, `commit` otherwise. A control that is
    not the action's canonical id, or names a wheel outside the lock, is `unknownControl`.
  - Validated in the order of FR-R03G0601-008: level ended, stale tick, control id, wheel, wheel kind (fixed, then
    geared), direction, budget.
- **`ActionRejected`**
  - Reasons (`LockRejectReason`): levelEnded, staleTick, unknownControl, fixedWheel, gearedWheel, badDirection,
    budgetExhausted, nothingToUndo, nothingToRedo.
  - Cues (`LockCue`): `shakeWheel` (unknownControl, badDirection), `lockWheel` (fixedWheel), `showDriver(wheel)`
    (gearedWheel, naming the driver), `flashBudget` (budgetExhausted), `none` (staleTick, levelEnded, nothingToUndo,
    nothingToRedo).
  - The state is unchanged.
- **`LockFailure`**: `noMovesLeft`, `impossible`.
- **`LockStatus`**: `playing`, `solved`, `blocked(LockReason)`, `failed(LockFailure)`.
- **`GradientLocksmithState`**
  - Fields: level fingerprint, offsets, moves spent, last tick, status.
  - Fingerprint: SHA-256 of its canonical JSON (sorted keys) without the last tick.
- **Snapshot** (private to the play): offsets, moves spent, status.

## State transitions

- Start: the level's start offsets, 0 moves spent, last tick 0, `playing`, empty undo and redo lists.
- `turn` (free wheel, ±1): offsets ← `GradientLocksmithLock.turned`; moves spent + 1; status → `playing` (also from
  `blocked`). A turn that opens the lock does not end the level (clarification 2).
- `commit`, by precedence: `certifiedImpossible` → `failed(.impossible)`; open lock → `solved`; no move left →
  `failed(.noMovesLeft)`; otherwise `blocked(reason)`. Only a commit leaves `playing`.
- Budget spent without opening: further turns are rejected with `budgetExhausted` and `flashBudget`; the status stays
  `playing` until a commit, which gives `failed(.noMovesLeft)` (clarification 3).
- `restart`: every wheel to its start offset, 0 moves spent, `playing`; one undoable step (clarification 4).
- Turn, restart and commit push the previous snapshot onto the undo list and clear the redo list. Undo and redo
  exchange snapshots between the lists; undo works from `blocked`, `solved` and `failed` (from `solved` it returns to
  the offsets before the solving commit, status `playing`).
- After `solved` or `failed`, a turn or commit is rejected with `levelEnded`; undo, redo and restart still work.
- Every accepted action sets the last tick to its own tick; a tick below the last tick is `staleTick`; an equal tick
  is accepted.
- The stored level never changes.
