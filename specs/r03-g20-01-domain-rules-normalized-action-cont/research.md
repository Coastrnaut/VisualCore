# Research: R03-G20-01 — Time-Lock Labyrinth

All facts below were read in committed code on 2026-12-23; numbers come from the independent Python model of the
same day (S7). Decisions follow the spec's decisions 1 … 8 and its five clarifications.

## S1. Copy check: no further lift

- **Decision:** no VisualCore change. The kernel uses `ShuttleStep` and `BodyContact` (lifted by R03-G19-01 for this
  game), `CellGrid` for the grid and `RingTurns.wrapped` for the loop slot.
- **Rationale:** `grep` for traveler, route index and gate pattern in `Packages/VisualCore/Sources` and the nineteen
  `Packages/ExperiencesRound03/*/Core` directories finds only Neon Mosaic Route's display field `routeIndex` (a label
  on a drawn square, no stepping); no core paces a body along a route by a repeating pattern. The route walk (one
  index per tick, blocked by a slot) is a single comparison and an increment, smaller than any shared type would be;
  the archived round-three designs after R03-G20 name no second labyrinth with gates. A lift would be speculative.
- **Alternatives:** a shared "gated route walker" type (rejected: one user, two lines of logic); re-implementing the
  triangle wave or the contact test (rejected: duplicates R03-G19-01's lifts).

## S2. The run and the judgement

- **Decision:** the traveler starts at route index 0; from tick t to t + 1 it moves to i + 1 unless a gate stands on
  i + 1 and its slot `RingTurns.wrapped(t, count: loop)` is closed; at the exit it stays. Every sentinel takes one
  `ShuttleStep.stepped()` per tick and never stops. The judgement scans ticks 0 … horizon: contact first
  (`BodyContact.first(previous:current:)` over [traveler, sentinels…]; sentinel corridors are disjoint, so any
  contact involves the traveler and the reported sentinel is `second − 1`), then the arrival tick a and, at
  t = a + hold, `escaped(a)` (clarifications 1 … 3).
- **Rationale:** a fixed-step timeline, state[k + 1] = F(state[k], gates[k]), exactly as the source's state model; the
  run is recomputed in at most 120 ticks, so no snapshot or cache is needed (the source's "snapshot every 120 ticks"
  is one window).
- **Alternatives:** store the run in the state (rejected: redundant with the patterns, breaks hashing); move the
  traveler by a path search (rejected: the route is the level's, the gates are the only control).

## S3. Patterns repeat; slot of the departure tick

- **Decision:** a pattern acts at every tick of its slot (clarification 4); the move from t uses slot t mod L
  (clarification 3).
- **Rationale:** the model: under first-pass patterns the fixture has no escaping pattern; the (t + 1) reading only
  rotates every witness by one slot, so the rule is fixed by the tests' pins.

## S4. Constraint form

- **Decision:** variables per free gate in route order per slot (0 closed, 1 open). Locked gates are decided; a free
  gate is decided once all its slots are. Run the traveler and the sentinels until the first tick t* at which the
  traveler stands at i with an undecided gate on i + 1. Constraint 1: a contact at a tick ≤ t*. Constraint 0:
  t* + (last − i) + hold > horizon (the arrival cannot come in time even if every later gate opened at once). With
  every gate decided: `caught` violates 1, `stranded` violates 0, `escaped` violates nothing.
- **Rationale:** the run up to t* is the same in every completion and the traveler has not arrived, so a contact there
  persists; the arrival bound is optimistic. The model checked agreement with brute force on every full assignment
  and soundness on every prefix of nine levels (the fixture with 12 variables, 4 solutions; the counterexamples with
  2, 2 and 3 variables, 0, 0 and 1 solutions; solo, pair, locked, trio and tight). The `ProductSearch` work counts are
  read from the first host run, not predicted.

## S5. Certification

- **Decision:** `PuzzleLevel` uniqueness `.goal` with maxLength 3: exactly one escaping pattern lies within 3 edits
  (gate 0 open in slot 3, gate 1 in slot 0, gate 2 in slot 2), reached by 6 shortest sequences. A second
  certification with uniqueness `.none` and maxLength 6 (the budget) is valid too.
- **Rationale:** the fixture has 4 escaping patterns at 3, 4, 4 and 5 edits (gate 2's slots 0 and 3 are never
  consulted), so `.goal` holds only up to maxLength 3 and `.solution` never (6 shortest sequences).
  `PuzzleValidator` saturates its path and solved-state counts at 2, so it reports shortest 3, one solved state and 2
  shortest paths (the tests count the 6 and the 4 themselves); its explored count depends on maxLength and is read
  from the first host run (299 patterns lie within 3 edits and 2,510 within 6 in the model).

## S6. Shared pieces used (read in committed code)

`ShuttleStep.init?(amplitude:offset:direction:)`, `stepped()`, `BodyContact.first(previous:current:)`,
`CellGrid`, `RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:
successors:)` (nil once more than `limit` boards are seen, so exactly 4,096 is allowed), `CanonicalJSON`,
`CurriculumText.isSlug`, `SnapshotHistory`, `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify`,
`ProductSearch.run`, `RefutationChecker.verify`, `ReasonCodedError` — the signatures Pendulum Timeglass
(R03-G19-01) uses.

## S7. Independent model and pins

`.autonomy/private/lead-scripts/g2001/` (private, never committed): `model.py` (run, contacts, judgement, BFS),
`validate.py`, `cons.py` (constraint form), `fx.py`, `cx.py`, `extra.py`, `pins.py`. Predicted before the first
build:

| Pin | Value |
|---|---|
| fingerprint `r03-g20-fx-small` | `31013e42461a42ee7829b7d52e8c0e91ce4394c50639bc0c5b2ec812baa26d2f` |
| fingerprint `r03-g20-cx-swap` | `f1e139fd7f864364b55023a2d421f38ee6dc24dbe50929b595b74e008d86f2ff` |
| fingerprint `r03-g20-cx-hold` | `ed54115d1c804541d964ffaed944a37ed0651d808b22793f640bd2790cf8a51a` |
| fingerprint `r03-g20-cx-after` | `ae05ba021b7243c54d5dc7a5a5914cdb601cf5140ce186d827f10ffad48c9eba` |
| fingerprint `r03-g20-solo` | `400cd005f357e7dc4b5be93cf4605179bdaada90e9b93d7ccdc0e1ff95a86ee6` |
| fingerprint `r03-g20-pair` | `df125c8004f633605799ea55f8e5d57fd3b1c3a6811f9d99fb33ce3a595b9a67` |
| fingerprint `r03-g20-locked` | `85b2b9c929c6b357e5f3f60c8807aca44cff932dbab2c5fddec5027b674582bf` |
| fingerprint `r03-g20-trio` | `8178217d2d227cb190ce2898cc4148c40721c56999472677e1f5ed5ca325ae0a` |
| fingerprint `r03-g20-wide` | `860cefc00bc82e8ef90b9f5ccef8c4a9f2a720e3c36c5cf7071d5e1ee77dc912` |
| fingerprint `r03-g20-tight` | `464b044cc7d6f8d97c48d59320ef732e77d75d210d8b7cd2233c6d80ce8e61cb` |
| readout hash, fixture start | `2e3e3eb24dcfdb906e7f4568eb764300db4c255c87bb68d4066f684afe0fd108` |
| readout hash, fixture solution | `42dd94923820b759f458c17afa39a480694ff586c8672e376e1e25a526432d4f` |
| judgement digest, fixture | `075b3e261ff45a4e683032999cca947e38373603022213a684c9dd1783b37c39` |
| judgement digest, `cx-swap` | `fed09b13e5466b6ac66b80857011842c1c01062c125235f184a941c17ad9e80b` |
| judgement digest, `cx-after` | `e360319992d0f0a71a93a90dc5c14ad3c435730990b3cd9c06dae39f827a6a08` |

The judgement digest of `r03-g20-wide` is nil (48 free slots). The play chain hash is computed from the action script
once the tests define it and pinned after two agreeing host runs.

## S8. CI

`TimeLockLabyrinth` joins the round-three host group c filter in `.github/workflows/ci.yml` (group c ends with
`PendulumTimeglass` today); the run is mirrored locally as `ci-mirror`.
