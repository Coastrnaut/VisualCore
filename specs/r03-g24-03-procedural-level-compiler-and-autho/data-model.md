# Data Model: R03-G24-03 — Snowflake Foundry curriculum (proposed at plan, 2026-12-26)

Names are proposals frozen at tasks (T-002) and verified against the installed code at implement. Public types are in
`SnowflakeFoundryCore` (contract `compiler.md`); the lift is in VisualCoreMath (contract `hex-symmetry.md`); the
stored form is in contract `catalog-resource.md`.

## VisualCoreMath (lift L1, Branch A; Branch B adopts it)

| Type | Fields | Invariants |
|---|---|---|
| `HexSymmetry` | `turns` 0 … 5, `mirrored` | `all` has 12 distinct maps, identity first; `apply` = mirror (q, r) → (r, q) then `rotated(by: turns)`; `inverse.apply(apply(c)) == c`; distance and neighbours kept |

## SnowflakeFoundryCore (public)

| Type | Fields | Invariants and checks |
|---|---|---|
| `SnowflakeFoundryIdea` | 10 cases: lock, freeze, twin, thaw, facet, crowd, long, trio, wide, hexad | introduced two per band, in this order (band 0 … 4) |
| `SnowflakeFoundryBandShape` | name, bounds, regular, seeds, ticks, growth, prelocked, mostLocked, walk, moves, slack, attempts, ideas | within R03-G24-01's limits (contract §Manifest checks); moves ≤ 6 and slack ≤ 10, so a budget is at most 16; `ideas` labels what the band introduces |
| `SnowflakeFoundryRecipe` | band, position, idea, note, search | band = index / 2, position = index mod 2; note 1 … 80 characters; search 0 … 9,999 |
| `SnowflakeFoundryCurriculumManifest` | id, seed, shapes (5), authored (10) | checked on init; `standard` = "snowflake-foundry", 0x0000_9189_efbd_1b22 |
| `SnowflakeFoundryCurriculumEntry` | index, band, world, tier, slot, attempt, authored, idea?, note?, level, target, moves, ideas, contrast, repairs, solutionCount, work, palette, variety | level id `sf-NNN`; budget = moves.count + slack; idea and note exactly when authored; world = index / 10 + 1, tier = world |
| `SnowflakeFoundryCurriculum` | id, seed, entries (100), rejections, digest | digest over "<fingerprint> <moveCount> <target line>"; `decode` refuses S0 … S15 |
| `SnowflakeFoundryCurriculumError` | manifest, shape, recipe, exhausted, schema, digest, resource | `reasonCode` "r3-g24.curriculum"; conforms to `CurriculumFillFailure` and `CurriculumStoreFailure` |

## Internal (compiler)

| Value | Fields | Lifetime |
|---|---|---|
| `SnowflakeFoundryDraft` | bounds (6), seeds (1 … 3, row-major), ticks, hidden (6 dials), target (row-major) | one attempt |
| solving rules | `[[Int]]` in odometer order over the free dials (≤ 729) | one attempt |
| `Repaired` | locked: sorted dials (prelocked + repairs; ≤ mostLocked ≤ 5); rounds | one attempt |
| walk carrier | level "sf-walk": dials = hidden, locks, target = seeds, budget 40 | one attempt |
| key level | level "sf-key": start, locks, target, budget 40 | one attempt; its fingerprint joins the seen set |
| `Accepted` | "sf-key" level, slack, witness, ideas, repairs, slot, attempt | one band, until its entries are built |
| `SnowflakeFoundryKeyImage` | bounds, seeds, ticks, target, locked [[dial, value]] | 12 per key (canonical translation) |
| seen set | keys and "sf-key" fingerprints | one band (filler), then `joinBands` over the catalog |

## Memory (arithmetic, per test case)

Solving rules ≤ 729 × 6 Ints (35 KB); a certificate ≤ 111 entries in the catalog (model), the solver's cap 65,536; a
growth ≤ 9 frames × 127 flags; key images 12 of at most about 2 KB (≤ 0.03 MB); the catalog 100 entries
(≤ 0.2 MB in memory). Every case stays below 16 MB of live data; nothing is asserted.

## State transitions

```text
draft ─(mould | bare)→ rejected
draft ─► counted (solving rules with the prelocks) ─► repaired (CurriculumRepair) ─(ambiguous)→ rejected
repaired ─► walked (PuzzleWalk on "sf-walk") ─(walk)→ rejected
walked ─► key level "sf-key" (`keyLevel`) ─(invalidLevel)→ rejected
key level ─► pre-check (`finish`) ─(outOfBand)→ rejected
pre-checked ─► solved and accepted (CurriculumAcceptance) ─(trivial | unsolvable | undecided | uncertified |
            ambiguous | targetFails | outOfBand | overBudget | noContrast | unverified)→ rejected
accepted ─► ideas (untaught) ─► duplicate check (duplicate) ─► candidate (order = moves, fingerprint = "sf-key")
candidate ─► band (authored 2 + filler 18, sorted by (moves, fingerprint)) ─► joinBands ─► entries sf-001 … sf-100
entries ─► digest ─► resource (write path) ─► load(): decode S0 … S15 ─► catalog, or a typed error (never partial)
```
