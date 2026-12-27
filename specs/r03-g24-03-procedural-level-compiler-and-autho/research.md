# Research: R03-G24-03 — Snowflake Foundry level compiler and authored curriculum

**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md) (specify e5a43c0f9, clarify 18b62ec90) |
**Plan**: [plan.md](plan.md)

Every model figure below comes from the lead's independent model, `lead-scripts/g2403/run_all.py` (standard library
only; run `python3 -I -B .autonomy/private/lead-scripts/g2403/run_all.py` from the repository root; about 56 s, of
which 42 s re-run the R03-G24-01/02 models): **prediction digest `9e69f069…ad93e`**, **catalog digest
`b1f46071…5aa02`**. Every Swift figure comes from a scratch copy (`git archive HEAD Packages/VisualCore
Packages/ExperiencesRound03/SnowflakeFoundry` outside the repository, a throw-away package holding a copy of
`SnowflakeFoundryCore`, debug build, host); nothing in the repository was built. Estimates are marked as such.

## D0 — The model and its self-checks

- **Files.** `rules.py`, `search.py`, `solver.py`, `levels.py` are the R03-G24-02 model files copied unchanged;
  `rng.py` is R03-G21-03's (`SeededRandom` = xoshiro256** seeded by SplitMix64, `int(_:)` by rejection;
  `SeedDerivation.mix`/`derive`; `PuzzleWalk.walk`). New: `fast.py` (a bit-parallel growth used only for speed),
  `hexsym.py` (the proposed L1), `compiler.py`, `catalog.py`, `oracle.py`, `cx.py`, `run_all.py`.
- **Self-checks (all hashed into the prediction digest).**
  - Golden values: `SeededRandom(42).next()` = 0x15780b2e0c2ec716 and `derive(42, 0)` = 0xc2a6eebdf3976ad0: true.
  - `fast.py` against the committed growth (`rules.growth`, the transcription of `SnowflakeFoundryMould.growth`):
    3,000 seeded rules on the 10 fixtures, 0 disagreements.
  - The 10 committed fixture fingerprints and judgement digests (`SnowflakeFoundryLevelTests.swift:36` …,
    `SnowflakeFoundryMouldTests.swift:55` …): reproduced 10 of 10 (fx-small `29b5a709…`/`608376ff…`, cx-symmetry
    `31a7398d…`/`8c60b7e9…`, cx-reach `4cdb8734…`/`7339d6e4…`, cx-twins `d365516a…`/`d45c4d7d…`, solo
    `589e3933…`/`a200d6f6…`, locked `1fb5f9a2…`/`353aab77…`, plain `1341d3b3…`/`c2575b22…`, thaw
    `65b9a92c…`/`78d2c4b4…`, wide `655d35e6…`/`22d66224…`, tight `2ce2570c…`/`43bffb13…`).
  - The lead's R03-G24-01 model (`g2401/pins.py`) re-run: output digest `f59ad5ca…db0f`, equal to the recorded run.
  - The lead's R03-G24-02 model (`g2402/run_all.py`) re-run: the digest of its lines before "## api" is
    `c043a34d…698b`, equal to its recorded `run_all.txt` (the "## api" lines differ only because R03-G24-02's own
    declarations are now installed: "now 136" instead of "now 107"; the recorded whole-output digest `a24fe8e1…`
    therefore no longer reproduces, by design).
  - `HexSymmetry` brute force: ok; image digest `4b2d0309…e94f` (D1). The scratch Swift compile of the contract
    prints the same digest (`PROBE hex-symmetry-digest 4b2d0309…e94f`).
- **What is draw-exact.** Every `SeededRandom.int` call of the proposed compiler, in order (D3), the counter's
  odometer order, the repair's choice, `PuzzleWalk`'s kept-move order (the committed `moves` order: free dials
  ascending, values 0 … 2 without the current one), the filler's seeds (`derive(S, 20 · band + position)`, attempt
  `derive(levelSeed, k)`), the authored seeds (`derive(derive(S, 1000 + i), k)`, i = 2 · band + position), the sort
  by (moves, "sf-key" fingerprint) and the digest lines. **Not modelled:** the variety record (outside the digest;
  the byte-for-byte recompile catches any change) and the JSON bytes of the key images (only equalities carry over:
  the key decides duplicates, never an order; Swift hashes twelve canonical images, D4).

## D1 — Lift L1 `HexSymmetry` (VisualCoreMath; clarify Q2)

- **Decision.** One public struct with nine declarations (contract `hex-symmetry.md`): `turns`, `mirrored`,
  `init(turns:mirrored:)` (turns wrapped by `RingTurns.wrapped`), `all` (12; unmirrored turns 0 … 5, then mirrored;
  identity first), `apply(_:)` (mirror (q, r) → (r, q) first, then `HexCell.rotated(by: turns)`), `inverse`,
  `directionIndex(_:)` (the image's index in `HexCell.directions`), `formImage(a:b:)` (the half-plane coefficients
  that map a·q + b·r ≤ d onto its image). Games keep their own facet lists: Snowflake Foundry's normals are
  1.0, 1.1, 0.1, -1.0, -1.-1, 0.-1 (`SnowflakeFoundryMould`), whose images under a sixth-turn are the next normal
  and under the mirror the list [2, 1, 0, 5, 4, 3] (Geode Locksmith's spec, clarify Q3, names the same map).
- **Rationale.** Rule 13 and clarify Q2 of both gates: Geode Locksmith (R03-G25-03) keys by the same twelve images.
  `formImage` keeps the facet arithmetic game-free (a level's bounds follow from its image cells either way; the
  model recomputes them from the cells, the Swift compiler may use either, tested equal).
- **Scratch compile (2026-12-26).** The contract's source compiled in the scratch copy of `Packages/VisualCore` (Swift
  6.4.4, macOS 27.2 host) without a warning; the probe test confirmed the twelve symmetries distinct, every inverse,
  and the image digest equal to the model's. `check_public_api.py --root <scratch> --update` printed the nine new
  lines; none exists among the baseline's VisualCoreMath lines (checked line by line), so the baseline grows by
  exactly +9 on N, the count of `api-before` at T-001.
- **Branches.** Branch A (R03-G24-03 implements first; R03-G25-03 is at plan on 2026-12-26 and expects to adopt,
  so this is the expected branch): this gate installs L1 in its own window before any curriculum file. Branch B
  (R03-G25-03 lands it first): this gate adopts the installed `HexSymmetry`, re-checks its nine lines against this
  contract, changes no VisualCore file and runs no reference regression. Alternatives rejected: a private symmetry list
  in the compiler (rule 13); a bare `HexCell.mirrored()` (two lifts for one group).
- **Tests (`HexSymmetryTests`, brute force).** For all 12 symmetries over the 37 cells of radius 0 … 3: distance kept,
  neighbours map to neighbours, `inverse` undoes, `directionIndex` equals the looked-up image, `formImage` keeps
  a·q + b·r for every cell and its image; `all` has 12 distinct maps (by their images of the six directions);
  `init` wraps turns (−1 equals 5, 6 equals 0); the image digest pinned `4b2d0309…e94f`.

## D2 — The counter runs on the committed growth, level-free (planning finding)

- A level refuses a start that already solves (`startSolved`), so the counter cannot judge rules through a level.
  `SnowflakeFoundryMould.growthJudgement(_:seeds:ticks:dials:target:)` (`SnowflakeFoundryMould.swift:407`, internal)
  takes a lattice, seeds, ticks, dials and a target and no level; the compiler lives in the same module and uses it
  directly. No new growth code (unlike R03-G21-03's `GardenSketch`), so nothing new needs an equality test.
- **Cost (Swift, measured, scratch, debug).** 729 calls of `growthJudgement` on the wide mould (127 cells, 8 ticks)
  took 0.290 s; on a 61-cell mould (5 ticks) 0.084 s; on 37 cells (2 ticks) 0.022 s: 378 … 408 ns per cell-tick.
  The plan uses 390 ns per cell-tick.
- **Model work.** The Swift compile builds each authored recipe once (at its search index) and every generated
  attempt: 1,239 / 1,026 / 10,325 / 16,714 / 179,265 growths per band, 70,453 / 110,182 / 1,374,193 / 4,159,326 /
  78,870,429 cell-ticks. **Estimate, serial debug: 0.03 / 0.04 / 0.5 / 1.6 / 30.8 s, about 33 s for the catalog**
  (the solver's uncertain growth adds about 773,000 cell-ticks across all solves, under 2 s). Rejected: a bit-board
  sketch (the model's `fast.py`), about 30 times faster, but new growth code that needs its own equality proof; kept
  as the fallback should `recompile-measure` exceed its bounds (open point O3).

## D3 — Draw order, counter, repair, walk (FR-R03G2403-004)

Normative order of one attempt (`SnowflakeFoundryCompiler`, internal `draft` → `repaired` → `started` → `keyLevel` →
`finish`):

1. **Bounds.** A regular band: one `int(lo … hi)`, repeated six times; otherwise six draws, bound 0 … 5.
2. **Mould check (no draw).** Every facet must touch a mould cell (the level's own `mould` rule), else `mould`.
3. **Seeds.** `int(seeds)` for the count n; then n draws, each `int(0 … remaining − 1)` indexing the mould cells
   not yet chosen in row-major order (the chosen cell is removed); the seeds are then sorted row-major.
4. **Ticks.** `int(ticks)`.
5. **Hidden rule.** Six draws `int(0 … 2)`, dial 0 first.
6. **Growth floor (no draw).** The hidden rule's final ice is the target; fewer than n + grow cells: `bare`.
7. **Counter and repair (no draw).** Every rule with the band's pre-locked dials at their hidden values and the free
   dials in odometer order (the lowest free dial most significant) is judged; the solving rules, in that order, are
   the probe's solutions. `CurriculumRepair.repaired(maxRounds: 5)`: settled at one solution; otherwise the
   competitor is `CurriculumDraw.competitor` (the first other solution); the repair returns nil (→ `ambiguous`) once
   the band's most locks are reached; else it locks, at its hidden value, the free dial where the competitor differs
   whose lock leaves the fewest solutions (the lowest such dial on a tie). `maxRounds` 5 never binds (most ≤ 5).
8. **Walk.** `int(walk)` steps, then `PuzzleWalk.walk` (one draw per step) over `SnowflakeFoundryPuzzle` of the
   carrier level "sf-walk" (dials = hidden rule, the repaired locks, target = the seeds, budget 40), from the hidden
   rule. The carrier is valid because the growth floor keeps the hidden growth off the seeds (no `startSolved`); a
   failed walk is `walk` (never seen: every level keeps a free dial, so a kept move always exists).
9. **Finish (no draw).** The "sf-key" level (start = walk end, budget 40): a refusal (a walk back to the hidden rule:
   `startSolved`) is `invalidLevel`; the Hamming pre-check over the free dials outside the band's moves:
   `outOfBand`; `SnowflakeFoundrySolver.solve` and `CurriculumAcceptance.accept` (summary: kind, `certified` =
   `verifyCertificate` count equals `solutionCount` (nil without a certificate), `unique` = count 1,
   `targetMatches` = target equals the hidden rule, moves, contrast; replay `SnowflakeFoundryReplay.verify` on the
   level with budget moves + slack); the idea gate (`untaught`); the duplicate check (key or "sf-key" fingerprint
   in the seen set: `duplicate`).

Draw counts: a regular band's full draft takes 1 + 1 + n + 1 + 6 draws (10 for band 1), an irregular one 6 + 1 + n +
1 + 6 (15 … 17); the walk 1 + steps. The model's first attempt of position 2 in each band (all `bare`): level seeds
`71a521fb…`, `2e856618…`, `34e53c49…`, `73920d58…`, `3a212bc0…`, draws 10, 10, 15, 16, 17 (the plan's Swift
probe prints the same, `PROBE compiler-first-draft`).

## D4 — Geometry key (FR-R03G2403-007; clarify Q1, Q3)

- Images: for each g of `HexSymmetry.all`, the mould cells, seeds and target cells mapped by `g.apply`, the bounds
  recomputed (as `max` of each normal over the image cells, or permuted through `formImage`; equal), then of every
  translation t = (tq, tr) with tq, tr in −6 … 6 that keeps each bound d_i + n_i·t in 1 … 6 the one with the
  lexicographically least bounds (the bounds fix t, so it is unique); seeds and target re-sorted row-major. Image value:
  bounds, seeds, ticks, target, locked dials with their values (`[[dial, value]]`). Key:
  `CanonicalJSON.leastFingerprint` of the images. Free dials' start values, budget and id are not keyed. Images per
  level: 12.
- **Why canonical (checklist step).** The model hashes every valid translation: fx-small 156 = 12 × 13, at most 27
  translations for any mould (324 images, sf-065), 17,376 images for the catalog, not the 13 per level assumed at plan.
  That costs 2.1 s in `load()` (D8). The canonical key decides the same duplicates: over the 100 levels and fx-small,
  2,544 symmetric and translated copies (all 156 of fx-small) keep the key and the 100 levels have 100 distinct keys.
  The key enters no digest, order or stored field, so the catalog digest is unchanged.
- **Checks (model, all as the spec states).** fx-small turned one sixth-turn (mould 3,2,3,3,2,3, seeds 0.0 -1.2),
  mirrored (3,3,2,3,3,2, seeds 0.0 1.1) and translated by 1.0 (3,4,3,1,2,3, seeds 1.0 2.1): each solves with
  count 1 and target 112021, a new fingerprint and the same key. Two copies of authored `sf-061` (a sixth-turn,
  mould 4,4,3,4,3,4; a mirror, 4,3,4,4,4,3): `duplicate` against band 4's seen set, `untaught` in band 3 (its `long`
  idea). The 100 catalog levels have 100 distinct keys, 100 distinct stored and 100 distinct "sf-key" fingerprints;
  `joinBands` finds no repeat.

## D5 — Ideas (FR-R03G2403-008; clarify Q3)

As the spec's table, computed on the "sf-key" level and the witness: lock (a locked dial), freeze (a witness edit to
value 1), twin (≥ 2 seeds), thaw (a non-seed ice cell thaws in some tick of the hidden rule's growth), facet (bounds
not all equal), crowd (dial 3 or 4 free), long (ticks ≥ 6), trio (3 seeds), wide (a bound ≥ 5), hexad (dial 5 free).
`CurriculumIdeas.isTaught` with the introducing band of each. Catalog use: crowd 56, facet 60, freeze 95, hexad 16,
lock 84, long 22, thaw 70, trio 21, twin 57, wide 20; 0 levels use an idea early. The shapes gate the structural
ideas as clarify Q3 decided; the only `untaught` rejections are band 1's `thaw` (22 in the compile, 128 of 1,000 in
the probe).

## D6 — Model results: grounding, catalog, authored (clarify Q4: these replace the draft probe numbers)

**Band shapes: unchanged.** No narrowing was needed: every slot fills within its attempts (worst 117 of 10,000), all
ten authored recipes are found within k ≤ 67, every band's generated moves are non-decreasing and the medians rise
1, 2, 3, 4, 5.

Grounding probe (1,000 attempts per band, seeds `derive(0x2403 ^ band, k)`, band 1-based, empty seen set):

| Band | Accepted | Rejections | Moves | Locks | Pos 0 / 1 candidates | Growths |
|---|---|---|---|---|---|---|
| 1 | 198 | bare 674, untaught 128 | 1 × 172, 2 × 26 | 3 × 5, 4 × 62, 5 × 131 | 11 / 187 | 9,802 |
| 2 | 243 | bare 635, outOfBand 72, ambiguous 37, invalidLevel 13 | 2 × 221, 3 × 22 | 3 × 145, 4 × 98 | 38 / 174 | 10,855 |
| 3 | 144 | bare 638, outOfBand 125, ambiguous 84, invalidLevel 9 | 3 × 132, 4 × 12 | 1 × 52, 2 × 49, 3 × 43 | 28 / 116 | 88,966 |
| 4 | 75 | bare 598, outOfBand 241, ambiguous 81, invalidLevel 5 | 4 × 69, 5 × 6 | 1 × 57, 2 × 18 | 22 / 37 | 98,686 |
| 5 | 31 | bare 624, outOfBand 215, ambiguous 130 | 5 × 29, 6 × 2 | 0 × 16, 1 × 15 | 10 / 21 | 275,104 |

Against the spec's draft probe (125, 227, 229, 244, 175 accepted): the draw-exact walk folds back (an edit of the
same dial twice) far more often than the draft's distinct-dial edits, so `outOfBand` rises in bands 3 … 5 and band
5's acceptance falls to 3.1 %; band 1 accepts more (the walk of 1 … 2 steps rarely folds).

Catalog compile (manifest seed 0x00009189efbd1b22):

| Band | Generated attempts | Worst slot | Accepted / attempt | Rejections | Generated moves | Authored moves |
|---|---|---|---|---|---|---|
| 1 | 103 | 22 | 17.5 % | bare 63, untaught 22 | 1 × 16, 2 × 2 | 1, 1 |
| 2 | 106 | 24 | 17.0 % | bare 74, outOfBand 7, ambiguous 6, invalidLevel 1 | 2 × 17, 3 × 1 | 2, 2 |
| 3 | 117 | 17 | 15.4 % | bare 77, ambiguous 13, outOfBand 8, invalidLevel 1 | 3 × 15, 4 × 3 | 3, 3 |
| 4 | 188 | 46 | 9.6 % | bare 122, outOfBand 40, ambiguous 8 | 4 × 16, 5 × 2 | 4, 4 |
| 5 | 658 | 117 | 2.7 % | bare 415, outOfBand 134, ambiguous 89, invalidLevel 2 | 5 × 17, 6 × 1 | 5, 6 |

Totals: ambiguous 116, bare 751, invalidLevel 4, outOfBand 189, untaught 22 (1,172 generated attempts, 90
accepted). Attempts per position 2 … 19: band 1 `5 2 6 2 9 12 1 2 4 2 4 1 2 22 8 9 4 8`; band 2 `24 1 6 10 5 3 10 1
6 5 3 8 4 7 1 3 6 3`; band 3 `8 6 9 11 1 4 8 17 7 4 1 5 10 1 4 4 15 2`; band 4 `4 1 11 16 9 6 6 3 17 5 46 2 5 8 11
4 30 4`; band 5 `30 10 3 15 22 69 1 10 58 70 18 59 48 68 117 18 4 38`.

Catalog facts: free dials per level band 1 {1: 12, 2: 7, 3: 1}, band 2 {2: 8, 3: 12}, band 3 {3: 6, 4: 9, 5: 5},
band 4 {4: 3, 5: 17}, band 5 {5: 4, 6: 16}; seeds band 5 {1: 3, 2: 4, 3: 13}; ticks 1 … 8; mould cells 19 … 94;
target cells 5 … 59; solver work at most 16, 16, 28, 64, 166 nodes per band (≤ 1,093); certificates at most 111
entries; plain breadth-first explored at most 687 rules. **Independent re-check: 100 of 100** (solve `solved`, count
1, target = hidden rule, moves = witness, certificate re-check 1, replay, contrast, plain count 1, plain depth =
moves, certify mirror: one solved rule within depth = moves at distance = moves, level valid).

Authored recipes (search index k; the stored fingerprint of each, first 16 hex; witness):

| Id | Idea | k | Level | Witness | Moves | Fingerprint |
|---|---|---|---|---|---|---|
| sf-001 | lock (no freeze) | 7 | 3×6, seed 3.-3, T2, locked 2,3,4,5, start 111002 | k2=0 | 1 | `cff634cb994a7f36` |
| sf-002 | freeze | 0 | 2×6, seed 1.1, T2, locked 2,3,4,5, start 210121 | k1=1 | 1 | `48026fbc12404425` |
| sf-021 | twin (no thaw) | 67 | 3×6, seeds 1.1 0.2, T2, locked 2,3,4,5, start 221100 | k1=1 k2=0 | 2 | `998663168760552b` |
| sf-022 | thaw | 9 | 2×6, seeds 0.-1 1.0, T2, locked 0,3,4,5, start 220121 | k2=1 k3=2 | 2 | `a605fa2a7c7cd4fa` |
| sf-041 | facet (no crowd) | 28 | 4,2,3,4,4,4, seeds -2.-2 -1.-1, T3, locked 3,4,5, start 011010 | k1=1 k2=2 k3=0 | 3 | `848966fea4dd90be` |
| sf-042 | crowd | 8 | 3,4,3,2,2,2, seed 2.-1, T5, locked 4,5, start 222000 | k1=1 k3=0 k4=1 | 3 | `d62a89adba1bf2a0` |
| sf-061 | long (no trio) | 39 | 4,3,4,3,4,4, seed 1.-3, T6, locked 5, start 011202 | k1=1 k2=0 k4=0 k5=2 | 4 | `1f501845c17e7555` |
| sf-062 | trio | 31 | 3,3,3,4,3,3, seeds 1.-1 2.-1 1.2, T5, locked 5, start 220100 | k1=1 k3=1 k4=0 k5=1 | 4 | `8b1691daa7941d85` |
| sf-081 | wide (no hexad) | 36 | 5,5,6,4,4,6, seeds -2.0 0.1, T5, locked 5, start 021102 | k1=1 k2=0 k3=2 k4=2 k5=2 | 5 | `eb8d1d31767b71d1` |
| sf-082 | hexad | 12 | 5,3,6,6,3,3, seeds 3.-1 -4.3, T7, no lock, start 022200 | k1=1 k2=1 k3=0 k4=1 k5=1 k6=2 | 6 | `53296e947e730e9c` |

Notes against their levels: nine of the spec's ten proposed notes are true of the found levels; **sf-042's is not**
("Dials for four and five neighbours are free": dial 4, five neighbours, is locked). Proposed replacement (70
characters): "The four-neighbour dial is free now: crowded cells can freeze or thaw." (open point O1). sf-082 has 6
moves, not the 5 of the spec's proposal table (band 5 allows 5 … 6).

## D7 — Counterexamples (model; each becomes a compiler test)

1. Mould 2×6 (19 cells), seed 0.0, 1 tick, rule 100000: target 7 cells; 243 solving rules without locks, 9 with band
   1's pre-locks 3, 4, 5; band 1's repair locks 1 and 2 (rounds 2, locks 1,2,3,4,5, one free dial); with band 2's
   most of 4 the same draft is `ambiguous`.
2. Mould 5,4,6,4,6,6 (92 cells), seeds -1.-1 0.-1 -1.5, 8 ticks, rule 210011: target 38 cells; exactly the six
   solving rules of the spec (010001 010010 010011 210001 210010 210011); the first repair lock is dial 0 and leaves
   3; most 1 and most 2: `ambiguous`; most 3: locks 0, 4, 5 after 3 rounds.
3. (a) as D4. (b) On fx-small from 112021: the walk k1=2, k1=0 (never straight back: legal) ends at 012021, 1 edit
   away (`outOfBand` for a 2-move band); k1=2, k1=0, k1=1 returns to 112021, and the level refuses it
   `r3-g24.startSolved` (`invalidLevel`). (c) cx-symmetry (flagged): `solve` gives `unsolvable` (work 10), 0 plain
   solving rules (excess 117, missing 612), acceptance refuses `unsolvable`; the locked fixture flagged
   (`r03-g24-cx-flag`): `solved` with count 1 and `contradictsFlag`, the replay ends `impossible`, so `verify` is
   false and acceptance refuses `unverified`. The spec's edge case names `unverified` for a flagged level and its
   counterexample 3c `unsolvable`: both happen, by whether the flagged level has a solving rule (open point O2).

## D8 — Proofs, oracles, recompile: sizes and ranges (estimates from D2's rate)

- **Proofs and oracles** (per level: `solve`, `verifyCertificate`, `verify`; `plainCount` ≤ 729 growths;
  `breadthFirst` ≤ 729 rules; `PuzzleValidator.certify` with depth = moves). Band 5 (94 cells × 8 ticks at most,
  729 rules): at most about 0.25 s per level for the plain count and as much for the plain depth, so about 10 s
  serial for band 5's 20 levels; bands 1 … 4 under 3 s together. Ranges: bands 1 … 4 one case each, band 5 in
  four ranges of 5 slots (as R03-G21-03); five since 2026-12-27, the last split into 15 … 16 and 17 … 19.
- **Recompile** (byte for byte, one case per range, each ≤ 10 s serial). Per-slot estimates (390 ns per cell-tick):
  bands 1 … 4 at most 1.6 s per band, one case each; band 5: a0 0.1, a1 0.1, then positions 2 … 19: 0.8 0.6 0.1 0.5
  1.0 3.1 0.1 0.8 2.4 4.1 0.8 3.2 2.9 2.7 3.6 1.2 0.3 2.3 s. Planned band-5 ranges: {a0, a1, 2 … 7} 6.3 s, {8 … 11}
  7.4 s, {12 … 14} 6.9 s, {15 … 17} 7.5 s, {18 … 19} 2.6 s. Nine recompile cases in all, fixed only after
  `recompile-measure` (R03-G21-03 measured its compile 1.24 times its estimate; a case above 10 s serial is split
  before the table is fixed).
- **Whole compile** (write path, `resource-write`): about 33 s serial debug (estimate); `compile-time` measures it
  once in release (estimate 2 … 6 s), printed, never asserted.
- **Load** (SC-R03G2403-009, at most 1.0 s). Measured at the checklist step on the model's 100 levels in a scratch
  copy (host, debug, serial, three runs): 100 level decodes 0.02 s, 100 witness verifications 0.05 s, 100 keys over
  every valid translation (17,376 images) 1.9 s of hashing plus 0.2 s of image building, 100 keys over the canonical
  translations (1,200 images) 0.13 s plus 0.09 s. The key of every translation alone breaks the budget; the canonical
  key (D4) leaves the load at an estimated 0.3 … 0.5 s with the two JSON parses. 100 solves took 1.2 s, so the decoder
  never solves. Above 1.0 s step S14 moves to a host test (contract `catalog-resource.md` §Fallback).

- **Counter comparison** (analyze). The compiler tests judge every rule twice: by `solvingRules` on one lattice and by
  `physicalJudge`, which builds its lattice per call. Measured in an export (host, debug, serial, on a busy machine, so
  only the ratio is used; four runs): 729 lattices of the 127-cell mould took 1.0 … 1.35 s and 729 growths of 8 ticks
  on it 0.87 … 1.12 s, so one build costs about 9 … 11 ticks of growth. At 390 ns per cell-tick band 5's first 20
  drafts (14,580 rules, 905,418 cells to build, 5,549,148 cell-ticks) take about 4.3 s for two passes of growth and 3.3
  … 3.9 s for lattices, about 8 s serial; two cases of ten drafts take about 4 s each. Bands 1 … 4 take at most about
  4.6 s. A case above 10 s serial is halved by draft range.

## D9 — The probe

`SnowflakeFoundryCurriculumProbeTests`: CI mode (100 attempts per band, seeds as D6; measured 0.22 … 1.31 s, band index
4 11.97 s and so in two halves)
and full mode (`VC_PROBE_FULL=1`, 1,000 per band, run alone; about 47 s serial for band 5 by its cell-ticks, so the
bands are split into 13 attempt ranges, one case each, below). Each prints `PROBE band <b> mode ci|full range <x>…<y>
attempts <a> accepted <n> rejections <reason>=<count>… moves <m>=<count>… locks <l>=<count>… growths <g> seconds <t>`
and, in full mode, the model's numbers beside them (`model accepted 198 …`); full mode must equal the model in every
count (D6). CI mode asserts only attempts = accepted + rejections and named reasons.

Full mode, attempts counted from 0 (model; seconds are estimates at 390 ns per cell-tick):

| Band | Attempts | Accepted | Rejections | Estimate |
|---|---|---|---|---|
| 1 | 0 … 999 | 198 | bare 674, untaught 128 | < 1 s |
| 2 | 0 … 999 | 243 | ambiguous 37, bare 635, invalidLevel 13, outOfBand 72 | < 1 s |
| 3 | 0 … 999 | 144 | ambiguous 84, bare 638, invalidLevel 9, outOfBand 125 | about 5 s |
| 4 | 0 … 499 | 38 | ambiguous 37, bare 308, invalidLevel 2, outOfBand 115 | 4.8 s |
| 4 | 500 … 999 | 37 | ambiguous 44, bare 290, invalidLevel 3, outOfBand 126 | 5.3 s |
| 5 | 0 … 124 | 1 | ambiguous 26, bare 69, outOfBand 29 | 6.6 s |
| 5 | 125 … 249 | 5 | ambiguous 13, bare 86, outOfBand 21 | 5.1 s |
| 5 | 250 … 374 | 7 | ambiguous 19, bare 70, outOfBand 29 | 6.9 s |
| 5 | 375 … 499 | 5 | ambiguous 19, bare 74, outOfBand 27 | 6.6 s |
| 5 | 500 … 624 | 0 | ambiguous 15, bare 77, outOfBand 33 | 5.7 s |
| 5 | 625 … 749 | 3 | ambiguous 12, bare 84, outOfBand 26 | 5.6 s |
| 5 | 750 … 874 | 7 | ambiguous 17, bare 81, outOfBand 20 | 5.1 s |
| 5 | 875 … 999 | 3 | ambiguous 9, bare 83, outOfBand 30 | 5.2 s |

Under `VC_PROBE_FULL=1` `loadSeconds` returns at once: `probe-full` runs before `resource-write`, on the `{}` bootstrap,
where `load()` throws `resource`.

## D10 — RECORD helper and pin set

As R03-G21-03 and R03-G24-02: `pinnedDigest` reads "RECORD" until `host-core` and `host-core-r2` (same tree, exit 0)
print the same `PROBE curriculum-digest`; the RECORD helper never records an Issue;
`SnowflakeFoundryCurriculumPinSetTests` fails while any pin reads "RECORD" and runs last
(`pin-set`). The expected value is the model's
`b1f46071…5aa02`; a differing Swift digest is a Swift draw-order bug to find by the first differing entry, never a
model change (pre-mortem).

## D11 — CI (clarify Q5)

`SnowflakeFoundry` is in group a (`.github/workflows/ci.yml:295-296`); latest local mirror 335.4 s
(`R03-G25-02.ci-mirror-a`, exit 0), before it 344.1 s (`R03-G24-02.ci-mirror-a`). Added serial CPU (estimate): the
recompile about 33 s, proofs and oracles about 13 s, the CI-mode probe about 3 s, compiler and curriculum tests
(counterexamples, tampers) about 5 s: about 55 s, roughly 25 … 40 s of wall time under the parallel runner. Aurora
Geode's curriculum (R03-G23-03) and Geode Locksmith's (R03-G25-03) join the same group; `ci-mirror-a` is measured on
the tree that holds whichever have landed. Above 432 s the evidence note records it; at 459 s or more (or stopped at
540 s) `SnowflakeFoundry` moves to group e (`ci.yml:332-333`, holding `PendulumTimeglass`) with `ci-mirror-e` and
`ci-mirror-a-r2`; a new group g alone (f is Color Vaults) should `ci-mirror-e` reach 459 s.

## D12 — Variety, world, tier, resource

`LevelVarietyPlanner.planCurriculum` with scope "r03-g24", palettes hoarfrost, glacier, aurora-ice, dawn-rime,
polar-night, ranges dendriteGlow 0.8 … 1.2, facetSheen 0.85 … 1.15, growthPace 0.9 … 1.1 (the spec's proposal,
accepted); world = index / 10 + 1, tier = world. Resource size (estimate): the 100 canonical levels take 30,179
bytes (model; largest 474), so the
whole file, with witnesses, notes, variety and keys, has 79,251 bytes (first estimate 55 … 75 KB; R03-G21-03: 66,233).

## Analyze findings (2026-12-26)

- **The contract compiles.** `compiler.md` and `hex-symmetry.md` were compiled with trivial game bodies and the real
  shared helpers in an export of the packages (debug and release, with `@testable`): `assemble`, `joinBands`, `fillOne`,
  `repaired`, `accept`, `validate`, `isTaught` and `decodeCatalog` take the declared closures, and a probe test ran
  them. The contract as written at plan did not fit: `Accepted` was undeclared and the band assembly needs an authored
  check with an `inout` seen set (amendment A2 in tasks.md).
- **Counts.** Snowflake Foundry's own declarations grow by 69, 136 → 205. VisualCore's count is written "N at T-001,
  + 9": the baseline had moved to exactly the figure expected after the lift, so an absolute figure proved nothing.
- **Costs.** The full probe is split into 13 ranges (D9) and the counter comparison into seven cases (D8; six
  at analyze, one more because band index 3 was halved to stay under 10 s; about
  28 s for all seven).
- **Release tests.** `swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION` builds and runs a `@testable` suite (the
  export, and R03-G17-04 … R03-G19-04's `compile-time` records), so `compile-time` keeps its argv.
