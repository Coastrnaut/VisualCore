# Data Model: R03-G20-04 — Time-Lock Labyrinth scene

All scene types are installed in `87294cf0d` (`TimeLockLabyrinthScene.swift`, `TimeLockLabyrinthSceneCompiler.swift`)
and were compared with this document at the reconcile (2026-12-26). Cited existing declarations were verified by grep at
`bfe6e12c8`, at analyze and at the reconcile.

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

## 2. Scene types (`TimeLockLabyrinthScene`)

- `LabyrinthPartKind: String, Sendable, CaseIterable` — `ground, route, corridors, door, dial, path, sweep, traveler,
  sentinel, cursor, verdict` (record names; raw values are the record words).
- `LabyrinthColorRole: Sendable, Equatable, CaseIterable` — one per kind (eleven: `ground, route, corridor, door, dial,
  path, sweep, traveler, sentinel, cursor, verdict`), mapped to colours by the experience only.
- `LabyrinthPathRecord` — `indices: [Int]` (route index per tick 0 … H), `cells: [Int]` (the same ticks), `waited:
  [Bool]` (ticks 1 … H; tick 0 has no step into it), computed `text`.
- `LabyrinthSentinelRecord` — `sentinel`, `offset`, `cell` at the shown tick, computed `text`.
- `LabyrinthScenePart` — `kind`, `index`, `role`, `mesh: Mesh`, `records: String`.
- `LabyrinthSceneDetail` — `tier, bevelSegments, sphereSegments, capsuleSegments, ringSegments, arcSteps, echoSegments`;
  `table` rows 0 … 3: (3,6,3,24,6,3), (2,5,3,18,4,3), (2,4,2,12,3,2), (1,3,2,8,2,2).
- `LabyrinthSceneSnapshot` — `levelFingerprint`, `patterns`, `tick`, `tier`, `detailTier` (row used), `parts`, `path`,
  `sentinels`, `verdict: String?`, `readout`, `judgement`, `vertexCount`, `drawCalls`, `boundsCentre`, `boundsRadius`,
  computed `recordsDigest`, `digest`; the records text itself is internal (`recordsText`).
- `TimeLockLabyrinthSceneError: Error, Sendable, Equatable, SceneBudgetFailure` (which includes `SceneMeshFailure`) —
  `tier(Int)`, `tick(Int)`, `patterns(reason: String)`, `budget(tier: Int, vertices: Int)`, `mesh(part: String,
  reason: String)`; `reasonCode` = `r3-g20.scene`.
- `LabyrinthSceneCache` (final class, not Sendable across threads; one per level and thread) — `init(level:)`,
  `snapshot(patterns:tick:tier:)`, `partBuilds`, `levelBuilds`; holds a `MeshCache` (256 entries, 32 MiB).
- Internal: `LabyrinthVerdict` (`escaped(tick:hold:)`, `met(tick:sentinel:cell:)`,
  `swapped(tick:sentinel:traveler:other:)`, computed `text`), `LabyrinthSceneRecords` (path, sweeps, sentinels, verdict,
  readout, judgement: one readout per snapshot) and `LabyrinthLevelMeshes` (ground, route, corridors, sweeps of one
  row).

## 3. Records (one line per part, integers only; clarification 5)

```text
ground 0 <C>,<R>,<H>
route 0 <cell>,<cell>,…                       (entry first, exit last)
corridors 0 <pivot>,<axis>,<A>;…              (one group per sentinel)
door <k> <route index>,<cell>,<1 open | 0 closed>[l]
dial <k> <slot values>[l]
path 0 <route indices 0…H, comma>|<wait flags 1…H>
sweep <j> <cells 0…H, comma>
traveler 0 <route index>,<cell>[e]            (e on the exit)
sentinel <j> <offset>,<cell>
cursor 0 <tick>,<slot>
verdict 0 escaped:<a>+<hold>  |  caught:<t>:<j>@<cell>  |  caught:<t>:<j>s@<traveler cell>,<sentinel cell>
readout <readoutHash>
judgement <canonicalText>
```

`l` marks a locked gate; the slot is the shown tick mod L. All doors come before all dials.

Records digest: SHA-256 of the record lines (no mesh digests). Scene digest: SHA-256 of `tl-scene 1\n<tier> <row>\n`,
then per part `<kind> <index> <meshDigest> <records>\n`, then the readout and judgement lines.

## 4. Cache keys

`UInt64 = kind << 56 | row << 52 | index << 48 | value` with kind 0 door (value open bit), 1 dial (pattern bits, at
most 8), 2 path (all gate bits, gate × loop + slot, at most 48 bits), 3 traveler (route index), 4 sentinel (offset + 8).
Level-only meshes per row: ground, route, corridors, sweep j, in a table keyed by the row (read by key only). Counts:
at most 45 keys per row per witness replay (tl-097), 2,151 per row over the 100 witnesses.

## 5. Probe line kinds (contract §5)

`piece` (4), `rules_bound` (4), `scene` (205: 200 curriculum + 5 fixtures), `rows_sum` (4), `largest` (4), `least`
(4), `still_scene` (5), `counterexample` (3), `cache_keys` (101), `steps` (1), `every_tick` (1), `verdicts` (1),
`bounds` (1), `gaps` (1), `memory` (1), `records_digest` (1), `counts_digest` (1), `echo_stack` (1): 343 lines; the
first test prints 241, `probeCacheAndSteps` 102 (`cache_keys`, `steps`). The formats are frozen in contracts/scene.md
§5; the values are the model's `probe.txt`, SHA-256
`fb8edeecc8257dc971519f678a7c51af354918adfe4bfb6596e3c9697b4b7d04`.

`probeListsEveryPromisedField` also compares the SHA-256 of the whole list with that value. Outside the 343:
`scene-digest` (5), `scene-compile-ms`, `replay-all-ms`, and in the still suite `still` (5) and `still-coverage` (5).

## 6. State transitions

A snapshot is immutable. `LabyrinthSceneCache.snapshot` is the only stateful call: it fills `MeshCache` entries by key
(least recently used eviction by its own counter) and builds the level-only parts once per row. The play state of
R03-G20-01 is never touched (`compilingLeavesThePlayStateUnchanged`).
