# Research: R03-G05-03 — Color Alchemy Spires curriculum

## §0 Audit of what exists (read-only, 2026-12-04)

- `ColorAlchemySpiresLevel.init(id:rows:columns:heights:cells:tray:beams:budget:hold:certifiedImpossible:schema:)`
  validates in the order of its file header, checks the stock (each tray count at least the plinths' start use) and
  throws `startSolved` when the start already solves.
- `ColorAlchemySpiresField`: `trace`, `judge` (arrivals, matches, conflicts, reason), `trayLeft`, `moves`, `apply`,
  `judgementDigest` (nil above 4,096 reachable boards) and the evaluators `trayHolds`, `beamHolds`, `pairHolds`.
- `ColorAlchemySpiresSolver.solve(_:start:budget:)` gives `solved`, `trivial`, `unsolvable` or `undecided`; the
  witness holds target, moves (lifts then places), changed plinths, solving count, work, contrast and certificate
  (`ProductRefutation`, whose `solutions` lists the solving rank vectors in odometer order, one rank per plinth in
  cell order over `BoundedStacks` with alphabet = kinds and height = heights).
- `ColorAlchemySpiresReplay.verify(_:witness:)` replays the witness from the start within the budget;
  `verifyCertificate(_:_:)` re-checks a certificate from the level alone and returns its solution count;
  `pipelineParts(_:)` gives the shared pipeline's view.
- VisualCoreSimulation: `CurriculumBandFiller.fill`, `StoredJSONValue`, `LevelVarietyPlanner.plan(_:seeds:bands:)`,
  `VarietySpec`, `CurriculumText` (`isSlug`, `canonicalInteger`, `seedHex`, `seed(hex:)`, `joined`,
  `catalogDigest`), `SeededRandom`, `SeedDerivation`, `PuzzleValidator`. `CurriculumText.swift` imports only
  VisualCoreMath; `LevelVariety.swift` imports VisualCoreParameters.
- The four earlier curricula each define `within(_:_:)` (a range inside bounds) and `resourceData()` (`Bundle.module`
  bytes of `<resourceName>.json`, throwing their own `.resource`); Ripple Clockwork, Prism Symphony and Harmonic
  Archipelago define `levelID(_:)` ("rc-", "ps-", "ha-" and the index + 1 padded to 3 digits) and
  `plannedVariety(_:)` (seeds `SeedDerivation.derive(seed, index: i)` and bands i / perBand for shapes · perBand
  levels into `LevelVarietyPlanner.plan`); Harmonic Helix builds the same id with `String(format: "hh-%03d")` and the
  same plan inline over its ordered levels (100 in a complete catalog).

## D1 — Lifted curriculum helpers

- **Decision:** spec clarification 5. `CurriculumText` gains `levelID(prefix:index:)`, `isWithin(_:_:)` and
  `resourceData(bundle:name:)` (it adds `import Foundation` for `Bundle` and `Data`); `LevelVarietyPlanner` gains
  `planCurriculum(_:seed:bands:perBand:)`. The four games keep their internal helper names as one-line forwards (the
  `resourceData` forward maps nil to its own `.resource` error), so no call site changes and every pin stays.
- **Rationale:** a fifth copy would break the reuse ruling; forwarding keeps each game's diff minimal and its
  resource byte-identical (the byte-equality and pinned digest tests of each game prove it).
- **Alternatives:** a generic curriculum container (rejected in clarification 5); moving call sites (more churn, no
  gain).

## D2 — Constructive generation

All draws come from the given `SeededRandom` in this fixed order; a partial Fisher–Yates draws `random.int(i ... n − 1)`
for position i.

1. **Cells.** A full Fisher–Yates over the cells 0 ..< rows · columns; the first `rocks` (count drawn in the shape's
   range) are rocks, the next `fixed` (drawn) are fixed spires, the rest plinths.
2. **Kinds.** `kinds` distinct transfers by a partial Fisher–Yates over 1 … 11, sorted ascending.
3. **Target.** For each non-rock cell in row-major order, up to 8 draws of a height (fixed spires 1 … heights,
   plinths 0 … heights) and that many kinds (uniform), keeping the first stack with no conflict against an already
   drawn neighbour (the same kind at the same height). A fixed spire without a fitting draw, or a target without any
   plinth disc: nil. Fixed spires keep their target stack as stored.
4. **Beams.** The candidate lines are (height, axis, index) for heights ascending, rows then columns (rows only when
   the shape says so), whose cells hold a target plinth disc at that height; a partial Fisher–Yates takes the first
   `beams` (count drawn). Then each target plinth disc (cells in order, heights ascending) not under a chosen beam of
   its height adds its row line at that height, or (both axes only) its column line when the row line is chosen
   already. A final count outside the shape's range or above
   12: nil. Beams are sorted by (height, axis row first, index); each source is drawn 0 … 11, and its target is the
   arrival of the target's trace computed by the field's integer rule (the hue turned by the transfer of the disc at
   the beam's height on each non-rock cell of the line in travel order).
5. **Tray.** Per kind, count = target use + spare (spare drawn in the shape's range), at least 1; above 9: nil.
6. **Start.** Up to 64 draws: an edit count in 1 … moves.upperBound, then per edit a plinth (uniform) and a lift of
   its top disc (when it has one and a coin says so) or a place of a drawn kind (when the stack is not full and the
   tray has one left). The first start whose `BoundedStacks.distance` sum to the target lies in the shape's moves and
   that is not the target is kept; else nil.

- **Rationale:** beams over the target's own discs with targets read from its trace make the target win by
  construction (the judge checks it again, `targetFails` otherwise); covering every target disc gives every disc a
  reason to be there; the tight tray removes most spare-disc second solutions (spec counterexample 1).
- **Alternatives:** beams drawn independently of the target (most cross no disc); random targets checked afterwards
  (acceptance collapses).

## D3 — Uniqueness repair

- **Decision:** at most 3 rounds, each a solve of the level (id "cas-key", budget 50, work budget 1,000,000). While
  it reports more than one solving stacking and a certificate, the certificate's first solution other than the
  target (decoded with `BoundedStacks.stack(at:)`) gives one change the target keeps and that solution breaks, tried
  in this order:
  1. **Tray:** the first kind the competitor uses more often than the target and whose count is above both the
     target's and the start's use, and for which max(target use, start use, 1) is below the competitor's use: its
     count is lowered to that value. (The last condition was added in implementation, 2026-12-04: without it a count
     already at 1 would be "lowered" to itself, a change that breaks nothing; with it the step always breaks the
     competitor, as the rationale requires.)
  2. **Rock:** the first plinth (cell order) where the competitor holds a disc, the target and the start are empty:
     it becomes a rock (arrivals and pairs of the target are unchanged).
  3. **Beam:** the first (plinth, height) where the competitor's stack differs from the target's and the target has
     a disc at that height: its row line at that height, else its column line, when no beam is on it, fewer than 12
     beams exist, and the competitor's trace on that line arrives at a hue other than the target's (source 0, target
     the target's arrival); beams re-sorted.
  4. Else the recipe is returned as it stands (the candidate is then rejected as `ambiguous`).
- **Rationale:** mirrors the earlier repairs; each change keeps the target valid and removes at least the named
  competitor.

## D4 — Ordering, ids and digest

- **Decision:** spec clarification 4; ids `cas-001` … `cas-100` through `CurriculumText.levelID(prefix: "cas",
  index:)`; budget min(50, moves + slack); the digest through `CurriculumText.catalogDigest` with lines
  `<fingerprint> <moves> <target>`.

## D5 — Stored resource

- **Decision:** schema 1, sorted keys, no whitespace, LF; keys `digest`, `entries`, `id`, `rejections`, `schema`,
  `seed` (16 hex digits). An entry holds `band`, `changedPlinths`, `contrast` ({`move`, `reason`}, absent when nil),
  `idea` (absent when nil), `index`, `level` (`StoredJSONValue` of the level's canonical JSON), `moveCount`, `moves`,
  `note` (absent when nil), `palette`, `solvingStackings`, `target` (the cells' stacks as arrays of kinds) and
  `variety`. A move is `[cell, kind]` for a place and `[cell, -1]` for a lift; the contrast's reason is the judge's
  reason text (`hue.<beam>` or `conflict.<first>-<second>.<height>`).
- **Rationale:** as the four earlier games; the level's own canonical JSON keeps its fingerprint.

## D6 — Probe of the band shapes

- **Decision:** `ColorAlchemySpiresProbeTests` draws rough levels per band shape (random target, beams over its
  discs, tray at the target's use plus the spare, a start of lifts) and prints the solver's work, certificate size
  and solving count. The lead runs it before the compiler is tuned (T-R03G0503-002).
- **Result (2026-12-04, planning, host, debug build, 20 levels per shape):**

  | Shape | Median work | Largest work | Largest certificate | Uncertified or undecided | Unique |
  |---|---|---|---|---|---|
  | b1 2×3 h1 k2 | 115 | 445 | 297 | 0 | 2 |
  | b2 3×3 h1 k3 | 529 | 6,909 | 5,182 | 0 | 1 |
  | b3 3×4 h1 k3 | 777 | 3,917 | 2,938 | 0 | 4 |
  | b4 3×4 h2 k3 (drafted) | 66,756 | 417,223 | over 65,536 | 9 | 1 |
  | b4 3×4 h2 k2 (kept) | 3,116 | 255,536 | 22,345 | 1 | 1 |
  | b4 3×3 h2 k3 | 2,042 | 53,522 | under 65,536 | 0 | 2 |
  | b5 4×4 h2 k3, 2–3 rocks (drafted) | 848,316 | 1,000,000 | over 65,536 | 17 | 0 |
  | b5 4×4 h2 k2, 2–3 rocks | 12,440 | 195,770 | over 65,536 | 4 | 0 |
  | b5 4×4 h2 k2, 3–4 rocks, tight (kept) | 8,366 | 138,755 | 26,731 | 2 | 6 |

  The kept shapes' 100 solves took 2.5 s in all. Band 1 was probed with 0–1 rocks and both axes, a superset of the
  kept band 1 (no rock and row beams only, so that `rock` and `crossing` are not used before band 2). Narrowing
  followed clarification 2's order (fewer kinds first, then more rocks); the spec table records the kept shapes.
- **Rationale:** a 3-kind plinth over 2 heights has 13 stackings, so a row of 4 plinths has 28,561 assignments
  before its row beam is decided; with 2 kinds it has 2,401.
- **Uniqueness:** only 5–30 % of the rough probe levels are unique, so the repair of D3 and the attempt limits
  (400 per generated level, as the earlier games) carry acceptance; the first full compile reports the rejection
  counts and the lead tunes only the attempt limits if a band does not fill.

## D7 — Authored levels

- **Decision:** 10 recipes written in code by agent C, the first 2 of each band, each passing every check with moves
  1 … 50 and its own slack, and using its band's ideas (spec clarification 3).

## D8 — Variety

- **Decision:** `VarietySpec(scope: "r03-g05", palettes: ["prism", "dawn", "cobalt", "verdant", "ember"], ranges:
  glow 0.6 … 1.0, hueShift −0.08 … 0.08, spireScale 0.85 … 1.15)` through `LevelVarietyPlanner.planCurriculum(_:seed:
  bands: 5, perBand: 20)`. An internal static of the compiler.

## D9 — Test time

- **Decision:** compilation runs one band per test case; the brute force with the public judge and
  `PuzzleValidator.certify` run on the levels whose plinth domain product is at most 4,096 (the judgement digest's
  limit); every level's certificate is re-checked with `verifyCertificate`. Each class must stay under 30 s on the
  host (measured); a class that does not is split by band, never by dropping a check.

## Tuning (T-R03G0503-014, 2026-12-04)

- **Result: no tuning needed.** The first full compile of the standard manifest filled all 5 bands with the
  drafted attempts (400 per level), authored recipes and band table; nothing was narrowed.
- **Measured (host, `R03-G05-03.host-core`, `host-core-r1`):** per-band compile 1.3 s (bands 1–3) and 3.8–3.9 s
  (bands 4–5); the whole catalog 6.0 s; the core class 137 tests in 4.5 s, well under 30 s.
- **Rejection totals:** `untaught` 199, `ambiguous` 166, `noCandidate` 47, `invalidLevel` 41; no other reason.
- **Progression:** moves per band 1–3, 2–4, 3–5, 4–7, 5–11; generated moves non-decreasing within each band; band
  medians 1, 2, 3, 4, 6 (strictly rising).
- **Digest:** `9b05a9f4fd6cb3520afed89bcbd14310774162a2432b765fd076cf30ac9484a3`, equal in the writing run and two
  host runs, pinned in `ColorAlchemySpiresCurriculumTests.pinnedDigest`; the resource is 115,815 bytes.
