# Data Model: R03-G20-03 — Time-Lock Labyrinth curriculum (plan; nothing here is built yet)

All values are `Sendable`, `Equatable` and integer-only except the variety record (`[String: Double]`, kept out of
the digest). Ranges come from the committed R03-G20-01 level limits and the spec band table.

## VisualCoreMath (lift)

| Item | Shape | Range / rule |
|---|---|---|
| `CellGrid.stepImage(axis:sign:under:)` | `(axis: Int, sign: Int)?` | nil unless axis ∈ {0, 1}, sign ∈ {+1, −1}; grid-size independent |
| `ShuttleStep.starts(amplitude:standingAt:afterTicks:)` | `[ShuttleStep]` | 0, 1 or 2 starts; offset ascending, +1 before −1 |

Step image table (s = sign):

| Symmetry | axis 0 | axis 1 |
|---|---|---|
| identity | (0, s) | (1, s) |
| halfTurn | (0, −s) | (1, −s) |
| mirrorRows | (0, s) | (1, −s) |
| mirrorColumns | (0, −s) | (1, s) |
| quarterTurn | (1, s) | (0, −s) |
| threeQuarterTurn | (1, −s) | (0, s) |
| transpose | (1, s) | (0, s) |
| antiTranspose | (1, −s) | (0, −s) |

## TimeLockLabyrinthCore (public)

| Type | Fields | Notes |
|---|---|---|
| `LabyrinthIdea` | `wait`, `open`, `lock`, `vigil`, `relay`, `crossfire`, `bend`, `reach`, `trio`, `cycle` | `String` raw, `CaseIterable` |
| `LabyrinthRole` | `free` "f", `locked` "l"; `isLocked` | role pattern letters |
| `LabyrinthRecipe` | columns, rows, route, gateIndices, loop, locked, sentinelPivots, sentinelAxes, sentinelAmplitudes, sentinelOffsets, sentinelDirections, hold, start, slack, idea?, note? | hidden and horizon derived, never stored |
| `LabyrinthBandShape` | name, patterns, loops, columns, rows, bent, route?, sentinels, mostSentinels, amplitudes, hold, walk, moves, slack, mostLocked, ideas, attempts | checked by the manifest |
| `LabyrinthCurriculumError` | manifest(String), shape(band:reason:), recipe(index:reason:), exhausted(band:level:rejections:), schema(Int), digest, resource | reason code "r3-g20.curriculum"; `CurriculumFillFailure`, `CurriculumStoreFailure` |
| `LabyrinthCurriculumManifest` | id, seed, shapes, authored; statics perBand 20, authoredPerBand 2, bandCount 5, maxNoteLength 80, maxIDLength 64, `standard` | seed 0x0000_ab1b_4f9f_3fee, id "time-lock-labyrinth" |
| `LabyrinthCurriculumEntry` | index, band, world, tier, slot, attempt, authored, level, target, moves, moveCount, solutionCount, work, repairs, contrast, idea?, note?, palette, variety | world = index / 10 + 1; tier = world |
| `TimeLockLabyrinthCurriculum` | id, seed, entries, rejections; statics schema 1, resourceName; `digest`, `encoded()`, `decode(_:)`, `load()` | digest line: fingerprint, move count, target line |
| `TimeLockLabyrinthCompiler` | `workBudget` 4,000,000, `maxRepairs` 8; `level(from:id:budget:)`, `generate`, `repair`, `accept`, `geometryKey`, `ideas`, `compile`, `compileBand`, `compileSlot` | mirrors `PendulumTimeglassCompiler` |

## Internal (compiler)

| Item | Purpose |
|---|---|
| `HiddenTimeline` (patterns, exit, horizon) | the traveler-alone hidden timeline |
| `travel(_:_:through:)` | route index per tick before sentinels; equals column 0 of `steps(closed, p)` |
| `closedStart`, `closedLevel` | research D3 |
| `SentinelPlacement` (pivot, axis, amplitude, offset, direction) | placement and catcher candidates |
| `TimelineCount` (count, competitor?, timelines) | the Q10 counter, at most 125 runs |
| `ProbeLevel` (built, escaping) | probe at the hidden patterns after the first listed toggle |
| `Repaired` (recipe, rounds, kinds) | catcher-then-lock rounds, at most 8 |
| `KeyImage` (columns, gates, hold, horizon, loop, route, rows, sentinels) | key payload under one symmetry |
| `Accepted` (recipe, witness, repairs, slot, attempt) | filler candidate value |

## Stored resource (`TimeLockLabyrinthCurriculum.json`)

Document keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed` (16 lowercase hex digits); per entry
`attempt`, `authored`, `band`, `contrast` ({move, reason}), `idea` and `note` (absent when nil), `index`, `level`
(the level's canonical JSON object as a `StoredJSONValue`, re-encoded with `CanonicalJSON` before
`TimeLockLabyrinthLevel.decode`), `moveCount`, `moves` (rows ["g<k>", slot]), `palette`, `repairs`, `slot`,
`solutionCount`, `target` ({"gates": [[…], …]}), `tier`, `variety`, `work`, `world` (spec Q8; corrected at
checklist, F16). Refusals D1 … D17 with P1 … P6 (spec "Stored catalog refusals").

## State transitions

Draft → (clash, placement) → probe (counter) → repair rounds (catcher, else lock) → walk start → pre-check (counter)
→ solve (R03-G20-02) → `CurriculumAcceptance.accept` → filler (key, fingerprint, ideas) → entry.
