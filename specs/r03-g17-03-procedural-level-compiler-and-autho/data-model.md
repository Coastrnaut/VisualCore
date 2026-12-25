# Data model: R03-G17-03 — Photon Orchard curriculum

| Entity | Fields | Rules |
|---|---|---|
| `LatticeSymmetry` (VisualCoreMath) | permutation [Int], reversals [Bool] | permutation a permutation of [0, 1, 2] (image axis j reads source axis permutation[j]; 0 x, 1 y, 2 z); 3 reversal flags; built only as `identity` or by `symmetries(of:)`; cell map p′[j] = size[j] − 1 − p[π(j)] when reversed, else p[π(j)]; nil outside the box or when size[π(j)] ≠ size[j]; axis map of spec clarify Q1; 8, 16 or 48 elements per box, identity first, then (permutation lexicographic, mask 4 · rx + 2 · ry + rz ascending) |
| `PhotonIdea` | `aim`, `wrap`, `tint`, `pinned`, `pair`, `leaf`, `lift`, `bruise`, `trio`, `grove` | introduced at band indices 0, 0, 1, 1, 2, 2, 3, 3, 4, 4 (bands 1 … 5 in prose); use as in spec §Ideas |
| `PhotonRecipe` | size, emitterCells, emitterDirections, emitterHues, prismCells, prismShifts, pinned, fruitCells, fruitHues, leafCells, target, start, slack, idea?, note? | the level's lists in R03-G17-01's stored form; target and start: one direction 0 … 5 per prism (`PhotonSetting`); every pinned prism's start equals its target; builds a level R03-G17-01 accepts at `start` (start does not solve); the target solves (`physicalJudge`, checked without `isBoard`, so a pinned mismatch is "pinned"); slack 0 … 10; idea non-nil ("idea"); note 1 … 80 characters ("note", after "idea") |
| `PhotonBandShape` | name, sizes, emitters, bends, decoys, foliage, turnable, shifts, mostLeaves, moves, slack, ideas, attempts | sizes non-empty, each a valid R03-G17-01 size; emitters within 1 … 4; bends within 1 … 8; decoys within 0 … 7 with emitters.upperBound · bends.upperBound + decoys.upperBound ≤ 8; foliage within 0 … 16; turnable 1 … 4; mostLeaves foliage.upperBound … 16; moves within 1 … 12; slack 0 … 10; attempts 1 … 10,000 |
| `PhotonCurriculumManifest` | id, seed, shapes (5), authored (10) | standard: "photon-orchard", 0x000035b065212463; constants perBand 20, authoredPerBand 2, bandCount 5, maxNoteLength 80, maxIDLength 64 |
| `PhotonCurriculumEntry` | index, band, world, tier, slot, attempt, authored, level, target, turns, moveCount, solutionCount, work, repairs, contrast?, idea?, note?, palette, variety | band = index / 20 (0 … 4); world = index / 10 + 1, tier = world; authored = index mod 20 < 2; level id `po-NNN`; moveCount = turns.count; solutionCount 1; budget = moveCount + slack |
| `PhotonCurriculumError` | manifest, shape(band:reason:), recipe(index:reason:), exhausted(band:level:rejections:), schema, digest, resource | reason code "r3-g17.curriculum" |
| `PhotonOrchardCurriculum` | id, seed, entries (100), rejections | digest over `<fingerprint> <moveCount> <target.line>` per entry, id "photon-orchard" |
| Walk record (internal) | per beam: emitter, cells, hues, finalHue, fruit | cells entered in order (run cells up to the chosen one, prism cells, the end fruit's cell; never the emitter's own); one hue per prism entered; equal to `trace(recipe level at target, emitter:)` `path`, `hues`, `finalHue`, `end = .fruit(fruit)` |
| Draft (internal) | recipe (start = target), beam prisms in placement order, walk records | the output of generate steps 1 … 4 |
| Trace level (internal) | a `PhotonOrchardLevel` | the recipe's level ("po-key", budget 60) at the first non-solving turnable setting in the solver's entry order; nil → `twin` |
| Key image (internal) | emitters [[x, y, z, direction, hue]], fruits [[x, y, z, hue]], leaves [[x, y, z]], prisms [[x, y, z, pinned, shift, target direction]], size [sx, sy, sz] | one per (symmetry, s, r); rows sorted ascending; encoded with sorted keys |

Indices: band indices are 0 … 4 in code, the stored `band` field and the idea introduction; prose bands 1 … 5. Prism
ids "p<k>" (`PhotonOrchardField.prismID`), turn directions +1 or −1.

State transitions: none (immutable values). The candidate pipeline: lattice and emitters → beams walked → decoys and
foliage → turnable prisms → trace level → twin-free → repaired → started → level → accepted → taught → unseen →
entry; each arrow may reject with the reasons of spec clarify Q2, in this order: `blocked`, `loop`, `clash`, `sparse`,
`targetFails`, `invalidLevel`, `twin`, `ambiguous`, `noCandidate`, `invalidLevel`, `targetFails`, the shared acceptance
verdicts (`trivial`, `unsolvable`, `undecided`, `uncertified`, `ambiguous`, `targetFails`, `outOfBand`, `overBudget`,
`noContrast`, `unverified`), `turnsMismatch`, `untaught`, `duplicate`.

Stored entry (spec Q8): `attempt`, `authored`, `band`, `contrast` ({`reason`, `turn`: [prism id, ±1]}), `idea` and
`note` (absent when nil), `index`, `level` (canonical level JSON object), `moveCount`, `palette`, `repairs`, `slot`,
`solutionCount`, `target` ({"directions": […]}), `tier`, `turns` (rows [prism id, ±1]), `variety`, `work`, `world`.
Document: `digest`, `entries`, `id`, `rejections`, `schema` (1), `seed` (16 lowercase hex digits).
