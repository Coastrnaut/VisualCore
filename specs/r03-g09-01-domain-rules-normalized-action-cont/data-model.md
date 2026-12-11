# Data model: R03-G09-01 — Polar Waveglass

## PolarWaveglassLevel (stored, schema 1)

| Field | Type | Validation (reason code `r3-g09.<code>`) |
|---|---|---|
| version | Int | 1 (`version`) |
| id | String | slug ≤ 32 (`id`) |
| base | Int | 1 … 255 (`base`) |
| lenses | [Lens] | 1 … 4 (`lensCount`); each valid (`petals`, `amplitude`, `twist`, `allowed`) |
| gates | [Gate] | 1 … 12 (`gateCount`); spokes 0 … 23 strictly increasing (`gateOrder`); 1 ≤ lo ≤ hi ≤ 511 (`window`) |
| shards | [Shard] | 0 … 24 (`shardCount`); sector 0 … 23, 1 ≤ lo ≤ hi ≤ 511, distinct (`shard`) |
| budget | Int | 1 … 60 (`budget`) |
| certifiedImpossible | Bool | needs an adjustable dial (`impossibleFlag`) |
| (derived) radius floor | Int | base − 16 · Σ largest allowed amplitude ≥ 1 (`radius`) |
| (derived) settings | Int | product of adjustable domains ≤ 1,000,000 (`settings`) |

- **Lens:** `petals` (start, 1 … 6), `allowedPetals` (sorted, distinct, ⊆ 1 … 6, contains `petals`), `amplitude`
  (start, 1 … 4), `allowedAmplitudes` (sorted, distinct, ⊆ 1 … 4, contains `amplitude`), `twist` (start, 0 … 23),
  `twistAdjustable` (Bool). `petals`, `amplitude`, `twist` out of range → that code; an allowed list that is unsorted,
  repeats, leaves its range or misses the start → `allowed`. A dial is adjustable when its allowed list has more than
  one entry (twist: when `twistAdjustable`).
- **Gate:** `spoke` (0 … 23), `lo`, `hi`.
- **Shard:** `sector` (0 … 23; the segment from spoke sector to spoke sector + 1 mod 24), `lo`, `hi`.

17 reason codes: `version`, `id`, `base`, `lensCount`, `petals`, `amplitude`, `twist`, `allowed`, `gateCount`,
`gateOrder`, `window`, `shardCount`, `shard`, `radius`, `budget`, `impossibleFlag`, `settings`.

## PolarSetting

`petals: [Int]`, `amplitudes: [Int]`, `twists: [Int]` (one per lens, fixed dials at their start). Hashable; its
canonical line for digests is `p=<petals joined>;a=<amplitudes joined>;t=<twists joined>`.

## PolarReadout

`radii` (24 Ints), `crests` (ascending spokes), `sweeps` (one closed range per shard, in shard order).

## PolarJudgement

`solved` · `gateMissed(gate)` · `crestOutsideWindow(gate, radius)` · `strayCrest(spoke, radius)` ·
`shardCrossed(shard, low, high)` · `impossible`. The first failure in the order of decision 8: gates in order (missed,
then outside window), then stray crests by spoke, then shards in stored order.

## Play state

`setting`, `moves`, `tick`, `outcome` (`open`, `failedCommit(PolarJudgement)`, `solved`, `impossible`), and the
`SnapshotHistory` of (setting, moves). Transitions:

- dial step (open or after a failed commit): budget check, then the stepped setting, moves + 1, the outcome back to
  `open`;
- undo / redo: the snapshot, outcome `open`;
- restart: the start setting, moves 0, undoable (accepted even at the start);
- every accepted dial step and every restart clears the redo stack;
- commit: the judgement; solved and impossible end play (`levelEnded` afterwards).
