# Data model: R03-G18-03 — Wavefront Weaver curriculum

| Entity | Fields | Rules |
|---|---|---|
| `WeaveRole` | `glider` "g", `dial` "d", `free` "f", `beacon` "b" | anchored: dial, beacon; locked: glider, beacon; a pattern is 1 … 4 roles, not all beacons |
| `WeaveIdea` | `tune`, `slide`, `rock`, `detour`, `shadow`, `duet`, `depth`, `beacon`, `trio`, `stride` | introduced at band indices 0, 0, 1, 1, 2, 2, 3, 3, 4, 4 (bands 1 … 5 in prose); use as in spec §Ideas: `tune` a witness turn, `slide` a witness move, `rock` a rock, `detour` a source whose witness moves exceed the taxicab distance from its start cell to its hidden cell, `shadow` a forbidden cell, `duet` 2 or more non-beacon sources, `depth` 2 or more layers (size z ≥ 2), `beacon` a beacon, `trio` 3 or more sources, `stride` λ below 12 |
| `WeaveRecipe` | size, wavelength, anchored, locked, rockCells, targetCells, forbiddenCells, target, start, slack, idea?, note? | the level's lists in R03-G18-01's stored form; `target` the hidden placement and `start` the level's start, each a `WeaveState` with one cell and one phase per source; builds a level R03-G18-01 accepts at `start` (start ≠ target, checked first: "start"); `isBoard(target)` and `physicalJudge(level, target) == .woven` ("target"); slack 0 … 10; idea non-nil ("idea"); note 1 … 80 characters ("note", after "idea"); generated drafts carry start = target until the walk; the initializer defaults `idea` and `note` to nil |
| `WeaveBandShape` | name, sizes, wavelengths, patterns, rocks, targets, forbidden, mostTargets, mostForbidden, walk, moves, slack, ideas, attempts | checked in this order: name 1 … 32 characters; sizes non-empty, each a valid R03-G18-01 size (3 sides 1 … 4, 2 … 64 cells); wavelengths non-empty, each of 2, 3, 4, 6, 12; patterns non-empty, each 1 … 4 roles, not all beacons; rocks within 0 … 16; targets within 1 … 8; forbidden within 0 … 8; mostTargets targets.upperBound … 8; mostForbidden forbidden.upperBound … 8; walk within 1 … 60; moves within 1 … 12 with moves.upperBound ≤ walk.upperBound; slack 0 … 10; attempts 1 … 10,000; ideas any |
| `WeaveCurriculumManifest` | id, seed, shapes (5), authored (10) | standard: "wavefront-weaver", 0x0000_48bc_147b_ed29 (the archive's first-row seed `48bc147bed29`); constants perBand 20, authoredPerBand 2, bandCount 5, maxNoteLength 80, maxIDLength 64; internal keyID "ww-key", keyBudget 60, maxNameLength 32, moveBounds 1 … 12, slackBounds 0 … 10, attemptBounds 1 … 10,000, standardSeed, standardIdeas, standardShapes, standardAuthored (2,000 attempts per generated level in every standard shape) |
| `WeaveCurriculumEntry` | index, band, world, tier, slot, attempt, authored, level, target, moves, moveCount, solutionCount, work, repairs, contrast, idea?, note?, palette, variety | band = index / 20 (0 … 4); world = index / 10 + 1, tier = world; authored = index mod 20 < 2; level id `ww-NNN`, start the walked start, budget = moveCount + slack; target the hidden placement; moveCount = moves.count; solutionCount 1; work = searchWork + states; repairs 0 … 8; contrast required (W6), a `WeaveContrast`; slot = filler position 2 … 19 for a generated entry, position 0 or 1 for an authored one; attempt = the accepted attempt (0-based), 0 for an authored one |
| `WeaveCurriculumError` | manifest, shape(band:reason:), recipe(index:reason:), exhausted(band:level:rejections:), schema, digest, resource | reason code "r3-g18.curriculum"; `CurriculumFillFailure`, `CurriculumStoreFailure` (and so `CurriculumManifestFailure`); besides the manifest reasons the compiler throws shape "band" (a band outside the manifest) and "position" (a slot outside 2 … 19 or a placed index outside the entry's band), and manifest "variety" (no variety for an index) |
| `WavefrontWeaverCurriculum` | id, seed, entries (100), rejections | digest over `<fingerprint> <moveCount> <target.line>` per entry, id "wavefront-weaver"; schema 1; resource "WavefrontWeaverCurriculum"; internal idPrefix "ww", maxRepairs 8 (W5); stored digest 83abe76942f8313043aef586c03df96ee8e4482930667427f51567ae0dc69842 (pinned, equal to the model) |
| Draft (internal) | a `WeaveRecipe` with start = target, the shape's slack, no idea and no note | the output of `draft` (spec clarify Q2 steps 1 … 5); `generate` adds the twin test (step 6) |
| Probe level (internal) | a `WavefrontWeaverLevel` | the recipe's level ("ww-key", budget 60) at the probe start = the hidden placement after `firstMove`; nil first move → `frozen`; refused → `invalidLevel` |
| Pair swap (internal) | a `WeaveState` | the hidden placement with sources i < j exchanging cell and phase, for both movable and (both tunable or equal phase), lexicographic pair order |
| Key image (internal) | forbidden [[x, y, z]], rocks [[x, y, z]], size [sx, sy, sz], sources [[x, y, z, φ, anchored, locked]], targets [[x, y, z]], wavelength λ | one per `LatticeSymmetry` element of the size (8, 16 or 48); hidden placement; rows sorted ascending; encoded with sorted keys |

Indices: band indices are 0 … 4 in code, the stored `band` field and the idea introduction; prose bands 1 … 5. Cells
are indexed x + sx · (y + sy · z) (x fastest, `WavefrontWeaverLevel.cells`). Source ids "s<k>"
(`WavefrontWeaverField.sourceID`); axes 0 … 5 (+x, +y, +z, −x, −y, −z, `LatticeAxis`); turn directions +1 or −1.
Domain vectors: per source in order its cell index if movable, then its phase if tunable (`domainSizes` order).

State transitions: none (immutable values). The candidate pipeline: lattice, wavelength and roles → sources → rocks →
contour (first target, phases, further targets) → forbidden cells → twin-free → probed and repaired → walked → level →
accepted → taught → unseen → entry; each arrow may reject with the reasons of spec clarify Q2, in this order:
`blocked`, `twin`, `frozen`, `invalidLevel`, the probe's `uncertified`, `targetFails`, `unsolvable`, `undecided`, the
repair's `ambiguous`, `walk`, `invalidLevel` (the level at the start), `targetFails`, `invalidLevel` (a thrown solver
error), `stranded`, the shared acceptance verdicts (`trivial`, `unsolvable`, `undecided`, `uncertified`, `ambiguous`,
`targetFails`, `outOfBand`, `overBudget`, `noContrast`, `unverified`), `untaught`, `duplicate`.

Stored entry (spec Q8): `attempt`, `authored`, `band`, `contrast` ({`move`: row, `reason`: the judgement's
`canonicalText`}), `idea` and `note` (absent when nil), `index`, `level` (canonical level JSON object), `moveCount`,
`moves` (rows ["s<k>", "move", axis 0 … 5] or ["s<k>", "turn", +1 or −1]), `palette`, `repairs`, `slot`,
`solutionCount`, `target` ({"cells": rows [x, y, z], "phases": […]}), `tier`, `variety`, `work`, `world`. Document:
`digest`, `entries`, `id`, `rejections`, `schema` (1), `seed` (16 lowercase hex digits). No certificate is stored.
