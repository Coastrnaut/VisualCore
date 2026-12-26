# Data Model: R03-G20-04 — Time-Lock Labyrinth scene

All types are proposed (none exists at `bfe6e12c8`; `git grep -w` finds none of the names). Cited existing
declarations were verified by grep at `bfe6e12c8`.

## 1. Inputs (existing, R03-G20-01 … 03)

| Type | Fields used | Source |
|---|---|---|
| `TimeLockLabyrinthLevel` | `columns`, `rows`, `route`, `gateIndices`, `gatePatterns`, `loop`, `locked`, sentinel fields, `hold`, `horizon`, `certifiedImpossible`, `fingerprint`, `startPatterns`, `startShuttle`, `corridor`, `sentinelCell` | Level.swift:176 … :439 |
| `LabyrinthPatterns` | `gates`, `isOpen`, `line` | Level.swift:121, :135, :144 |
| `LabyrinthTick` | `routeIndex`, `cells`, `waited`, `contact` | Run.swift:59 … :71 |
| `LabyrinthJudgement` | `escaped(tick)`, `caught(tick, sentinel)`, `canonicalText` | Run.swift:86, :100 |
| `TimeLockLabyrinthRun` | `readout`, `judge`, `physicalJudge`, `applied`, `readoutHash` | Run.swift:155 … :282 |
| `TimeLockLabyrinthPuzzle.isBoard` | reason order | Puzzle.swift:67 |
| `LabyrinthCurriculumEntry` | `level`, `target`, `moves` | Curriculum.swift:524 … :544 |

## 2. Scene types (proposed, `TimeLockLabyrinthScene`)

- `LabyrinthPartKind: String, CaseIterable` — `ground, route, corridors, door, dial, path, sweep, traveler, sentinel,
  cursor, verdict` (record names; raw values are the record words).
- `LabyrinthColorRole: CaseIterable` — one per kind (eleven), mapped to colours by the experience only.
- `LabyrinthPathRecord` — `indices: [Int]` (route index per tick 0 … H), `cells: [Int]`, `waited: [Bool]` (tick 0
  false).
- `LabyrinthSentinelRecord` — `sentinel`, `offset`, `cell` at the shown tick.
- `LabyrinthScenePart` — `kind`, `index`, `mesh: Mesh`, `role`, `records: String`, `vertexCount`.
- `LabyrinthSceneDetail` — `bevelSegments, sphereSegments, capsuleSegments, ringSegments, arcSteps, echoSegments`;
  `table` rows 0 … 3: (3,6,3,24,6,3), (2,5,3,18,4,3), (2,4,2,12,3,2), (1,3,2,8,2,2).
- `LabyrinthSceneSnapshot` — `levelFingerprint`, `patterns`, `tick`, `tier`, `detailTier` (row used), `parts`, `path`,
  `sentinels`, `verdict: String?`, `readout`, `judgement`, `records`, `vertexCount`, `drawCalls`, `boundsCentre`,
  `boundsRadius`, computed `recordsDigest`, `digest`, `text`.
- `TimeLockLabyrinthSceneError: Error, Equatable, SceneBudgetFailure, SceneMeshFailure` — `tier`, `tick`,
  `patterns(reason: String)`, `budget`, `mesh(MeshError)`; `reasonCode` = `r3-g20.scene`.
- `LabyrinthSceneCache` (final class, not Sendable across threads; one per level and thread) — `init(level:)`,
  `snapshot(patterns:tick:tier:)`, `partBuilds`, `levelBuilds`; holds a `MeshCache` (256 entries, 32 MiB).

## 3. Records (one line per part, integers only; clarification 5)

```text
ground 0 <C>,<R>,<H>
route 0 <cell>,<cell>,…            (entry first, exit last)
corridors 0 <j>:<axis>,<cells…>;…
door <k> <cell>,<open 0|1>,<slot>[l]
dial <k> <pattern bits>[l]
path 0 <index list>|<wait bits 1…H>
sweep <j> <cell list 0…H>
traveler 0 <tick>,<index>,<cell>[x]   (x on the exit)
sentinel <j> <tick>,<offset>,<cell>
cursor 0 <tick>,<slot>
verdict 0 escaped:<a>+<hold>  |  caught:<t>:<j>[s]@<cell>[,<cell>]
readout <readoutHash>
judgement <canonicalText>
```

Records digest: SHA-256 of the record lines (no mesh digests). Scene digest: SHA-256 of `tl-scene 1\n<tier> <row>\n`,
then per part `<kind> <index> <meshDigest> <records>\n`, then the readout and judgement lines.

## 4. Cache keys

`UInt64 = kind << 56 | row << 52 | index << 48 | value` with kind 0 door (value open bit), 1 dial (pattern bits, at
most 8), 2 path (all gate bits, gate × loop + slot, at most 48 bits), 3 traveler (route index), 4 sentinel (offset + 8).
Level-only meshes per row: ground, route, corridors, sweep j (array index row). Counts: at most 45 keys per row per
witness replay (tl-097), 2,151 per row over the 100 witnesses.

## 5. Probe line kinds (contract §5)

`piece` (4), `rules_bound` (4), `scene` (205: 200 curriculum + 5 fixtures), `rows_sum` (4), `largest` (4), `least`
(4), `still_scene` (5), `counterexample` (3), `cache_keys` (101), `steps` (1), `every_tick` (1), `verdicts` (1),
`bounds` (1), `gaps` (1), `memory` (1), `records_digest` (1), `counts_digest` (1), `echo_stack` (1): 343 lines; the
first test prints 241, `probeCacheAndSteps` 102.

## 6. State transitions

A snapshot is immutable. `LabyrinthSceneCache.snapshot` is the only stateful call: it fills `MeshCache` entries by key
(least recently used eviction by its own counter) and builds the level-only parts once per row. The play state of
R03-G20-01 is never touched (`compilingLeavesThePlayStateUnchanged`).
