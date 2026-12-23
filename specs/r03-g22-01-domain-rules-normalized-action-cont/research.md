# Research: R03-G22-01 — Moire Observatory

All facts below were read in committed code on 2026-12-23; numbers come from the independent Python model of the
same day (S7). Decisions follow the spec's decisions 1 … 8 and its five clarifications.

## S1. Copy check: no lift

- **Decision:** no VisualCore change. The kernel uses `RingTurns.wrapped` for every residue (rotation ring, offset
  dial, lattice congruence) and the shared puzzle, search, encoding and history pieces.
- **Rationale:** `grep` for grating, lattice, moir, normal and congruence in `Packages/VisualCore/Sources` and the
  twenty-one `Packages/ExperiencesRound03/*/Core` directories finds no core that lights integer points by a linear
  congruence: Wavefront Weaver sums intensities by taxicab distance, Interference Orchard sums powers on a cosine
  table, Polar Waveglass and Sinewave Sculptor sum harmonics, and VisualCore's `normal` hits are mesh normals (render
  geometry). The fixed ring of 8 primitive normals is a literal table of 8 pairs used by one game; the archived
  round-three designs after R03-G22 name no second lattice game. A lift would be speculative.
- **Alternatives:** a shared "primitive direction ring" type (rejected: one user, 8 constants); real-angle rotation
  with float cosines (rejected: no floats in truth, and non-integer lines have no exact coincidences).

## S2. Lit points, stars and the judgement

- **Decision:** layer (p, r, o) with normal (a, b) = ring[r] lights (x, y) when
  `RingTurns.wrapped(a·x + b·y + o, count: p) == 0`. Stars are the sky points every layer lights, row-major; strays
  are stars that are not targets. The judgement scans targets (first not a star → `missing`), then forbidden points
  (first star → `forbidden`), then counts strays (`strays(k)` when k exceeds the allowance), else `solved(k)`.
- **Rationale:** an exact integer conjunction; the readout is recomputed from level and setting over at most 144
  points, so the state holds only the dials.
- **Alternatives:** count aliases beyond the sky (rejected at clarify: nothing would solve); strays before forbidden
  (rejected at clarify: hides counterexample 2's alias).

## S3. The readout

- **Decision:** the readout holds every layer's lit points, the stars, the strays and the physical judgement; the
  hash covers all of it (contract §Texts).
- **Rationale:** the renderer draws every grating's lines, not only the stars; the hash then fixes the whole sky.

## S4. Constraint form

- **Decision:** variables are, per unlocked layer in order, its rotation (domain 8) then its offset (domain p). A
  layer is decided once both are given; locked layers always are. Constraint 0 (every target is a star) is violated
  by a prefix when some decided layer does not light some target; on a full assignment constraints 0, 1 and 2 are the
  judgement's three conditions, so `firstViolation` equals 0, 1, 2 for `missing`, `forbidden`, `strays` and nil for
  `solved`.
- **Rationale:** a decided layer's lit points are the same in every completion, and a star must be lit by every
  layer. The model checked agreement with brute force on every full assignment and soundness on every prefix of nine
  levels (all but `r03-g22-wide`): the fixture (4 variables, 1 solution), the counterexamples (2 variables each; 0
  solutions), pair (2), trio (3), quad (2), locked (1) and tight (2). The `ProductSearch` work counts are read from
  the first host run, not predicted.

## S5. Certification

- **Decision:** `PuzzleLevel` uniqueness `.goal` with maxLength 4: exactly one solving setting is reachable at all
  (`2/1,0/1,2/1`, 4 edits, 24 shortest sequences). A second certification with maxLength 6 (the budget) is valid too.
- **Rationale:** the fixture's 768 settings lie within 4 edits (1, 20, 145, 474, 768 within 0 … 4), so `.solution`
  never holds (24 shortest sequences). `PuzzleValidator` saturates its path and solved-state counts at 2, so it
  reports shortest 4, one solved state and 2 shortest paths (the tests count the 24 themselves); its explored count
  is read from the first host run (768 in the model).

## S6. Shared pieces used (read in committed code)

`RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)` (nil
once more than `limit` boards are seen), `CanonicalJSON`, `CurriculumText.isSlug`, `SnapshotHistory`, `PuzzleRules`,
`PuzzleLevel`, `PuzzleValidator.certify`, `ProductSearch.run`, `RefutationChecker.verify`, `ReasonCodedError` — the
signatures Phase Garden (R03-G21-01) uses.

## S7. Independent model and pins

`.autonomy/private/lead-scripts/g2201/` (private, never committed): `model.py` (lit points, stars, judgement, moves),
`levels.py`, `levels2.py`, `gen.py` (level search), `facts.py`, `cx.py` and `pins.py` (validation, canonical bytes,
readout, digest, constraint form, BFS). Predicted before the first build:

| Pin | Value |
|---|---|
| fingerprint `r03-g22-fx-small` | `09694b5c9d13a1da4c630dd43d16e614de28c7ab6511a5197c49c7ce874da2cb` |
| fingerprint `r03-g22-cx-parity` | `8ea062b625fedda9a4ed42303e262cd64d9bc4823517c2695a5e17b91dcad442` |
| fingerprint `r03-g22-cx-forbidden` | `f6dc0808659c2726b5635001ddf217e1759f78ce7650e16701883f460f4053e9` |
| fingerprint `r03-g22-cx-strays` | `e490a03d5cccf86514c35e371a4688bee20eca625ea257bc5018ede37d458d53` |
| fingerprint `r03-g22-pair` | `c6386907e6837b7b6fbe946d3dc8f43eb87a18695aab3145088609ac9a79f7e5` |
| fingerprint `r03-g22-trio` | `27690138feca9a90ad2a02e25bb1525f6a56cb7db000224c8716955bde110974` |
| fingerprint `r03-g22-quad` | `739de61acd037bce7890c084a86988bfd7aa5ef1582cd8d12aab3dc9f9c7c003` |
| fingerprint `r03-g22-locked` | `515448a7943e7e6a0aea940eac118653e28d58a7dddc8a3aa7f021aae6a483f8` |
| fingerprint `r03-g22-wide` | `4d541b13df2dfcb48baccee7cb1440bc9d5a84005966e62a6ac547590cd4a202` |
| fingerprint `r03-g22-tight` | `11e64d557488a45d517a75d9f8ebb15f53e476fd9f2dca60b6ec304277ef5a5b` |
| readout hash, fixture start | `f2ef54a9e8bdd4d56b5f8b626c3ac2d5164c827dc5f6e1b2b305bbfce35ac4ba` |
| readout hash, fixture solution `2/1,0/1,2/1` | `299b159023472fd16e0f4e760b7cb001f1d0496f5e43b4b9ae2d90f59dc8bdaa` |
| judgement digest, `r03-g22-fx-small` | `73b2f746c70925995e0ce3c771a01204bd8884cc6126dbed0d3152aa2eb2880a` |
| judgement digest, `r03-g22-cx-parity` | `fb6d4d94875245261b0374751f0fd3022f2f3accbd75f6355afc02860e3e1d5a` |
| judgement digest, `r03-g22-cx-forbidden` | `a025004328981818571c37501f4baef56dc2cfad1ffd6072f21f2e6af3af7956` |
| judgement digest, `r03-g22-cx-strays` | `a50d4233f36632e18abcf8dfcf4971dbd94dbe61e4c381a7a33661ab0db9698e` |
| judgement digest, `r03-g22-pair` | `b5cd1f10ac511257518c56e9f24da930a487400b1f92bee3c524b596297b0ac6` |
| judgement digest, `r03-g22-trio` | `16ca6796c44ce0596fe064b39f9c686a4441b1d6b00da551fb1ba32505a25116` |
| judgement digest, `r03-g22-quad` | `97bccfae6bcd905df0f1e29af6271b353f45b39eae58e229a6b303a3eff66cdc` |
| judgement digest, `r03-g22-locked` | `d1904a1b62b99b3884a0880c04c471443ce30feab4adcfbc527da25ffe7c5fe2` |
| judgement digest, `r03-g22-tight` | `a473f7a612c976178e308f46f3f88e02e2c73be0f27d75a26825e04e5d2c4622` |

The judgement digest of `r03-g22-wide` is nil (4 free layers, 16 · 24 · 32 · 40 = 491,520 settings). The play chain
hash is computed from the action script once the tests define it and pinned after two agreeing host runs.

## S8. CI

`MoireObservatory` joins the round-three host group c filter in `.github/workflows/ci.yml` (group c holds the
core-only games and ends with `PhaseGarden` today); the run is mirrored locally as `ci-mirror`.
