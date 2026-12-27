# Data model: R03-G22-03 — Moire Observatory curriculum

Values are immutable `Sendable` structs (contracts/compiler.md). Integers decide every level; the variety record is
the only floating-point data. Model values from the plan model (research D0 … D12). Installed as described (reconciled
2026-12-26, `d8ea3ce4c`); the installed code reproduces the model's catalog digest (`resource-write`).

## Band shapes (standard manifest; plan A4)

| Band | Name | Layers | Pre | Most locked | Sides | Periods | Targets | Most allowance | Most forbidden | Moves | Slack | Attempts | Ideas |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | first-light | 2 | 0 | 0 | 4 … 6 | 3 … 4 | 1 … 4 | 0 | 0 | 1 … 2 | 3 | 2,000 | turn, slide |
| 2 | three-lattices | 3 | 0 | 0 | 5 … 7 | 3 … 4 | 1 … 4 | 0 | 3 | 2 … 3 | 3 | 4,000 | trio, veil |
| 3 | locked-sky | 3 | 1 | 1 | 6 … 8 | 3 … 4 | 2 … 4 | 2 | 4 | 4 … 4 | 3 | 6,000 | lock, stray |
| 4 | wide-field | 3 | 0 | 1 | 9 … 12 | 3 … 6 | 2 … 4 | 3 | 5 | 5 … 5 | 2 | 8,000 | wide, fine |
| 5 | full-observatory | 4 | 1 | 1 | 9 … 12 | 3 … 6 | 2 … 8 | 4 | 6 | 6 … 6 | 2 | 10,000 | quartet, cluster |

Targets "1 … 4" with most allowance 0 means every hidden star is a target (the count draw has one value). Constants:
repair rounds 16, start tries 32, half width 1, veils 0 … min(2, most forbidden), solver budget 40,000, largest
level budget 40.

## Manifest checks (in order; first bad value throws)

id a slug of 1 … 64 characters (`manifest("id")`); exactly 5 shapes (`manifest("shapes")`); exactly 10 recipes
(`manifest("authored")`); per shape in band order (`shape(band:reason:)`, reason the field name): name 1 … 32
characters; layers 2 … 4; prelocked max(0, layers − 3) … layers − 1 (at most three free layers); mostLocked prelocked …
layers − 1; sides within 4 … 12; periods within 3 … 6; targets within 1 … 8; mostAllowance 0 … 8; mostForbidden 0 … 8;
moves within 1 … 40; slack 0 … 10 and moves.upperBound + slack ≤ 40 ("slack"); attempts 1 … 10,000; ideas non-empty. Per
recipe (`recipe(index:reason:)`): band = index / 2 ("band"), position = index mod 2 ("position"), note 1 … 80 characters
("note"), search 0 … 9,999 ("search"). The compiler's `checkAuthored` refuses a recipe whose candidate is rejected (with
the rejection's own reason, for example "strays") or does not use its idea or, at position 0, uses the idea of the
band's second recipe ("idea"). Each check reads one field so that a shape valid but for one field reports that field
(Phase Garden's rule).

## Draft (internal)

`Draft`: width, height, periods [n], locked [indices ascending], hidden (the hidden `MoireSetting`: rotations and
offsets), anchor (x, y), targets (row-major), forbidden (row-major), allowance; the hidden stars are computed. Draw
order: research D3 (1 … 8). Rejections before the repair: `strays` (hidden stars > most targets + most allowance),
`sparse` (hidden stars < least targets).

## Repair (internal)

Probe: `revealing(draft)` (research D2; the public form over a level calls it): free layers ascending, per layer the
dials (rotation 0 … 7 ascending, the one offset lighting the first target) that light every target; odometer product
(first free layer slowest); kept when it lights no forbidden point and shows at most the allowance of strays. Settled at
one. Else the competitor (the first revealing setting other than the hidden one) and the repair of research D5;
`ambiguous` when none applies or after 16 rounds.

## Entry (stored)

| Field | Meaning |
|---|---|
| `index` | 0 … 99, the position in the catalog |
| `band` | 0 … 4 = index / 20 |
| `world`, `tier` | index / 10 + 1 (1 … 10), tier = world |
| `slot` | 0 or 1 authored; filler position 2 … 19 generated (whatever its place after the sort) |
| `attempt` | the attempt index k that produced it (authored: the recipe's search index) |
| `authored`, `idea`, `note` | the recipe's flag, tag and note (absent for a generated level) |
| `level` | the stored level: id `mo-NNN` (`CurriculumText.levelID(prefix: "mo", index:)`), the drawn start, budget = moves + slack, the R03-G22-01 canonical JSON object |
| `target` | the hidden setting as its `MoireSetting.line` (for example "4/1,0/0") |
| `moves` | the witness edits in order, each {layer, dial, value} as `MoireDialEdit`'s canonical form |
| `moveCount`, `solutionCount`, `work` | witness length, 1, solver work |
| `repairs` | the repair rounds |
| `contrast` | the solver's contrast (edit and reason text) |
| `palette`, `variety` | `LevelVarietyPlanner.planCurriculum` (scope "r03-g22") |

Ordering inside a band: two authored levels (positions 0, 1), then the 18 generated sorted by (move count, "mo-key"
fingerprint). Digest line: "<stored fingerprint> <moveCount> <target line>"; digest = `CurriculumText.catalogDigest`
("moire-observatory\n" + lines each + "\n").
Model digest `ab7c58365f08c5a5e7cf9b1b94ab810ec2af23122f0ef899641db2e73a6fd26b`.

## Geometry key (research D12)

`KeyImage` {allowance, forbiddenX, forbiddenY, height, layers [[period, locked 0/1, rotation, offset]] sorted,
targetX, targetY, width}; one per `GridSymmetry.allCases` member; key = `CanonicalJSON.leastFingerprint`. A free layer
enters as [p, 0, 0, 0]; a locked layer as [p, 1, r′, o′] with (r′, o′) the least dial whose lit set on the image sky
equals the image of its lit set.

## Decoder (S1 … S13; contracts/catalog-resource.md)

As installed, S3 … S5 run over all rows first, S6 to the authored tag entry by entry, then S12 and S13.

Not a catalog document → `resource`; S1 schema ≠ 1 → `schema(n)`; then each `resource`: S2 id ≠ "moire-observatory";
S3 entries ≠ 100; S4 a band without 20 entries or an entry whose band ≠ index / 20; S5 an index out of place or a
level id ≠ `mo-NNN`; S6 a level that does not decode (`MoireObservatoryLevel.decode`, any R03-G22-01 refusal); S7 a
flagged level (`certifiedImpossible`); S8 a target that is not a board (`MoireObservatoryPuzzle.isBoard`,
`MoireObservatorySolver.swift:293`) or does not reveal (`physicalJudge`); S9 a witness whose replay from the start
does not reach the target (`PuzzleReplay.replayed` over `MoireObservatoryPuzzle`, which refuses an illegal edit); S10
a move count ≠ the witness length; S11 a budget below the move count; then, per entry as Phase Garden, an unknown
idea, a contrast other than the first breaking edit and its judgement, or a witness that does not `verify` (its
`changedEntries` recomputed as the number of dials in which the target differs from the start, so a padded witness is
refused), an `authored` flag other than (index mod 20 < 2) or an idea and note not present exactly when authored; S12
a geometry key or "mo-key" fingerprint (recomputed, internal `seenKeys(of:)`) shared by two entries; S13 the
recomputed digest ≠ the stored one → `digest`. No solve runs at load: the contrast is the first edit of
`MoireObservatorySky.moves` from the target that does not reveal (at most 48 judgements, on the model's levels at most
a few), `MoireObservatoryReplay.verify` replays the stored edits without searching, and the key is 8 images with one
image dial per locked layer. Budget: `load()` over all 100 entries at most 1.0 s on the host in a debug build,
measured by `load-measure`: 0.102 s, so the fallback below is not used. A scratch decoder in this order took about
0.11 s of CPU (analyze, debug, loaded machine): S12 0.07 s, `verify` 0.02 s, the contrast 0.003 s. Above 1.0 s only
the geometry key of S12 moves, into the host test `storedKeysAreDistinct` over the stored entries. The decoder then
still refuses two entries whose levels are equal once rebuilt with id "mo-key" and budget 40, and keeps every other
check, so it refuses 29 of the 30 tampers; the mirrored copy of mo-061 is the one that test catches. Not re-checked at
load: uniqueness, ideas, tags, notes, band order, world, tier, variety, attempts, repairs and rejections (host tests
prove them).

## Tampers (30; at least one per refusal)

| Refusal | Tampers | Count |
|---|---|---|
| not a document | the file cut in half | 1 |
| S1 | schema 0; schema 2 | 2 |
| S2 | another id; the empty id | 2 |
| S3 | 99 entries; 101 entries | 2 |
| S4 | 21 entries in band 0 and 19 in band 1; two entries' band fields exchanged (the counts stay 20) | 2 |
| S5 | two ids exchanged; mo-001's id "mo-1" | 2 |
| S6 | budget 41; rotation 8; a start that already reveals | 3 |
| S7 | one level flagged | 1 |
| S8 | a target rotation 9; a board target that does not reveal | 2 |
| S9 | an edit on a locked layer (mo-041); a witness that ends off the target | 2 |
| S10 | moveCount + 1 | 1 |
| S11 | budget 1 on mo-021 | 1 |
| idea | an unknown idea tag | 1 |
| contrast | another edit as contrast | 1 |
| `verify` | a padded witness (a dial moved away and back, moveCount raised with it, still within the budget) | 1 |
| authored | mo-003 marked authored; mo-001 without its note | 2 |
| S12 | mo-003 copied into mo-004; a mirrored copy of mo-061 in place of mo-063 (key repeated, fingerprint new) | 2 |
| S13 | one digit of the digest; budget + 1 on mo-001 with the old digest | 2 |

30 in all, each refused with its stated error. Every tamper but the two of S13 carries a digest recomputed from its own
tree, so that only the named refusal can fire. Reordered keys inside a stored level are no tamper: the level is
re-encoded with `CanonicalJSON` before `MoireObservatoryLevel.decode`.

## Authored (standard manifest)

| Id | Idea | Lacks | Search k | Sky | Moves | Note |
|---|---|---|---|---|---|---|
| mo-001 | turn | slide | 20 | 5 × 6 | 1 | Turn a lattice until its lines cross on every marked star. |
| mo-002 | slide | — | 19 | 5 × 5 | 2 | Slide a lattice: its lines shift sideways without turning. |
| mo-021 | trio | veil | 0 | 5 × 7 | 3 | Three lattices now: a star shines only where all three cross. |
| mo-022 | veil | — | 6 | 7 × 7 | 3 | A veiled point must stay dark: no star may shine there. |
| mo-041 | lock | stray | 4 | 8 × 8 | 4 | A locked lattice never moves: tune the others around it. |
| mo-042 | stray | — | 7 | 6 × 6 | 4 | A few stray stars may shine, up to the allowance shown. |
| mo-061 | wide | fine | 263 | 9 × 9 | 5 | The sky is wider now: the same rules over more points. |
| mo-062 | fine | — | 0 | 10 × 9 | 5 | A period of five or six spaces a lattice's lines further apart. |
| mo-081 | quartet | cluster | 6 | 12 × 10 | 6 | Four lattices: every one must cross on each marked star. |
| mo-082 | cluster | — | 7 | 10 × 12 | 6 | Five or more marked stars: reveal the whole constellation. |

Sky = width × height. Fixture fingerprints (stored
level): mo-001 `c01b626a…`, mo-061 `85462a08…`; counterexample levels: pair `c6386907…`, cx-flag `ffed223f…`, fx-b3
`1652acc2…` (full values in the model's `out.txt` §fixture fingerprints).
