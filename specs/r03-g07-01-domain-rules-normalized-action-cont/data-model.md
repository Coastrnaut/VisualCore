# Data Model: R03-G07-01 — Bessel Fountain

## DrumTerm (VisualCoreMath, shared)

| Field | Type | Rule |
|---|---|---|
| mode | Int | 1 … 5 (checked where used: `DrumModes.profile` returns nil outside) |
| level | Int | any; the game limits it to −L … L |

## BesselFountainLevel (schema 1)

| Field | Type | Rule |
|---|---|---|
| schema | Int | 1 |
| id | String | slug, 1 … 64 characters |
| rings | Int | 8, 12 or 16 (R) |
| limit | Int | 1 … 3 (L) |
| pump | Int | 1 … 12 (P) |
| slots | [FountainSlot] | 1 … 4; at least one not fixed; start Σ \|level\| ≤ P |
| crowns | [FountainCrown] | 1 … R + 1; sorted by ring; one per ring |
| lids | [FountainLid] | 0 … 8; sorted by first, then last |
| budget | Int | 1 … 60 |
| hold | Int | 6 |
| certifiedImpossible | Bool | false except in negative fixtures |

Further rules: no crown on ring R excluding 0; no lid over ring R with ceiling ≤ 0; at most 1,000,000 settings of the
adjustable slots (product of |modes| · (2L + 1)); the start does not rise.

### FountainSlot

| Field | Type | Rule |
|---|---|---|
| kind | SlotKind | fixed, amplitude, full |
| modes | [Int] | strictly increasing in 1 … 5; 1 entry for fixed and amplitude, 2 … 5 for full |
| mode | Int | in modes (the start) |
| level | Int | −L … L (the start) |

### FountainCrown

ring 0 … R; low, high in −12,288 … 12,288; low ≤ high. Passed when low ≤ h(ring) ≤ high.

### FountainLid

first, last in 0 … R, first ≤ last; ceiling in −12,288 … 12,288. Touched when h(k) ≥ ceiling for some k in first …
last.

## FountainSetting

`slots: [DrumTerm]`, one per slot in slot order, fixed slots included. Heights h(k) = Σ level · D_R(mode, k).

## FountainJudgement

heights [Int] (R + 1), crowns [FountainCrownState (crown, height, passed)], lidContacts [FountainReason], pumpUsed Int,
reason FountainReason? — `crownUnmet(ring)` first in ring order, else `lidContact(lid, ring)` in lid, then ring
order. `rises` ⇔ reason == nil.

## BesselFountainState and transitions

| Field | Meaning |
|---|---|
| levelFingerprint | the level's fingerprint |
| setting | FountainSetting |
| movesSpent | 0 … budget |
| lastTick | last accepted action's tick (excluded from the state fingerprint) |
| status | playing, solved, blocked(FountainReason), failed(noMovesLeft or impossible) |

- `playing` --mode/level step--> `playing` (1 move; judgement readable).
- `playing` or `blocked` --commit--> `failed(.impossible)` if certifiedImpossible, else `solved` if it rises, else
  `failed(.noMovesLeft)` if no moves remain, else `blocked(reason)`.
- A step from `blocked` returns to `playing`.
- Any status --undo/redo--> the snapshot's status; --restart--> start setting, 0 moves, `playing` (undoable).
- `solved`, `failed` --step or commit--> rejected `levelEnded`.

## BesselFountainAction

mode(slot, direction, control, tick), level(slot, direction, control, tick), undo, redo, restart, commit (control,
tick). Control ids: "slot.<s>.mode", "slot.<s>.level", "undo", "redo", "restart", "commit".

## ActionRejected

reason: levelEnded, staleTick, unknownControl, fixedSlot, modeLocked, badDirection, budgetExhausted, levelLimit,
pumpOverrun, nothingToUndo, nothingToRedo; cue: shakeSlot, lockSlot, flashPump, flashBudget, none.

## FountainMove (puzzle contract)

slot, dial (mode or level), direction ±1. Order: adjustable slots ascending; for each, mode +1, mode −1 (full only),
level +1, level −1.
