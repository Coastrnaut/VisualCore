# Research: R03-G17-01 — Photon Orchard

Every fact below was read in committed source on 2026-12-23; counts come from the independent Python model of the
spec (216 settings of the fixture, every setting of each counterexample).

## S1. The six axis directions: lift `LatticeAxis`

- **Decision:** lift `LatticeAxis` into VisualCoreMath in its own file `LatticeAxis.swift`: an `Int`-backed enum of
  the six axis directions of the integer lattice in the fixed order +x, +y, +z, −x, −y, −z (raw values 0 … 5), with
  `unit` (the one-cell offset as a `GridPoint`), `opposite` ((raw + 3) mod 6), `turned(by:)` (one dial step through
  the order, wrapping, through the shared `RingTurns.stepped(_:direction:count: 6)`) and `name` ("+x" … "−z" in ASCII,
  `+x` … `-z`).
- **Rationale:** the copy check (2026-12-23, `grep` over `Packages/ExperiencesRound0{2,3}` and
  `Packages/VisualCore/Sources` for unit offsets, `dz` and axis names) found no integer axis type: Phase Prism's and
  Color Alchemy Spires' scene compilers build `Vec3(1, 0, 0)` axes for drawing, Ripple Clockwork's compiler adds a
  spec's own `axis` offset to a `GridPoint`, and `GridGraph` is two-dimensional with four or eight neighbours. A
  lattice of cells stepped along six directions is game-free and is the kind of helper the owner's ruling of
  2026-12-03 places in VisualCore; a second 3D lattice game (and Photon Orchard's renderer, picking and compiler)
  would otherwise write the same table again.
- **Alternatives rejected:** a private enum in the game (against the reuse ruling); `Vec3` directions (floating point
  in the truth); a 26-neighbour type (no rule here moves diagonally).

## S2. One step of a lattice point, and the box test: lift into `GridPoint+Lattice.swift`

- **Decision:** lift `GridPoint.stepped(along: LatticeAxis) -> GridPoint?` (the neighbouring point one cell along the
  axis; nil when a coordinate would overflow `Int`) and `GridPoint.isInside(size: GridPoint) -> Bool` (0 ≤ x < size.x,
  0 ≤ y < size.y, 0 ≤ z < size.z; false for every non-positive side) into VisualCoreMath in their own file, so
  `GridPoint.swift` and `GridPoint+Distance.swift` keep their writers.
- **Rationale:** a beam advances one cell and leaves the lattice when the box test fails; both are one line each in
  the game but the same lines in every lattice game, and the overflow guard is the part a copy would forget.
- **Alternatives rejected:** a `GridBox3` type (one more public type for a test the size already expresses); stepping
  by adding `unit` by hand in the game (overflow unchecked).

## S3. Beams, fruits and the judgement

- **Decision:** a beam starts at its emitter's cell with its direction and hue and repeats: step one cell along its
  direction (`stepped(along:)`); outside the lattice (`isInside` false) it is lost (`out`); an empty cell is passed; a
  leaf or an emitter ends it lost (`leaf`, `emitter`); a fruit ends it, arriving with its hue; a prism sets
  hue = hue.adding(shift) and direction = the prism's current direction, then the loop key (prism, direction, hue) is
  checked: a key seen before ends it lost (`loop`). The fruits' arrivals give ripe (≥ 1 arrival, all of the target
  hue), dark (none) or bruised (any other hue); the judgement is solved when every fruit is ripe and no beam is lost.
- **Bound:** each prism entry adds a new key or ends the beam, so a trace enters at most 8 × 6 × 12 = 576 prisms and
  walks at most 5 cells per entry (sides ≤ 5): at most 2,885 cells per beam, 11,540 per judgement.
- **Rationale:** the spec's decisions 1 … 4 and the five clarifications; all integer.

## S4. Settings, constraint form and product search

- **Decision:** one variable per turnable prism (prism order), domain 6, value the direction's raw value. A beam is
  decided when its trace ends before it enters an undecided prism (pinned prisms and decided prisms are followed). The
  constraint form judges decided beams only: 0 a decided lost beam, 1 a decided beam arriving at a fruit with another
  hue, 2 a dark fruit once every beam is decided; it returns the smallest violated constraint. A decided beam's trace
  never changes when later variables are fixed, so a refuted prefix has no solving completion; a full prefix is
  refuted exactly when the setting fails.
- **Model counts** (`ProductSearch` work counts the root and every assignment visited; soundness checked over every
  prefix of every setting of the four levels):
  - fixture `r03-g17-fx-small` (variables prisms 0, 1, 2): 19 units, 13 dead ends on constraint 0, 2 on 1, none on 2;
    one solution [1, 2, 5];
  - `r03-g17-cx-twin` (prism 0): 7 units, 5 dead ends on 0 and 1 on 1; no solution;
  - `r03-g17-cx-stop` (prism 0): 7 units, 5 on 0; one solution [4];
  - `r03-g17-cx-loop` (prism 0): 7 units, 5 on 0; one solution [0].
- **Alternatives rejected:** judging full settings only (19 against 259 units on the fixture: the source asks for
  propagation); refuting a fruit as dark before every beam is decided (unsound: an undecided beam may still reach it).

## S5. Certification with the shared validator

- **Decision:** `PuzzleLevel` with uniqueness `.goal`, maxLength 10 (the fixture's budget). The model gives the
  shortest witness 5 steps with 30 shortest sequences, the farthest setting 9 steps and all 216 settings within 10
  steps. `PuzzleValidator` saturates its solved and path counts at 2, so it reports shortest 5, one solved setting and
  2 shortest paths (the tests count the 30 themselves); its explored count is read from the first host run and
  compared with the model's breadth-first count (R03-G14-01 lesson U1).

## S6. Digests and hashes

- **Decision:** the readout hash is the SHA-256 of a fixed text (contract §Texts) through `StableHash`; the judgement
  digest is `ReachableDigest.sha256(from:limit: 4096 …)` over the settings in breadth-first order (6⁴ = 1,296 at
  most, always inside the limit; nil would mean a bug).
- **Pins:** predicted by the Python model from the contract's canonical bytes before the first build, pinned after two
  agreeing host runs (RECORD pins record an Issue, so a first run fails on purpose), repeated on both simulator
  runtimes once the owner's Developer Tools step is done.

## S7. Independent model

`.autonomy/private/lead-scripts/g1701/` (private lead scripts, not committed) holds the trace, the verdict with
switchable any-one-beam, pass-through, loops-allowed, lost-beams-allowed and straight-back-lost rules, the settings
enumeration, the breadth-first search and the product search above. The tests carry their own plain-loop evaluation
(offsets written as literal triples, no call to `LatticeAxis` or the kernel) for the independent comparison of
SC-R03G1701-004.

## S8. CI group

- **Decision:** `PhotonOrchard` joins round-three host group c (core-only targets of R03-G08 … R03-G16).
- **Rationale:** group c holds only core targets; groups a and b carry the full games' scene suites. Group c's
  ci-mirror took 4 minutes with nine games at R03-G16-01; a tenth core target of about 70 short tests stays far inside
  the job timeout.

## Stale assumptions to verify before implement

- `CanonicalJSON` bytes for the level's nested integer arrays (cells as `[x, y, z]`) match the model's predicted
  encoding.
- `PuzzleValidator`'s explored count at maxLength 10 (read from the first run, never assumed).
- `ProductSearch` asks `violated` at the root too (its documentation, read 2026-12-23): a level whose pinned prisms
  already lose a beam is refuted at the root with work 1.
- `RingTurns.stepped(_:direction:count:)` accepts direction ±1 on count 6 and wraps (read 2026-12-23).
- Developer Tools access is still disabled (`DevToolsSecurity -status`); simulator runs stay held until it is enabled.
