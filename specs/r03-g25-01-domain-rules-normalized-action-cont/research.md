# Research: R03-G25-01 — Geode Locksmith

All facts below were read in committed code on 2026-12-23; numbers come from the independent Python model of the
same day (S7). Decisions follow the spec's decisions 1 … 9 and its five clarifications.

## S1. Copy check: lift the axial hexagonal cell into VisualCoreMath

- **Decision:** add `HexCell` to VisualCoreMath (`HexCell.swift`): an axial pair (q, r) with its text `q.r`,
  row-major order (`<`), the sixth-turn `rotated(by:)` ((q, r) → (−r, q + r) per turn, turns wrapped by
  `RingTurns.wrapped`), `distance` from the core (max(|q|, |r|, |q + r|)), the six `directions` in ring order (1, 0)
  (0, 1) (−1, 1) (−1, 0) (0, −1) (1, −1), `neighbours()` in that order and `ring(_:)`, the cells at a distance,
  row-major. `SnowflakeFoundryCell` becomes `public typealias SnowflakeFoundryCell = HexCell`; Geode Locksmith uses
  `HexCell` directly.
- **Rationale:** `SnowflakeFoundryCell` (`SnowflakeFoundry/Core/SnowflakeFoundryLevel.swift`) already holds q, r,
  `text`, `rotated()` and the row-major `<`, and `SnowflakeFoundryMould.ring` the six directions; Geode Locksmith
  needs all of them plus the distance and the rings. `grep` for Hex in `Packages/VisualCore/Sources` finds no type;
  `CellGrid` is square and `WallpaperLattice.hexagonal` is a Double basis. The owner's ruling of 2026-12-03 says a
  helper a second game would copy is lifted. The alias keeps every Snowflake name, its `Codable` keys (`q`, `r`), its
  text and its order, so none of its 22 pins can change; its 71 host tests re-run (`snowflake-core`).
  `SnowflakeFoundryMould.ring` and its `neighbours` stay as public API of that game; they are not changed here.
- **Alternatives:** a private `GeodeLocksmithCell` (rejected: the copy the ruling forbids); moving Snowflake's
  growth or mould into VisualCore (rejected: game rules, one consumer).

## S2. Geode, cut and the judgement

- **Decision:** ring k (1 … R) of a level is the crystal cells at distance k; ring k's placed crystals at turn t are
  each crystal `rotated(by: t)`. The cut is normal n (index into (1, 0) (1, 1) (0, 1) (−1, 0) (−1, −1) (0, −1)) and
  offset d; a cell is on its side when `HalfSpace.isStrictlyInside(GridPoint(x: q, y: r, z: 0), planes:
  [HalfSpace(a: n.a, b: n.b, c: 0, d: d + 1)])` (strictly below d + 1 is at most d on integer cells), the query
  lifted at R03-G23-01. The key is the placed crystals on the cut's side, row-major. The judgement: the first target
  cell (row-major) not in the key gives `missing(cell)`; else the first key cell outside the target gives
  `excess(cell)`; else `solved`.
- **Rationale:** the state holds only R turns and the cut; everything else is recomputed (at most 36 cells).
- **Alternatives:** wrapping offset, free-set edits, excess first, a whole-geode turn, a core crystal (all rejected
  at clarify with the model's counts).

## S3. The readout

- **Decision:** the readout holds the placed crystals per ring (row-major), the key, the target and the physical
  judgement; the hash covers the ring count, the stored crystals, the state, each ring's placed crystals, the cut,
  the key, the target and the judgement (contract §Texts).
- **Rationale:** the renderer turns each shell separately, so the hash fixes every ring, not only the key.

## S4. Constraint form

- **Decision:** the variables are, in order, the cut's normal (domain 6), its offset (domain 2R + 1, value i meaning
  d = i − R) and the free rings from the inside out (domain 6 each); locked rings keep their stored turns. A prefix
  shorter than 2 violates nothing. Once the cut is fixed: constraint 0 (no target cell is missing) is violated when a
  target cell lies off the cut's side, or lies on a fixed ring (locked, or assigned by the prefix) whose placed
  crystals do not include it; constraint 1 (no excess crystal) when a fixed ring places a crystal on the cut's side
  outside the target. `constraintCount` is 2; `firstViolation` on a full assignment is 0 for `missing`, 1 for
  `excess`, nil for `solved`.
- **Rationale:** each violation depends only on fixed variables, so no completion repairs it; on a full assignment
  every ring is fixed and the two constraints are exactly "nothing missing" and "nothing in excess". The model checked
  agreement with brute force on every full assignment and soundness on every prefix of all ten fixed levels: on the
  fixture 1,271 of the 1,297 prefixes are refuted. The `ProductSearch` work counts are read from the first host run,
  not predicted.

## S5. Certification

- **Decision:** `PuzzleLevel` uniqueness `.goal` with maxLength 4 on the fixture: exactly one state (`43/2/1`)
  solves, 4 edits away by 12 shortest sequences, so the certificate is `valid` with shortest 4 and one solved state.
- **Rationale:** `PuzzleValidator` saturates its solved-state and shortest-path counts at 2, so it reports 1 solved
  state and 2 shortest paths; `.solution` does not hold (12 sequences). Its explored count is read from the first
  host run. The largest move count is 2R + 4 = 10 on an R = 3 level with no lock, under the default branching bound
  of 64.

## S6. Shared pieces used (read in committed code)

`HalfSpace`, `HalfSpace.isStrictlyInside(_:planes:)`, `GridPoint`, `RingTurns.wrapped(_:count:)`,
`StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)` (nil once more than `limit` states are
seen), `CanonicalJSON`, `CurriculumText.isSlug`, `SnapshotHistory`, `PuzzleRules`, `PuzzleLevel`,
`PuzzleValidator.certify`, `ProductSearch.run`, `RefutationChecker.verify`, `ReasonCodedError` — the signatures
Snowflake Foundry (R03-G24-01) uses — and the new `HexCell`.

## S7. Independent model and pins

`.autonomy/private/lead-scripts/g2501/` (private, never committed): `model.py` (cells, turns, the cut, keys,
judgement, moves, breadth-first counts), `levels.py` (the ten fixed levels) and `pins.py` (validation, canonical
bytes, readout text, digest, constraint soundness). Predicted before the first build:

| Pin | Value |
|---|---|
| fingerprint `r03-g25-fx-small` | `ed55e530990641e882eab00deedc3b03572a938b09b78c435ea14ab05da367c1` |
| fingerprint `r03-g25-cx-mass` | `9b14d993a579bb775cf9c9e63cbf94e3024c0b3a93d4a64eca386b8d9f09ac2d` |
| fingerprint `r03-g25-cx-shape` | `74f063628f6f0ff214187c7454431248f4691108a4e5e85a4528d256161a63c5` |
| fingerprint `r03-g25-cx-cleave` | `0f8eb52e46cca980f128d139518ac9dffeda56d92070b82201892af614f15eec` |
| fingerprint `r03-g25-solo` | `bb3d43ffc4bdcdfecc120b9aadb6bcc14a67d5a995706c68b80b676af52ec8e7` |
| fingerprint `r03-g25-locked` | `53b292fd3c1dec1899c6a4fd03d1907b3496f42d0143d85864aa8dbe06be7c26` |
| fingerprint `r03-g25-plain` | `3f0f5d09094d00042387e6f82cfd8979f0c30f272a9233893cd391769478b61e` |
| fingerprint `r03-g25-deep` | `8548d8fcd228b1e375b7ef89d9fadce6f9d57f8c7f1c0a09646b7705ba3589b9` |
| fingerprint `r03-g25-wide` | `291a79b74e569c2ca88f7d9fe8e1f1cb9e3bc788546c455524b1fdbbfaf077bd` |
| fingerprint `r03-g25-tight` | `864d147774d78b52db958e9e72d2c2c8e48ac2bd374dd4c4a58ba613e4333a8b` |
| readout hash, fixture start `51/1/1` | `dce7103bb007c354bd868c463e7c080069806ad05a8551816a56cafe59011aac` |
| readout hash, fixture solution `43/2/1` | `c28f5afb0eb0482150ce7ad7a7349ab590f57436c3ea3aaf000cb3eb98a01c34` |
| readout hash, fixture excess `43/1/1` | `b8d0269b325177e769608f872c281782b9deab2daf5cc60f6ad01f0a58e0ad7a` |
| judgement digest, `r03-g25-fx-small` | `2a673e0a83bdc96766318ad705fef6f60ed085a894f8d712c254d539eccae97b` |
| judgement digest, `r03-g25-cx-mass` | `fb6f05cdc0b0e159a4a1d458484fd639ea411c608a3ab5ca558ff0bbeadf24c4` |
| judgement digest, `r03-g25-cx-shape` | `19f5e159dac144f786778b8e20d2aebd076e69b0343b0f6e70cfa453f977b682` |
| judgement digest, `r03-g25-cx-cleave` | `4dd8f6731dba03600f5868047cebec8e510fb2d082df818ce4370b5a1285b5c1` |
| judgement digest, `r03-g25-solo` | `068220903c52d1f12bacba17ca8c1296fd99fdea78301c94348800de6b1e9b00` |
| judgement digest, `r03-g25-locked` | `000fb1b691f1772ee5c6c02d6ba6a91d8edc1faa788728c96ad6f5382554b8f7` |
| judgement digest, `r03-g25-plain` | `5008cffd15f34aa81067c45e9378eacb3ceb9a1850c13f6236a121f67883e0fc` |
| judgement digest, `r03-g25-deep` | `d67d2b0daec170ef7dcc8cb61dc6491b1b99f82ac307686eecb086ac69b1a41a` |
| judgement digest, `r03-g25-wide` | `c2aec7930eb4778aac740422e763e8db94868c895837fed8a7d9e3eb24b33825` |
| judgement digest, `r03-g25-tight` | `0c9f5d98a39afdd6bda36760e5d680fc61655dfc6c0739b9b781b174d407b1f3` |

The digest lines carry the physical judgement (`physicalJudge`), not `impossible`, as in Snowflake Foundry: with
`judge`, every certified level's digest would differ only by its start and pin nothing about its geometry. The play
chain hash is computed from the action script once the tests define it and pinned after two agreeing host runs.

## S8. CI

`GeodeLocksmith` joins the round-three host group c filter in `.github/workflows/ci.yml` (group c holds the core-only
games and ends with `SnowflakeFoundry` today; core suites take seconds); the run is mirrored locally as `ci-mirror`.
`HexCellTests` runs in the existing VisualCore host job (all of `Packages/VisualCore`); no job is added.
