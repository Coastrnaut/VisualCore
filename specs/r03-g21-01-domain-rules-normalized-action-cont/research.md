# Research: R03-G21-01 — Phase Garden

All facts below were read in committed code on 2026-12-23; numbers come from the independent Python model of the
same day (S7). Decisions follow the spec's decisions 1 … 8 and its five clarifications.

## S1. Copy check: no lift

- **Decision:** no VisualCore change. The kernel uses `RingTurns.wrapped` for the loop slot and the shared puzzle,
  search, encoding and history pieces.
- **Rationale:** `grep` for bloom, cascade and pulse in `Packages/VisualCore/Sources` and the twenty
  `Packages/ExperiencesRound03/*/Core` directories finds only Spectrum Garden's flowers, which bloom when a static
  light mix equals a hue (judged once, no time, no coupling), Polar Waveglass's curriculum texts and VisualCore's
  effect-graph bloom pass (a render effect). No core advances integer phases with resets and same-tick pulse
  coupling. The bloom closure is a short loop over at most 4 flowers and 12 links, smaller than any shared type would
  be; the archived round-three designs after R03-G21 name no second pulse-coupled garden. A lift would be
  speculative.
- **Alternatives:** a shared "pulse-coupled oscillators" type (rejected: one user); reusing `ShuttleStep` (rejected:
  a triangle wave, not a reset cycle).

## S2. The run and the judgement

- **Decision:** from tick t to t + 1 every phase rises by 1 and the flower named by slot
  `RingTurns.wrapped(t, count: loop)` by 1 more; flowers at or past their cycle bloom in index order; the cascade
  processes blooms in bloom order, each pushing its links' targets (stored order) that have not bloomed this tick; a
  push that reaches the cycle blooms the target, which joins the end of the order; every bloomed flower resets to 0.
  The judgement follows decisions 5 and 6 and the clarifications: the first tick T on which all bloom is the sync;
  T + hold > horizon is `unsynced` at once; lone blooms (a tick in which not every flower blooms) beyond stamina
  wilt, also during the hold; a run without a sync by the horizon is `unsynced`.
- **Rationale:** a fixed-step timeline, state[k + 1] = F(state[k], gusts[k]), exactly as the source's state model;
  the run is recomputed in at most 120 ticks, so no snapshot or cache is needed (the source's "snapshot every 120
  ticks" is one window).
- **Alternatives:** store the run in the state (rejected: redundant with the loop, breaks hashing); continuous
  phases (rejected: no floats in truth).

## S3. The readout covers the whole run

- **Decision:** the readout holds ticks 0 … horizon whatever the judgement (phases, the bloom list in cascade order
  and the lone counts after each tick); the judgement is computed separately and is the same as `physicalJudge`.
- **Rationale:** the renderer shows the whole timeline buffer; the hash then fixes the whole run.

## S4. Constraint form

- **Decision:** variables are the free slots in order, each 0 … n. Given a prefix, t* is the first tick t whose slot
  t mod L is undecided (a full prefix, or t* ≥ horizon, gives the full judgement). Run ticks 1 … t* with the real
  rules: a sync with T + hold > horizon gives 0; a wilt gives 1; a sync whose hold ends by t* with no wilt gives nil;
  after t* with no sync, t* + 1 + hold > horizon gives 0. On a full assignment: `wilted` violates 1, `unsynced` 0,
  `synced` nothing.
- **Rationale:** the run up to t* is the same in every completion; any later sync comes at T ≥ t* + 1. The model
  checked agreement with brute force on every full assignment and soundness on every prefix of nine levels (all but
  `r03-g21-wide`): the fixture (6 variables, 68 solutions), the counterexamples (2, 2 and 2 variables; 1, 0 and 0
  solutions), pair (2), trio (3), quad (9), locked (16) and tight (5). The `ProductSearch` work counts are read from
  the first host run, not predicted.

## S5. Certification

- **Decision:** `PuzzleLevel` uniqueness `.goal` with maxLength 3: exactly one syncing loop lies within 3 edits
  (`0,2,0,2,0,2`), reached by 6 shortest sequences. A second certification with uniqueness `.none` and maxLength 6
  (the budget) is valid too.
- **Rationale:** the fixture has 68 syncing loops at 3 (1), 4 (16), 5 (33) and 6 (18) edits, so `.goal` holds only
  up to maxLength 3 and `.solution` never (6 shortest sequences). `PuzzleValidator` saturates its path and
  solved-state counts at 2, so it reports shortest 3, one solved state and 2 shortest paths (the tests count the 6
  themselves); its explored count depends on maxLength and is read from the first host run (694 loops lie within 3
  edits and 4,096 within 6 in the model).

## S6. Shared pieces used (read in committed code)

`RingTurns.wrapped(_:count:)`, `StableHash.sha256Hex`, `ReachableDigest.sha256(from:limit:line:successors:)` (nil
once more than `limit` boards are seen, so exactly 4,096 is allowed), `CanonicalJSON`, `CurriculumText.isSlug`,
`SnapshotHistory`, `PuzzleRules`, `PuzzleLevel`, `PuzzleValidator.certify`, `ProductSearch.run`,
`RefutationChecker.verify`, `ReasonCodedError` — the signatures Time-Lock Labyrinth (R03-G20-01) uses.

## S7. Independent model and pins

`.autonomy/private/lead-scripts/g2101/` (private, never committed): `model.py` (run and judgement), `variants.py`
(the clarify variants), `levels.py`, `levels2.py`, `extra.py` (level search), `facts.py` and `pins.py` (validation,
canonical bytes, readout, digest, constraint form, BFS). Predicted before the first build:

| Pin | Value |
|---|---|
| fingerprint `r03-g21-fx-small` | `eebeca603bbc129051680eac48c1676fe6ed8c3979c4dbd1b1dc5928b6fe57f2` |
| fingerprint `r03-g21-cx-cascade` | `1bfb8e4ffea071ccd22b66d41e36d32736ce95aef53c27f3bfd4d2416c50b6f7` |
| fingerprint `r03-g21-cx-wilt` | `6e1a571e20b5fca7c2818ba90b959b0f7113f262214884f7c9d25094eccb5f97` |
| fingerprint `r03-g21-cx-late` | `7f573225e141cdc2b7739a4f21d2f1d6739c3d419d61379d6bd85847a718d001` |
| fingerprint `r03-g21-pair` | `67dba48fbe74a63e350b9331752ad85fc059867f3b7bec7250c37be337841bcf` |
| fingerprint `r03-g21-trio` | `d13df2b5bcf0ee26f3a569959bad4dc45c472a3280cfa9771a5789ad0a88b284` |
| fingerprint `r03-g21-quad` | `3c8dae8f433ec6e8abdcf4171ebe1592a3e1d75d044fac1c37fb9488ac61b46d` |
| fingerprint `r03-g21-locked` | `4d26fd02a9b4046773ce1f8dac1a31d1424af097e675268c2815f01782e27528` |
| fingerprint `r03-g21-wide` | `6f6ae05f656a0433e286defb2282ea1a7b9ee9fe0cc7efd5029a1eadccba46c5` |
| fingerprint `r03-g21-tight` | `008f7edf6618079d886ce028a3c9553e8042c0842613e9a1830b7de6b6133289` |
| readout hash, fixture start | `790d7c7bd9155716261786055abadc0422a1288e6d7fe50ab5f49ecaf00a6d0a` |
| readout hash, fixture solution `020202` | `4630d7a12429fb287c5a5f999e27176b63e3907ca46e24dfd52dfb8702897398` |
| judgement digest, `r03-g21-fx-small` | `f2d1ba1f7bb3dc1f52f3d1883e7e9bdfdde269f4f10292376c5f47c5d8b9a775` |
| judgement digest, `r03-g21-cx-cascade` | `147f69807413499056af3096e335aec23cbb059e218243d64759e646e8c3ec87` |
| judgement digest, `r03-g21-cx-wilt` | `54b99edf1f802a85d319e513886473bebc0a5b7a5e98bc63651f634221e9a14b` |
| judgement digest, `r03-g21-cx-late` | `54b99edf1f802a85d319e513886473bebc0a5b7a5e98bc63651f634221e9a14b` |
| judgement digest, `r03-g21-pair` | `98db5d537c423a82b1dfef3370f4e0795ce08a2a4f5267cec3dfa0151e05f9e1` |
| judgement digest, `r03-g21-trio` | `0d600de46db75c30823c061c81b6b7ba1ffb006f31f3a86cc9f238c83bc98b5a` |
| judgement digest, `r03-g21-quad` | `f094d22b73d103aa8ef8898eb9070c54e1fd30870f159b1fedcc36f910f6cc5a` |
| judgement digest, `r03-g21-locked` | `214c6b4a61a57d98c9cf273b60319d05eae04c22687a5f2236ecda0aa5494c5f` |
| judgement digest, `r03-g21-tight` | `37ed3c9f2ccc19adb078d70d7f8a60eecba8c9efde9af4aaab393a44098aa0d3` |

The judgement digest of `r03-g21-wide` is nil (8 free slots of 5 values, 390,625 loops). The digests of `cx-wilt` and
`cx-late` are equal: both have 9 loops of the same shape and every line reads `impossible`. The play chain hash is
computed from the action script once the tests define it and pinned after two agreeing host runs.

## S8. CI

`PhaseGarden` joins the round-three host group c filter in `.github/workflows/ci.yml` (group c ends with
`TimeLockLabyrinth` today); the run is mirrored locally as `ci-mirror`.
