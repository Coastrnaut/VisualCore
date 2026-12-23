# Research: R03-G18-01 — Wavefront Weaver

All facts below were read in committed code on 2026-12-23; numbers come from the independent Python model of the
same day (S7). Decisions follow the spec's decisions 1 … 7 and its five clarifications.

## S1. The travel index: lift `CyclicProfile.travelIndex`

- **Decision:** add `CyclicProfile.travelIndex(waveNumber:distance:offset:) -> Int?` (k · d + o, nil on overflow) in
  `Packages/VisualCore/Sources/VisualCoreMath/CyclicProfile+Travel.swift`, with `CyclicProfileTravelTests.swift`, an
  API-baseline line and a README row.
- **Rationale:** the copy check of the seventeen round-three cores found one copy of this arithmetic:
  Interference Orchard's private `tableIndex` (`InterferenceOrchardField.swift`, k · d + 2 · phase with
  `multipliedReportingOverflow` and `addingReportingOverflow`). Wavefront Weaver needs the same overflow-checked
  index (k = 12 / λ, o = φ), so it is the second user (owner ruling 2026-12-03). No other helper is copied:
  `manhattanDistance`, `stepped(along:)`, `isInside(size:)`, `LatticeAxis`, `cosineTable`, `weightedSum`,
  `RingTurns` and `DialTurn` already exist; the lattice-cell index (x fastest) appears in no other core
  (`grep` for `cellIndex`, `x-fastest`, `linearIndex` found nothing), so it stays in the game.
- **Alternatives:** keep the arithmetic private (rejected: a second copy); also rewrite Interference Orchard now
  (rejected: its gate waits on simulator checks and its pins would need re-proof; it may adopt the function later).

## S2. Nodes and the judgement

- **Decision:** a cell's arrivals are `RingTurns.wrapped(travelIndex(k, d, φ), count: 12)`; its intensity is
  `CyclicProfile.weightedSum(table: cosineTable, weights: [1, …], indices: arrivals)`; a node has every arrival 0
  (clarification 1). The judgement lists targets that are not nodes (`missing`) and forbidden cells that are
  (`burning`); a certified level judges `impossible` before the field (as in the earlier kernels).
- **Rationale:** exact integers; the cosine table at 12 steps and scale 8 is [8, 7, 4, 0, −4, −7, −8, −7, −4, 0, 4, 7]
  (`CyclicProfile.swift`, no rounding tie at these values), whose only entry equal to 8 is index 0, so "intensity =
  8 · sources" and "every arrival 0" agree; the readout keeps both for the renderer's heightfield.
- **Alternatives:** equal arrivals, a threshold on intensity, Euclidean distance (all rejected with counts in the
  spec's clarifications).

## S3. Moves and reachable states

- **Decision:** `moves` lists per source in index order its free axis moves (`LatticeAxis` order, target cell inside
  the lattice, no rock, no source) and then its two turns (+1, −1); `applied` returns nil for anything else.
- **Rationale:** the order is fixed so the digest, the puzzle and play agree. The fixture has 3,264 reachable states,
  the farthest 16 steps away, 2,680 within the budget of 10; the only woven state is 4 steps away by 6 shortest
  sequences (two +y moves and two +1 turns of source 1, in any order).

## S4. Constraint form and product search

- **Decision:** variables per source in index order: its cell index (if movable, domain = cell count) and its phase
  (if tunable, domain 12); constraints 0 (rock or shared cell), 1 (a target some decided source reaches out of phase),
  2 (a forbidden cell every source reaches in phase, all decided), as in the contract.
- **Rationale:** a decided source never changes when later variables are fixed, and each constraint only grows as
  sources are decided, so a refuted prefix has no woven completion (prefix-sound). The model's odometer search,
  mirroring `ProductSearch.run` (root counted, one unit per node):

  | Level | Domain sizes | Work | Dead ends (constraint: count) | Solutions |
  |---|---|---|---|---|
  | `r03-g18-fx-small` | [18, 18, 12] | 253 | 0: 25, 1: 207 | [9, 8, 0] |
  | `r03-g18-cx-parity` | [3, 12] | 40 | 1: 36 | none |
  | `r03-g18-cx-coherence` | [12, 12] | 25 | 1: 22 | [11, 11] |
  | `r03-g18-cx-wrap` | [12] | 13 | 1: 11 | [11] |

  The tests repeat these numbers and compare `firstViolation` with brute force over every full assignment.

## S5. Certification with the shared validator

- **Decision:** `PuzzleLevel` with uniqueness `.goal` and maxLength 10 (the budget) for the fixture.
- **Rationale:** `PuzzleValidator` saturates its path and solved-state counts at 2, so it reports shortest 4, one
  solved state and 2 shortest paths (the tests count the 6 themselves); its explored count depends on maxLength and
  is read from the first host run (lesson of R03-G10-01 … R03-G17-01).

## S6. Digests and hashes

- **Decision:** the readout hash and judgement digest of the contract; `ReachableDigest.sha256(from:limit:line:
  successors:)` with limit 4,096; fingerprints via `CanonicalJSON` and `StableHash.sha256Hex`.
- **Rationale:** the same shapes as the earlier kernels; all are predicted by the model before the first build and
  pinned after two agreeing host runs.

## S7. Independent model

`.autonomy/private/lead-scripts/g1801/` (private): `model.py` (taxicab distances, its own cosine values, breadth-first
search over states), `fx.py` (the fixture and counterexamples), `cons.py` (the constraint form and an odometer search).
It found the fixture by random search over 3 × 3 × 2 lattices with λ = 3 (one woven state, 4 … 6 steps away) and
checked each clarification's alternative (spec §Clarifications).

## S8. CI group

`WavefrontWeaver` joins the round-three host group c filter in `.github/workflows/ci.yml` (currently ending
`|InterferenceOrchard|ColorVaults|PhotonOrchard`), with a comment line, as R03-G15-01 … R03-G17-01 did.

## Stale assumptions to verify before implement

- `CyclicProfile.cosineTable(steps: 12, scale: 8)` returns the table above (the test pins it).
- `ProductSearch.run` counts the root as one unit of work (`ProductRefutation.swift`).
- `PuzzleValidator`'s explored count for maxLength 10 (read from the first run).
- The CI filter line still ends with `PhotonOrchard` when the task runs.
