# Research: R03-G15-01 — Interference Orchard

Every fact below was read in committed source on 2026-12-22; counts come from the independent Python model of the
spec (2,304 settings of the fixture, every setting of each counterexample).

## S1. The interference sum at one spot: lift `CyclicProfile.weightedSum`

- **Decision:** lift `CyclicProfile.weightedSum(table:weights:indices:) -> Int?` into VisualCoreMath, in its own file
  `CyclicProfile+WeightedSum.swift`: Σᵢ weights[i] · table[indices[i] mod n], the index wrapped by
  `RingTurns.wrapped`, nil for an empty table, lists of unequal length or an overflow.
- **Rationale:** the copy check found the point form written by hand inside `CyclicProfile.harmonicSum`
  (`CyclicProfile+Harmonics.swift`, R03-G14-01: the inner loop sums amplitudes[i] · table[wrapped(fᵢ · x + oᵢ)]) and
  inside `SinewaveSculptorLoop` (`RingTurns.wrapped(frequency * sample + phase, count:)` read from the table). The
  orchard needs the same sum with indices k · dᵢ + 2φᵢ that do not follow one sample index, so `harmonicSum` does not
  fit: it would return 24 equal samples with every frequency 0. The orchard would be the third writer of the loop.
- **Alternatives rejected:** `harmonicSum` with frequencies 0 (24-fold work and a misleading reading); a private loop
  in the game (a third copy, against the owner's reuse ruling of 2026-12-03). `harmonicSum` itself is not rewritten
  onto the new function in this feature: R03-G14-01 is held on the owner's step and its pins are taken on its code as
  committed; the adoption is recorded for the next feature that touches that file.

## S2. Travel distance: lift `GridPoint.manhattanDistance(to:)`

- **Decision:** lift `GridPoint.manhattanDistance(to:) -> Int?` (|Δx| + |Δy| + |Δz|, nil on overflow) into
  VisualCoreMath in its own file `GridPoint+Distance.swift`; the orchard's cells are `GridPoint(x:y:z: 0)`.
- **Rationale:** no public distance exists. `GridGraph.estimate(to:)` (VisualCoreSimulation) computes dx + dy on node
  indices and keeps it inside a closure; `ChronoConstellatorLevel` (round two) writes `abs(ar − br) + abs(ac − bc) == 1`
  by hand for adjacency; `CellGrid` documents Manhattan distance 1 for its pairs. The orchard would be another writer.
  `GridPoint` already carries the shared integer cell (R03-G04-01), so the distance belongs on it.
- **Alternatives rejected:** a two-dimensional helper on `CellGrid` (works on indices, so the orchard would convert
  cells to indices and back); Chebyshev or squared Euclidean distance (clarification 1: 2 or 210 solving settings on
  the fixture). `GridPoint.swift` keeps its single writer: the extension goes in its own file.

## S3. Settings, constraint form and product search

- **Decision:** a variable per turnable emitter, domain 48, value 12 · power + phase; `firstViolation` judges only a
  full prefix (every intensity depends on every emitter) and returns the smallest violated constraint (0 a scorched
  spot, 1 an unlit growth spot, 2 a woken dormant spot), nil exactly when the setting solves.
- **Model counts (ProductSearch work = 1 + 48 + 48² for two variables, 1 + 48 for one):**
  - fixture `r03-g15-fx-small`: 2,353 units, dead ends 1,485 on constraint 0, 640 on 1, 178 on 2; one solution
    [27, 30];
  - `r03-g15-cx-scorch`: 49 units, 3 on constraint 0, 45 on 1, no solution;
  - `r03-g15-cx-delay`: 49 units, 4 on constraint 0, 43 on 1, one solution [45];
  - `r03-g15-cx-off`: 49 units, 19 on constraint 0, 17 on 1, 0 on 2, twelve solutions [0] … [11].
- **Alternatives rejected:** a partial-prefix bound (no sound bound: a later emitter can add or cancel any amount).

## S4. Certification with the shared validator

- **Decision:** `PuzzleLevel` with uniqueness `.goal`, maxLength 8 (the fixture's budget). The model gives the
  fixture's shortest witness 4 steps with 12 shortest sequences, farthest setting 17 steps, and 1,152 settings within
  8 steps. `PuzzleValidator` saturates its solved and path counts at 2 and stops at maxLength, so it reports shortest
  4, one solved setting and 2 shortest paths; its explored count is read from the first host run and compared with the
  model's breadth-first count at maxLength 8 (R03-G14-01 lesson U1: explored is the search depth's count, not the
  whole space).

## S5. Digests and hashes

- **Decision:** the readout hash is the SHA-256 of a fixed text (contract §Readout hash) through `StableHash`; the
  judgement digest is `ReachableDigest.sha256(from:limit: 4096 …)` over the settings in breadth-first order, nil above
  4,096 settings (more than 2 turnable emitters), as in R03-G14-01.
- **Pins:** the fingerprints, readout hash and judgement digest are predicted by the Python model from the contract's
  canonical bytes before the first build, then pinned after two agreeing host runs (RECORD pins record an Issue, so a
  first run fails on purpose), and repeated on both simulator runtimes once the owner's Developer Tools step is done.

## S6. Independent model

`.autonomy/private/lead-scripts/g1501/` (not committed: private lead scripts) holds the cosine table, the Manhattan
distance, the intensity, the verdict with switchable scorch and delay rules, the settings enumeration and the
breadth-first search. The tests carry their own plain-loop evaluation (no call to the lifted functions) for the
independent comparison of SC-R03G1501-004.

## S7. CI group

- **Decision:** `InterferenceOrchard` joins round-three host group c (core-only targets of R03-G08 … R03-G14).
- **Rationale:** group c holds only core targets; its local mirror run at R03-G14-01 took about 4 minutes. Groups a
  and b carry the full games' scene suites.

## Stale assumptions to verify before implement

- `CanonicalJSON` bytes for nested integer arrays (`[[x, y]]` cells) match the Python model's predicted encoding.
- `PuzzleValidator`'s explored count at maxLength 8 (read from the first run, never assumed).
- Developer Tools access is still disabled (`DevToolsSecurity -status`); simulator runs stay held until it is enabled.
