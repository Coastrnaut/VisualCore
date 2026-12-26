# Data Model: R03-G25-03 — Geode Locksmith curriculum

All values are immutable `Sendable` structs or enums, integers only except the variety record. Signatures:
[contracts/compiler.md](contracts/compiler.md), [contracts/hex-symmetry.md](contracts/hex-symmetry.md),
[contracts/catalog-resource.md](contracts/catalog-resource.md). Every new type here is proposed.

## Existing types used (committed, unchanged)

`GeodeLocksmithLevel` (GeodeLocksmithLevel.swift:166), `GeodeLocksmithState` (:94), `GeodeLocksmithEdit` (:122),
`GeodeLocksmithJudgement` (:134), `GeodeLocksmithGeode` (GeodeLocksmithGeode.swift:71), `GeodeLocksmithPuzzle`
(GeodeLocksmithPuzzle.swift:18), `GeodeLocksmithWitness` (GeodeLocksmithSolver.swift:52), `GeodeLocksmithContrast`
(:35), `GeodeLocksmithReplay` (GeodeLocksmithReplay.swift:17), `HexCell` (HexCell.swift:16).

## VisualCoreMath (lift L1)

- `HexSymmetry` {turns 0 … 5, mirrored}: mirror (q, r) → (r, q) first, then the turns; 12 values.

## Curriculum values

- **`GeodeLocksmithIdea`**: turn, shift (band 1); tilt, lock (2); pair, thin (3); shell, crowd (4); halfturn, hollow
  (5). `introduction(of:)` gives the 0-based band.
- **`GeodeLocksmithBandShape`**: name, rings, crystals (one range per ring), offset, prelocked, mostLocked, halfNormal,
  halfOffset, halfTurn, moves, slack, attempts, ideas. The five standard shapes are spec §Band shapes; `ideas` is the
  cumulative set taught through the band.
- **`GeodeLocksmithRecipe`**: band, position, idea, note, search. Standard search indices for index 0 … 9: 0, 0, 10, 7,
  12, 5, 1, 1, 0, 20.
- **`GeodeLocksmithCurriculumManifest`**: id "geode-locksmith", seed 0x00008d2ea7afd36b, 5 shapes, 10 recipes; checked
  by its initializer, so an invalid manifest never exists.
- **`GeodeLocksmithCurriculumEntry`**: index, band, world, tier, slot, attempt, authored, level, target, moves,
  moveCount, solutionCount, work, repairs, contrast, idea, note, palette, variety. `slot` is the generation position,
  not the place in band order.
- **`GeodeLocksmithCurriculum`**: id, seed, entries (100), rejections; `digest` computed.
- **`GeodeLocksmithCurriculumError`**: manifest, shape, recipe, exhausted, schema, digest, resource; reason code
  "r3-g25.curriculum".

## Internal values

- **`GeodeDraft`**: rings, crystals (row-major), hidden state, target cells, pre-locked rings. Level-free: the level
  refuses a solved start (`startSolved`), so no level exists at the hidden state.
- **Vector**: [normal, offset + R, turn of each free ring, inside out]; sizes [6, 2R + 1, 6 …]; the solver's order
  (`GeodeLocksmithGeode.domainSizes`, :203). Its length shrinks when a ring is locked.
- **`Repaired`** {locked, rounds}; **`Accepted`** {level "gl-key" at budget 40, slack, witness, repairs, slot, attempt};
  **`KeyImage`** {rings, locked, target, normal, offset}.
- **Stored rows**: `StoredEntry`, `StoredEdit`, `StoredContrast` (contract §Internal surface).
- **Test partitions**: `RecompileRange` {band, authored, slots} (seven cases), `ProbeRange` {band, attempts, expected}.

## Invariants

| Invariant | Enforced by |
|---|---|
| exactly one opening state | counter, solver count, certificate, plain count |
| target = the key at the hidden state, not empty | `draft` |
| locked rings keep their hidden turns, also in the start | `openings`, `started`, `build` |
| moves in the band's range, budget = moves + slack ≤ 8 | `finish`, tests |
| no idea before its band | `finish` |
| no repeated key or fingerprint in the catalog | `finish` in a band, `joinBands` across bands, decoder S12 |
| generated moves do not decrease in a band | the filler's sort by (moves, fingerprint) |

## State transitions

```text
attempt seed ─► GeodeDraft ─(empty target: invalidLevel)───────────────► rejection
              └► Repaired ─(ambiguous)─────────────────────────────────► rejection
                └► start ─(noStart)────────────────────────────────────► rejection
                  └► "gl-key" level ─(invalidLevel)────────────────────► rejection
                    └► solved and accepted ─(CurriculumAcceptance)─────► rejection
                      └► ideas taught ─(untaught)──────────────────────► rejection
                        └► unseen ─(duplicate)─────────────────────────► rejection
                          └► Accepted ─► band order ─► entry ─► catalog ─► resource
resource ─► decode ─(13 steps, 8 further refusals, typed)─► GeodeLocksmithCurriculum
```

## Sizes (model; Swift equal where measured)

At most 9,072 boards, 19 crystals, 14 target cells, 8 budget, 211 solver nodes and 177 certificate entries per level;
871,092 counted states for the catalog with the model's authored search (the Swift compile runs one candidate per
recipe, so fewer). Swift discovered states: `breadthFirst` at most 33, 106, 203, 1,253, 2,589 per band, `certify` at
most 41, 124, 278, 1,419, 2,633. The spec's 4,147 is the model's count: its own search tests the goal when a state is
expanded; the shared search tests it on discovery, so the Swift counts are lower and the depths equal (research D6).
No test asserts a count.
