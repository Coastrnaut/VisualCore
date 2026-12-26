# Research: R03-G18-03 — Wavefront Weaver curriculum

All facts were checked read-only at commit 62cfe12b2 (unchanged through 0b36abcc3 for the files this feature reads)
and on the specify- and clarify-time exact model of the committed R03-G18-01 rules and R03-G18-02 solver (lead
scratchpad `g1803/`: `wwbase.py`, `compiler.py`, `probe.py`, `authored.py`, `catalog.py`, `validate.py`,
`certify.py`, `cx.py`, `inherent.py`, `clarify_draws.py`, `clarify_twinkey.py`, `clarify_budget.py`,
`clarify_lambda.py` and their `.json`/`.out` outputs, all kept; built on `g1801/` and `g1802/`). Model figures are
labelled as model; the Swift figures are recorded in §Tuning after the probe test runs. Two plan-time model runs were
made with a throwaway script over `g1803/compiler.py` (no file kept in the repository): the small test manifest of
D11 and the cross-band copy of D11; their figures are labelled "plan-time model".

## D1 — Nothing lifted; every game-free step is shared

- **Decision:** no VisualCore change (spec clarify Q7). The compiler calls `LatticeSymmetry` (lifted at R03-G17-03 for
  this game), `CurriculumRepair.repaired`, `CurriculumDraw.competitor`, `CurriculumIdeas.firstTwin` and `isTaught`,
  `PuzzleWalk.walk`, `PuzzleReplay.replayed`, `CurriculumAcceptance.accept`, `CurriculumBandFiller.fillOne`,
  `CurriculumBandAssembly.assemble` and `joinBands`, `CanonicalJSON.leastFingerprint`, `CurriculumManifestCheck`,
  `CurriculumText` and `CurriculumDocument.decodeCatalog`; the free rejection string carries `blocked`, `twin`,
  `frozen`, `walk` and `stranded`.
- **Rationale:** owner reuse ruling 2026-12-03; R03-G17-03 lifted the box-lattice symmetries precisely so this game
  would not copy them. What stays in `WavefrontWeaverCore` is game rule: the hidden-placement draft and its phase rule,
  the pair-swap settings (which sources may exchange is a rule of anchors and locks), the node-separating repair, the
  ideas and the key's image layout.
- **Alternatives:** a shared permutation enumerator (the pair rule needs none); a shared "separate by node set" repair
  (the node is this game's rule); a shared "walked start" helper (`PuzzleWalk.walk` plus `PuzzleReplay.replayed`
  already is one, as R03-G12-03 uses it). All rejected in clarify Q7.

## D2 — The draft and the node helper

- **Decision:** `draft` follows spec clarify Q2 steps 1 … 5 and details 1 … 3 exactly (one `int` call per count and
  per list choice even for one value; cells x fastest; phases `RingTurns.wrapped(−waveNumber · d, count: 12)`). Its
  node lists come from an internal `nodes(_ size: GridPoint, wavelength: Int, state: WeaveState) -> [GridPoint]`: every
  lattice cell in `cells` order whose arrival from every source is 0, the arrival computed exactly as the field's
  `readCell` does (`GridPoint.manhattanDistance(to:)`, `CyclicProfile.travelIndex(waveNumber:distance:offset:)`,
  `RingTurns.wrapped(_:count: 12)`); rocks included, filtered by the caller.
- **Rationale:** the hidden placement is woven, so no level exists at it (the initializer refuses it, `startSolved`),
  and before the first target is drawn no level can be built at all; R03-G18-01's public API must not change
  (clarify rejected an unchecked initializer). The helper adds no rule: it is the field's node predicate over the
  same shared primitives, and the tests require `nodes(size, λ, s) == WavefrontWeaverField.readout(probeLevel,
  s).nodes` for the hidden placement and the competitor on every probe-test draft and catalog level (the readout reads
  the given state, never the level's start). Precedent: Photon Orchard's own beam walk, tested equal to `trace`.
- **Held in reserve:** once the probe level exists, the repair may read nodes through `readout(probeLevel, s).nodes`
  directly; used only if the helper's equality test ever fails, and the tests compare both either way.
- **Alternatives:** building a scratch level at a guessed non-weaving state (another draw-free rule to keep equal;
  rejected in clarify); a new public level-free node API in `WavefrontWeaverField` (changes R03-G18-01's API and pins).

## D3 — The twin test

- **Decision:** `twin(_:)` is `CurriculumIdeas.firstTwin` over the internal `pairSwaps(_:)` (for pairs (i, j), i < j,
  in lexicographic order, a pair being a setting when both sources are movable and both tunable or of equal phase:
  the hidden placement with i and j exchanging cell and phase), target the hidden placement, key the node list over
  every cell (rocks included). Counterexample 1 returns the swap of (0, 1).
- **Rationale:** spec clarify Q2 step 6. A legal swap keeps the multiset of (cell, phase) pairs, so every arrival list
  and every node is kept: any legal pair swap is a twin, and the key comparison always agrees (it costs one node list
  per legal pair, at most 3 pairs). Any legal relabeling contains such a swap, so the pair rule decides every
  permutation (model: 15,000 drafts and the probe test's 889, 0 disagreements). The decoder's W3 uses the pair
  legality alone for the same reason.
- **Check:** the probe test and the compiler tests compare `twin(recipe) == nil` with
  `WeaveCompilerFixtures.relabelTwinAny(recipe) == nil` (every source permutation allowed by anchors and locks, key the
  node list; the model's `relabel_twin_any`) on every draft (SC-R03G1803-009).
- **Alternatives:** permutations (needless); a legality-only test in the compiler (equivalent, but FR-R03G1803-012
  names `firstTwin`).

## D4 — The probe and the first listed move

- **Decision:** internal `firstMove(_ recipe:) -> WeaveMove?` follows clarify detail 4 draw-free: the first source in
  order that has a move; if movable, its first `LatticeAxis` step into a cell inside the lattice holding no rock and no
  source; else its turn +1 (a tunable source always has one); nil when every variable is boxed in (`frozen`).
  `probeStart` applies it; `probeLevel` builds the recipe's level at the probe start (id "ww-key", budget 60; a
  refusal is `invalidLevel`); `probe` solves the probe level from the hidden placement and maps the result as Q2
  step 7 (a thrown `WeaveSolverError` is `invalidLevel`, unreachable for a draft).
- **Rationale:** every move from a woven state changes an arrival at every target (the R03-G18-02 contrast rule), so
  the probe start never weaves and the level builds; the probe changes only a free variable, so the hidden placement
  is a board of the probe level. `moves` never reads the level's start, so the probe level's `moves` at the hidden
  placement equals the draft's first move.
- **Check:** `firstMove(recipe) == WavefrontWeaverField.moves(probeLevel, hidden).first` on every probe-test draft and
  every catalog recipe (`recipe(of:)`).

## D5 — The node-separating repair

- **Decision:** `repair(_:competitor:mostTargets:mostForbidden:)`: while the targets are fewer than `mostTargets`,
  append the first cell (index order) that is a node of the hidden placement, holds no rock, is no target and is no
  node of the competitor; otherwise, while the forbidden cells are fewer than `mostForbidden`, append the first cell
  that is a node of the competitor, no node of the hidden placement, holds no rock and is not forbidden; otherwise nil.
  The internal `repaired(_:mostTargets:mostForbidden:maxRounds:)` runs `CurriculumRepair.repaired` (default
  `maxRepairs` 8) and counts the rounds; the competitor's domain vector is read back with
  `WavefrontWeaverField.state(probeLevel, values:)`.
- **Rationale:** clarify Q2 step 7 and detail 6; only the target and forbidden lists change, so the hidden placement
  stays woven and the competitor loses. Counterexample 2 (`r03-g18-cx-corner`) proves the nil path: the competitor
  (1, 0, 0) phase 7 has the hidden node set, so no cell separates even with 8 and 8 allowed.
- **Model:** at most 6 repair rounds in the catalog (band 5), at most 5 in the 1,000-attempt probe (band 4).

## D6 — The walked start

`started(_:walk:random:)`: the walk length `int(walk)`, then `PuzzleWalk.walk(WavefrontWeaverPuzzle(level:
probeLevel), from: hidden, steps: n, random: &random)` (nil → `walk`), then `PuzzleReplay.replayed` from the hidden
placement. The walk excludes only a move back to the state before the last move (clarify detail 5), so a walk may
come back to a woven state (`invalidLevel` when the level refuses the start) or fold back on a longer cycle
(`outOfBand` from acceptance). Model: `walk` 5 and `invalidLevel` 1 in the catalog compilation.

## D7 — Acceptance

`accept(_:target:moves:slack:)`: `physicalJudge(level, target) == .woven` (`targetFails`); `WavefrontWeaverSolver.solve(
level, start: nil, budget: workBudget)` (a thrown `WeaveSolverError` is `invalidLevel`); `stranded` → `stranded`
before the shared call; `solved` → kind `.solved` with the witness, `trivial`/`unsolvable`/`undecided` → that kind and
no witness; `CurriculumAcceptance.accept` with the summary of spec Q4 (certified `certificate != nil`, unique
`isUnique`, target match, `moveCount`, contrast), `largestBudget` 60 and `replays` = `WavefrontWeaverReplay.verify` on
the level rebuilt with budget moves + slack (flag kept; a refused rebuild is `unverified`). The band's move range is
the only move check (no `turnsMismatch`: the walk length bounds the move count from above). Rejected: mapping
`stranded` to `unsolvable` (R03-G12-03's choice; here it is the reachability half of the contract).

## D8 — The geometry key

As spec clarify Q5: `CanonicalJSON.leastFingerprint` over one image per element of `LatticeSymmetry.symmetries(of:
latticeSize)` (8, 16 or 48); an image is {"forbidden": rows [x, y, z], "rocks": rows [x, y, z], "size": [sx, sy, sz],
"sources": rows [x, y, z, φ, anchored 0/1, locked 0/1], "targets": rows [x, y, z], "wavelength": λ} of the hidden
placement, each row list sorted ascending (`lexicographicallyPrecedes`). Cells through `image(of:in:)` (the image size
equals the size: a kept symmetry maps the box onto itself); phases are not mapped (not a symmetry: a node needs
arrival 0 exactly). `geometryKey` unwraps with `?? CanonicalJSON.fingerprint(identity image)` (never nil; no force
unwrap). The start, budget, slack, id, idea and note are not keyed. The model's key values differ from Swift's (its own
JSON text); only the equalities carry over (100 distinct keys; authored 8 and its five copies one key). Images may be
generated and fingerprinted one at a time if the probe shows pressure; the result is the same minimum.

## D9 — Recompilation in the tests; context lifecycle

- **Decision:** each band recompiles in one parameterized test case through `compileBand` (five cases) and one
  generated slot per band through `compileSlot` (the shared `CurriculumBandFiller.fillOne` with the seen set of the
  band's authored levels and the stored generated entries of earlier slots), required equal field by field to the
  stored entry after `placed`; the full `compile` runs only in the probe's write path. The stored catalog is decoded
  once per process (`static let` in the curriculum suite).
- **Rationale:** FR-R03G1803-010; the model compiles the catalog in 0.4 s (Swift about 5 s, band 5 about 3.4 s), so no
  per-slot split is needed unless a band case nears 30 s (§Tuning). `compileSlot` stays public so the slot proof does
  not copy the filler loop.
- **Alternatives:** per-slot cases (no time need known); copying the filler loop (reuse ruling).

## D10 — Authored recipes

The spec's 10 recipes, found by `g1803/authored.py` with each band's generator from `SeededRandom(derive(derive(S,
1000 + i), k))` and checked on the model (`catalog.py check_authored`): no twin, probe `settled` (0 repair rounds),
unique, certified, the stated moves, a contrast, ideas within the band's and earlier ones. The Swift compiler's authored
check (twin, repair with 0 rounds, level, acceptance with moves 1 … 12 and the recipe's own slack, idea, seen) is the
evidence. Model predictions for the tests (hard: no draw involved): moves 1, 2, 3, 4, 3, 3, 5, 5, 7, 8; budgets 5, 6,
7, 8, 6, 6, 8, 8, 9, 10; work 16, 19, 20, 21, 24, 45, 45, 57, 743, 433; certificates 12, 12, 12, 12, 16, 23, 24, 32,
65, 59; the witnesses and contrasts of the spec table; authored 1's "ww-key" fingerprint at budget 60 begins
`35eaada716dc60ffed7c`, authored 8's `65a704ee12e564980658`; the stored ww-001 fingerprint begins
`92ba12905b07cc131bc4` and its digest line ends " 1 0,0,0p10" (the model's canonical encoding gives the pinned Swift
fingerprints of all 10 committed R03-G18-01 fixtures).

## D11 — Attempts, the standard manifest and the small test manifest

- Attempts 2,000 per level in every band (model: band 5 fills 18 slots in 343 attempts; acceptance about 4.5 %); the
  lead may lower or raise them after the probe (§Tuning), never the shapes' ranges (the probe may only narrow them).
- **Small test manifest** (`WeaveCompilerFixtures.smallManifest`, seed `SeedDerivation.derive(0x5EED_1803, index:
  0)`): λ 12, walk 1 … 3, moves 1 … 3, slack 4, attempts 300, the cumulative standard ideas, the 10 standard authored
  recipes, and one (lattice size, source count) class per band that no other band and no authored recipe has: band 0
  3 × 4 × 1 with 1 source (patterns d, g; no rock; targets 1 … 2; Most T 4, F 0), band 1 4 × 2 × 1 with 1 (g; rocks
  1 … 1), band 2 3 × 3 × 1 with 2 (gd, dg; rocks 0 … 1; forbidden 0 … 1; Most T 6, F 4), band 3 3 × 3 × 2 with 1 (g;
  as band 2), band 4 3 × 4 × 2 with 2 (gd, dg; as band 2). Authored classes: 3 × 3 × 1, 4 × 3 × 1 and 4 × 4 × 1 with
  1 source, 4 × 3 × 1 with 2, 4 × 3 × 2 with 1, 4 × 4 × 2 with 2 and 3, 4 × 4 × 3 with 3. The key keeps the size and
  the source count (a kept symmetry keeps the box), so no generated key repeats across bands. Plan-time model: every
  band fills its 18 slots within 8 attempts per slot (rejections band 1 ambiguous 20, walk 2, duplicate 6; band 2
  ambiguous 7, duplicate 1; band 4 ambiguous 5; band 0 duplicate 2), generated moves 1 … 3.
- **Exhausted band:** band 0 of the small manifest replaced by a shape with 3 × 3 × 1, λ 12, pattern "ff" (two free
  sources: every pair swap is legal, so every draft is a twin), no rock, targets 1 … 1, forbidden 0 … 0 and attempts
  5: `compileBand` throws `.exhausted(band: 0, level: 2, rejections: ["twin": 5])` (plan-time model: twin 5 of 5).
- **Cross-band duplicate:** an x-mirrored copy (permutation (0, 1, 2), reversals (1, 0, 0)) of authored index 2
  (authored 3, 4 × 3 × 1, hidden (1, 1, 0) p11, rock (0, 2, 0), targets (1, 2, 0), (1, 0, 0), start (3, 2, 0) p11;
  the copy: hidden (2, 1, 0) p11, rock (3, 2, 0), targets (2, 2, 0), (2, 0, 0), start (0, 2, 0) p11),
  tagged `trio` with its own note, placed at authored index 8, passes `checkAuthored` in band index 4 (3 moves, ideas
  rock and slide; plan-time model: key equal to authored 3's, fingerprint different, probe `settled`), and `compile`
  throws `.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])` from `joinBands`.

## D12 — Stored format and decoder

The R03-G17-03 layout with Wavefront Weaver names (spec Q8): entry fields `attempt`, `authored`, `band`, `contrast`
({move, reason}; required, W6), `idea` and `note` (absent when nil), `index`, `level` (canonical level JSON object as
`StoredJSONValue`), `moveCount`, `moves` (rows ["s<k>", "move", axis 0 … 5] or ["s<k>", "turn", ±1], custom unkeyed
`Codable`), `palette`, `repairs`, `slot`, `solutionCount`, `target` ({"cells": rows, "phases": […]}), `tier`,
`variety`, `work` (the witness's searchWork + states) and `world`. Decode order and refusals: spec "Stored catalog
refusals" checks 1 … 9 with W1 … W6, then the catalog checks, the digest last. The decoder rebuilds a `WeaveWitness`
for `verify` with `searchWork: work`, `states: 0`, `certificate: nil` (`verify` reads neither). Cost per entry: one
level decode, one judgement of the target, one judgement of the contrast, one move list and one replay; no solve.

## D13 — The digest, the RECORD path and the model's predictions

`CurriculumText.catalogDigest` over the id "wavefront-weaver" and per entry "<fingerprint> <moveCount> <target line>"
(the stored level's fingerprint; `WeaveState.line` of the hidden placement). The pin reads "RECORD" until
`resource-write` writes the resource and two exit-0 host runs print the same value; while "RECORD" the test prints
`PROBE curriculum-digest <value>` and passes (non-failing helper; `WeaverFixtures.checkPin` would record an Issue).
The model digest 83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842 is a recorded expectation: the write
path prints `PROBE curriculum-model-digest equal` or `differ` and every Swift line (`PROBE curriculum-line <index>
<line>`); on `differ` the lead diffs the lines with `g1803/catalog.json`, traces the first differing draw and records
it here; the catalog is not changed to match the model. The test carries only the digest, not the model's 100 lines.

Outcome (2026-12-25): `resource-write` printed `equal`; it, `host-core` and `host-core-r2` printed the same digest
83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842, which is now the pin
(`WavefrontWeaverCurriculumTests.pinnedDigest`), and `host-core-r3` passed with it. No "RECORD" pin remains; the
test's RECORD branch stays only as the documented path for a future re-pin (never sealed with "RECORD").

## D14 — CI

As spec clarify (CI) and plan.md "CI group c": group c (local mirror 297.5 s at R03-G16-03, `ci-mirror-c-r3`), budget
60 s per new suite, 30 s per case, the mirror at most 459 s, else the move to group d with a dated `ci.yml` comment and
`ci-mirror-d`, `ci-mirror-c-r2`. The CI probe test stops each band at 20 accepted (model 28, 73, 78, 165 and 545
attempts, 889 drafts, about 7 s Swift; the `probe` check, 8.6 s); the 1,000-attempt grounding runs only under
`VC_PROBE_FULL=1` (the `probe-full` check, 18.6 s locally), never in CI.

## D15 — Counting draws

The five first-draft fixtures pin draws "counted as `int` calls". `SeededRandom` is `Equatable` and each `int` over a
span of at most 64 consumes one `next()` unless the value falls in the top `UInt64.max % span` values (probability
below 2^−57 per draw), so the compiler tests compare the generator after `draft` (and after `candidate`) with a fresh
`SeededRandom(seed: attemptSeed)` advanced by 9, 12, 12, 11, 14 (draft) and 12, 16, 12, 11, 14 (attempt) `next()`
calls. No counter is added to the production code. For these fixed seeds the comparison is exact; a mismatch is traced
to the first differing draw (clarify), not re-pinned.

## D16 — The probe test's two modes

Attempt k of band b from `SeededRandom(seed: SeedDerivation.derive(0x1803 ^ UInt64(b), index: UInt64(k)))` (the spec's
grounding seeds), empty seen set. Default (CI): stop at 20 accepted or 1,000 attempts; model 28, 73, 78, 165, 545
attempts. `VC_PROBE_FULL=1`: exactly 1,000 attempts per band; model accepted 537, 372, 333, 127, 45. Per band it prints,
as the band finishes, `PROBE band <b> <name> attempts=… accepted=… rejected=[<reason>:<n> …] moves=[<n>:<count> …]
median=… repairs=[<n>:<count> …] repairsMax=… workMedian=… workMax=… certificateMax=… drafts=… twinChecked=…
nodesChecked=… firstMoveChecked=… walkChecked=… keyImages=… keySeconds=… seconds=…` (T-R03G1803-008's field list) and
the model's figure beside it; it asserts only that every band accepts and that the pair rule, the node helper and
`firstMove` agree with their oracles.

## Band table and probe numbers (spec, model)

| Band | Name | Lattices | λ | Patterns | Rocks | Targets | Forbidden | Most T | Most F | Walk | Moves | Slack |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-ripple | 3×3×1, 4×3×1, 4×4×1 | 12 | d, g, f | 0 | 1–2 | 0 | 4 | 0 | 1–3 | 1–2 | 4 |
| 2 | stepping-stones | 4×3×1, 4×4×1 | 12 | g, f | 1–3 | 1–3 | 0 | 6 | 0 | 2–5 | 2–4 | 4 |
| 3 | two-voices | 4×3×1, 4×4×1 | 12 | gd, dg, gg, g | 0–2 | 1–3 | 0–1 | 6 | 4 | 3–6 | 3–5 | 3 |
| 4 | deep-water | 3×3×2, 4×3×2, 4×4×2, 3×3×3 | 12 | gd, dg, gb, bg, gg, g | 0–2 | 1–3 | 0–2 | 7 | 5 | 5–9 | 5–7 | 3 |
| 5 | full-chorus | 4×4×2, 4×3×3, 4×4×3 | 4, 6, 12 | gdb, dgb, gbd, gdd, dgd, ggb | 0–3 | 2–4 | 0–2 | 8 | 6 | 7–12 | 7–10 | 2 |

Allowed ideas, cumulative: `tune`, `slide` | + `rock`, `detour` | + `shadow`, `duet` | + `depth`, `beacon` | +
`trio`, `stride`.

Specify-time probe (model; 1,000 attempts per band from `SeededRandom(derive(0x1803 ^ band, k))`, no seen set):

| Band | Accepted | Rejections | Moves (count) | Repair rounds | Work max | Cert. max |
|---|---|---|---|---|---|---|
| 1 | 537 | ambiguous 271, outOfBand 192 | 1: 296, 2: 241 | 0: 281, 1: 146, 2: 92, 3: 18 | 231 | 192 |
| 2 | 372 | ambiguous 428, outOfBand 120, walk 57, invalidLevel 18, frozen 5 | 2: 178, 3: 142, 4: 52 | 0: 165, 1: 123, 2: 70, 3: 14 | 273 | 192 |
| 3 | 333 | ambiguous 387, outOfBand 213, twin 35, invalidLevel 20, walk 11, frozen 1 | 3: 177, 4: 117, 5: 39 | 0: 159, 1: 132, 2: 38, 3: 4 | 178 | 76 |
| 4 | 127 | outOfBand 543, ambiguous 270, twin 38, invalidLevel 21, walk 1 | 5: 83, 6: 30, 7: 14 | 0: 35, 1: 48, 2: 29, 3: 12, 4: 1, 5: 2 | 1,067 | 280 |
| 5 | 45 | ambiguous 623, outOfBand 283, twin 48, invalidLevel 1 | 7: 29, 8: 10, 9: 5, 10: 1 | 0: 12, 1: 19, 2: 13, 3: 1 | 2,962 | 180 |

Full model compilation (`catalog.py`): 41, 49, 64, 105 and 343 attempts per band; rejections ambiguous 290,
outOfBand 198, twin 18, walk 5, invalidLevel 1 (no `duplicate`); 100 distinct keys and fingerprints; generated medians
2, 3, 4, 5 and 7; at most 6 repair rounds; solver work at most 24, 243, 102, 275 and 2,122 and certificates at most 16,
192, 38, 65 and 189 per band; `validate.py` and `certify.py` 100 of 100. Slot 2 accepted at attempts 0, 1, 3, 4 and 3.
Model digest 83abe769… (recorded expectation, D13).

First drafts (clarify; hard expectations of the compiler tests): attempt 0 of position 2 per band — band 1 4 × 4 × 1
dial (3,1,0) p10, targets (2,0,0), (3,3,0), 9 draft draws, accepted with 2 moves, 0 repairs, line "3,1,0p10", 12
attempt draws; band 2 outOfBand (12, 16); band 3 ambiguous (12, 12); band 4 ambiguous (11, 11); band 5 ambiguous
(14, 14); the full rows are in spec "Model predictions".

## Tuning

Filled at implement (2026-12-25) from the checks `probe` (CI mode), `probe-full` (`VC_PROBE_FULL=1`, the
1,000-attempt grounding of T-R03G1803-023), `resource-write`, `host-core`, `host-core-r2` and `host-core-r3`.

1,000-attempt grounding (`probe-full`, exit 0, 18.6 s for both probe tests); every oracle agreed on every draft:

| Band index | Shape | Accepted / 1,000 | Rejections | Moves (median) | Repairs max | Work median / max | Cert. max | Key images | Seconds |
|---|---|---|---|---|---|---|---|---|---|
| 0 | first-ripple | 537 | ambiguous 271, outOfBand 192 | 1–2 (1.0) | 3 | 17 / 231 | 192 | 7,024 | 2.47 |
| 1 | stepping-stones | 372 | ambiguous 428, outOfBand 120, walk 57, invalidLevel 18, frozen 5 | 2–4 (3.0) | 3 | 26 / 273 | 192 | 4,680 | 3.08 |
| 2 | two-voices | 333 | ambiguous 387, outOfBand 213, twin 35, invalidLevel 20, walk 11, frozen 1 | 3–5 (3.0) | 3 | 52 / 178 | 76 | 3,944 | 1.89 |
| 3 | deep-water | 127 | outOfBand 543, ambiguous 270, twin 38, invalidLevel 21, walk 1 | 5–7 (5.0) | 5 | 165 / 1,067 | 280 | 3,008 | 3.94 |
| 4 | full-chorus | 45 | ambiguous 623, outOfBand 283, twin 48, invalidLevel 1 | 7–10 (7.0) | 3 | 1,175 / 2,962 | 180 | 720 | 8.27 |

Drafts checked per band (pair rule on all 1,000; first move 1,000, 995, 964, 962, 952 with 0, 5, 1, 0, 0 drafts
without a first move; woven after repair 729, 567, 577, 692, 329; walk on every accepted level). The CI mode (`probe`,
8.6 s) stops at 20 accepted after 28, 73, 78, 165 and 545 attempts, equal to the model.

Full compile (`resource-write`, exit 0): 2.89 s (band indices 0 … 4: 0.05, 0.09, 0.07, 0.31, 2.30 s), 100 entries,
72,707 bytes; attempts 41, 49, 64, 105, 343; rejection totals ambiguous 290, outOfBand 198, twin 18, walk 5,
invalidLevel 1; slot-2 attempts [0 1 3 4 3]. The Swift digest
83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842 equals the model's (`equal`), as do ww-003's start and
ww-082's line end, so no draw-order finding arose for D13. `host-core` and `host-core-r2` printed the same digest; it
is pinned (D13 outcome) and `host-core-r3` passed (168 tests in 10 suites, 12.6 s).

Stored catalog against the probe: the full compile's rejections (ambiguous 290, outOfBand 198, twin 18, walk 5,
invalidLevel 1) come from the same reasons as the grounding's, with `frozen` and `duplicate` absent from the catalog
(no cross-band copy arose). The reasons that cannot fire are asserted by
`WavefrontWeaverCompilerTests.theUnreachableReasonsAreGuardedByTheirArguments`: `trivial` (a level at a woven start
is refused before acceptance), the probe's `uncertified` and `undecided` and the shared `uncertified` (per standard
shape the placement space P bounds nodes and certificate entries by 2 · P + 1 ≤ 13,825 < 65,536 ≤ 4,000,000), and the
shared `unsolvable`, `targetFails` and `noContrast` (every small-catalog level's hidden placement weaves, is the
witness's target, and its contrast is the target's first listed move with its judgement). Three stage guards are
asserted by the converge task T-R03G1803-040: the draft's `invalidLevel` for a shape without a size or a pattern
(`WavefrontWeaverCompilerTests.anUndrawableShapeIsAnInvalidLevelNoManifestHolds`: no draw, and the manifest refuses
the shape as `sizes` or `patterns` in every band), the probe's `invalidLevel` for a nil goal after an ambiguous
certified solve (`everyBuiltProbeLevelHasAGoal`, 20 seeded drafts per standard shape, 100 goals, and
`WavefrontWeaverProbeTests.checkProbe` on every probe draft) and the start's second `walk` for a walk that does not
replay (`everySuccessfulWalkReplays`, 98 of the 100 seeded drafts walk and replay to the walked start).

Host suite times (`host-core-r3`): WavefrontWeaverProbeTests 12.6 s (cumulative clock of the parallel run),
WavefrontWeaverCurriculumTests 7.3 s, WavefrontWeaverCompilerTests 4.2 s; every case under 30 s. No attempt limit
or shape changed, so `probe-r2` was not needed (T-R03G1803-024).

### CI read (2026-12-25)

- `ci` run 51886007532 on `90691537f` (a descendant of this gate's last package commit): `completed`, `success`,
  every job green. It followed the cache-rebuilding lift push, as expected. Round-three half c, the group of this
  gate's game, ran 2,017 tests in 135 suites in 1,246.961 s of tests after a 466.09 s build (step 1,726 s), within the
  job's limit. Earlier runs on 0cd2857a6, 666ecfc0c, 7edb7b952, 73db5de29 and 28f6735c4 were cancelled by later pushes
  (concurrency), not by failures. Run 51882630571 (413789c6a) failed in `checks` only (the R03-G20-02 T-002 tick lacked
  the validator's annotation form), fixed by `daa016be3` before 90691537f.
