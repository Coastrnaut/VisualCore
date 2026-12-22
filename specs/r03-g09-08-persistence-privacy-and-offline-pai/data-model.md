# Data model: R03-G09-08

## PolarWaveglassSave (schema 2, Scene) = `PuzzleSave<PolarWaveglassGame>`

| Field | Type | Rule |
|---|---|---|
| `level` | String | catalog id `pw-001` … `pw-100`; open under `progress` |
| `play` | `{aided, amplitudes, lastTick, moves, outcome, petals, twists}` | research D3, D4; canonical outcome |
| `progress` | the R03-G09-07 progress object | decodes with `PolarProgress.decode` |
| `kept` | `[{actions, level, moves}]` | sorted by level, unique, level solved, 1 … 64 actions |
| `settings` | `{clues: system/on/off, tutorial: Bool}` | exact values (shared settings form) |

- Size: at most 65,536 bytes (the shared default; `PolarWaveglassGame` declares no `maxSaveBytes`, research D8).
- Keys: exactly these; extra keys are refused.
- Refusals: `PuzzleSaveRefusal<PolarCodes>`, each with the code `r03-g09.save.<case>`: `damaged`; `tooLarge`;
  `unknownLevel(id)`; `lockedLevel(id)`; `invalidPlay`; `statusMismatch` (the outcome mismatch of the spec);
  `badSolution(id)` (strict decode only; reconciliation drops the solution instead); `badSettings`.

## Play object

| Key | Type | Rule |
|---|---|---|
| `aided` | Bool | the play's aided flag (shared) |
| `amplitudes` | [Int] | one per lens, lens order, each in its lens's `allowedAmplitudes` |
| `lastTick` | Int or `null` | `null` only at 0 moves, `open`; else ≥ `moves` − 1 (`open`), ≥ `moves` (else) |
| `moves` | Int | 0 … budget, ≥ the fewest dial steps from the start (`dialSteps`), `RingTurns.holds` (L1) |
| `outcome` | String | a canonical outcome text, valid for the setting (spec clarifications) |
| `petals` | [Int] | one per lens, lens order, each in its lens's `allowedPetals` |
| `twists` | [Int] | one per lens, lens order, each 0 … 23; a fixed twist at its start |

## Outcome text (canonical, parsed exactly)

`open` · `solved` · `impossible` · `failedCommit gateMissed:<gate>` ·
`failedCommit crestOutsideWindow:<gate>,<radius>` · `failedCommit strayCrest:<spoke>,<radius>` ·
`failedCommit shardCrossed:<shard>,<low>,<high>` (the `PolarJudgement.canonicalText` forms of R03-G09-01).

- The parser is the exact inverse of `Outcome.canonicalText` (every integer decimal, no sign, no leading zero; the
  Core's `PolarCurriculum.judgement(text:)` plus a round-trip check).
- Any other string is `invalidPlay`; a value that is not a string is `damaged`; a parsed outcome the commit rule does
  not give at that setting is `statusMismatch`.

## PolarPlayState (Core, new, public)

`levelFingerprint: String`, `setting: PolarSetting`, `moves: Int`, `lastTick: Int?`, `outcome: Outcome`;
`fingerprint` (the play's fingerprint bytes, unchanged). `PolarWaveglassPlay.state` reads it; `init?(level:
restoring:)` writes it back with empty undo and redo.

## Kept solution (shared `KeptSolution<PolarWaveglassAction>`)

- `level: String`.
- `actions: [PolarWaveglassAction]`: ticks 1 … n; the last action is a commit; at most 64 actions, and at most 15
  when honest in this catalog (budget ≤ 14 plus the commit).
- `moves: Int`: the winning state's moves.

## PolarWaveglassExperienceCore (Scene, `PuzzleExperienceCore`)

State: `session: PuzzleSession<PolarWaveglassGame>` (catalog, level id, play, progress, kept, settings, aided, trace,
ladder, watching, dropped) and `qualityTier: Int` (presentation only, 0 … 3).

Transitions (all `PuzzleSession`'s):

- Play ⇄ watching, by `watch.start` and `watch.stop`.
- `level.open` replaces the play, the trace and the ladder with a new, unaided play (the open level included).
- An accepted play action records the trace and, unless it is a commit, resets the ladder level.
- A solving commit records the progress (`unaided: !aided`) and may keep the trace's solution.

## Shared change (L1)

- VisualCoreMath: `RingTurns.holds(moves:sizes:distances:)` (research D1). Phase Prism's private `reachable` adopts
  it; Polar Waveglass uses it from the start.
