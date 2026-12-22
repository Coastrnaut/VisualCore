# Data model: R03-G10-01 — Standing Wave Garden

## StandingWaveGardenLevel (stored, schema 1)

| Field | Type | Validation (reason code `r3-g10.<code>`) |
|---|---|---|
| version | Int | 1 (`version`) |
| id | String | slug ≤ 32 (`id`) |
| width | Int | 8 … 96 (`width`) |
| walls | [Wall] | 1 … 4 (`wallCount`); each valid and spaced (`wall`) |
| beds | [Bed] | exactly walls + 1 (`bedCount`); each valid (`mode`, `amplitude`) |
| seeds | [Seed] | 1 … 12 (`seedCount`); positions 1 … width − 1 strictly increasing (`seedOrder`); −64 ≤ lo ≤ hi ≤ 64 (`window`) |
| thorns | [Thorn] | 0 … 12 (`thornCount`); seed index valid, −64 ≤ lo ≤ hi ≤ 64, no two equal (`thorn`) |
| budget | Int | 1 … 60 (`budget`) |
| certifiedImpossible | Bool | needs an adjustable dial (`impossibleFlag`) |
| (derived) settings | Int | product of adjustable domains ≤ 1,000,000 (`settings`) |

- **Wall:** `position` (start) and `allowedPositions` (sorted, distinct, containing `position`, every entry in
  2 … width − 2; for wall i > 0 its first allowed position ≥ the last allowed position of wall i − 1 + 2). Any breach
  → `wall`. A wall is adjustable when its allowed list has more than one entry.
- **Bed:** `mode` (start, 1 … 6), `allowedModes` (sorted, distinct, ⊆ 1 … 6, contains `mode`), `amplitude` (1 … 4).
  A bad start mode or allowed list → `mode`; a bad amplitude → `amplitude`. A bed's mode is adjustable when its allowed
  list has more than one entry.
- **Seed:** `position`, `lo`, `hi` (the socket).
- **Thorn:** `seed` (index into `seeds`), `lo`, `hi` (the band the seed's rise must not meet).

16 reason codes: `version`, `id`, `width`, `wallCount`, `wall`, `bedCount`, `mode`, `amplitude`, `seedCount`,
`seedOrder`, `window`, `thornCount`, `thorn`, `budget`, `impossibleFlag`, `settings`.

## GardenSetting

`walls: [Int]` (positions), `modes: [Int]` (one per bed; fixed dials at their start). Hashable; its canonical line for
digests is `w=<positions joined by ,>;m=<modes joined by ,>`.

## GardenBed (derived)

`left`, `right` (boundaries: 0, the walls, width), `length` = right − left (≥ 2), `mode`, `amplitude`.

## GardenReadout

`beds` ([GardenBed]), `places` (per seed: `.bed(index)` or `.wall(index)`), `heights` (per seed), `sweeps` (per thorn,
the closed range min(0, h) … max(0, h) of its seed's height h).

## GardenJudgement

`solved` · `seedOutsideSocket(seed, height)` · `thornSnagged(thorn, low, high)` · `impossible`. The first failure in
the order of decision 9: seeds in position order, then thorns in stored order.

## Play state

`setting`, `moves`, `tick`, `outcome` (`open`, `failedCommit(GardenJudgement)`, `solved`, `impossible`), and the
`SnapshotHistory` of (setting, moves). Transitions:

- dial step (open or after a failed commit): budget check, then the stepped setting, moves + 1, the outcome back to
  `open`; a wall step past its list's end is refused (`wallStop`), a mode step wraps;
- undo / redo: the snapshot, outcome `open`;
- restart: the start setting, moves 0, undoable (accepted even at the start);
- every accepted dial step and every restart clears the redo stack;
- commit: the judgement; solved and impossible end play (`levelEnded` afterwards).
