# Research: R03-G04-03 — Harmonic Archipelago curriculum

## §0 Audit of what exists (read-only, 2026-12-04)

- `HarmonicArchipelagoField.samples(_:bridge:settings:tick:)` returns the M + 1 walkway points of a bridge at a
  membrane tick; the lift of sample k is A · sin(π n k / M) · cos(θ + n · Ω · t) summed over the from-island's mode and
  fixed modes at k and the to-island's mode at M − k. At drift 0 every tick is the same.
- `HarmonicArchipelagoSolver.solve(_:start:budget:)` gives `solved`, `trivial`, `unsolvable` or `undecided`; the
  witness holds target, tunes, fewest moves, solving count, work, contrast and certificate (`ProductRefutation`, whose
  `solutions` lists the solving value vectors in odometer order).
- `HarmonicArchipelagoReplay.verify(_:witness:)` checks tunes and sets from the start (sets within the budget);
  `verifyCertificate(_:_:)` re-checks a certificate from the level alone and returns its solution count.
- `HarmonicArchipelagoField.settingsCount(_:)` and `judgementDigest(_:)` (≤ 4,096 settings).
- `CurriculumBandFiller.fill`, `StoredJSONValue`, `LevelVarietyPlanner.plan(_:seeds:bands:)` and `VarietySpec`
  exist in VisualCoreSimulation (R03-G03-03).
- The three earlier curricula each hold `isSlug`, `hex(UInt64)` and seed parsing (`utf8.count == 16`, `UInt64(_,
  radix: 16)`); Ripple and Prism hold `joined`; all three build "<id>\n" + lines and hash with `StableHash`.

## D1 — Shared curriculum text

- **Decision:** `CurriculumText` in VisualCoreSimulation with `isSlug(_:maxLength:)`, `seedHex(_:)`, `seed(hex:)`,
  `joined(_:)` and `catalogDigest(id:lines:)` (spec clarification 5). The three games keep their internal helper names
  and forward to it (one-line bodies), so no call site changes and every pin stays.
- **Rationale:** the fourth copy would break the reuse ruling; forwarding keeps each game's diff minimal.
- **Alternatives:** a generic curriculum container (rejected in clarification 5); moving call sites (more churn, no
  gain).

## D2 — Constructive generation

All draws come from the given `SeededRandom` in this fixed order. Unit u = 16,384 grid units.

1. **Islands.** Island 0's lattice cell is (0, 0); island i ≥ 1 draws a parent among 0 ..< i, then one of the 8
   neighbour cells of the parent's cell (offsets −1 … 1 per axis, not both 0) that is still free, in a fixed order from
   a draw; a cell is free when no island holds it and both coordinates lie in −3 … 3 (so |x|, |y| ≤ 196,608 within the
   anchor plane's 200,000); none free: nil. The anchor is (4u · a, 4u · b, u · c) with c drawn in 2 … 6. Bridge i − 1
   joins the parent (from) and island i (to); bridges form a tree and share islands by construction.
2. **Oscillators.** The tuned islands are the first `tuned` of a partial Fisher–Yates over the islands (count drawn in
   the shape's range). A tuned island has `modeCount` distinct mode numbers from 1 … 6 (partial Fisher–Yates, sorted),
   `stepCount` steps, an amplitude even in u/2 … u and a phase 8,192 · j + r (j 0 … 7, r 1,024 … 7,168). A fixed
   island has one mode 1 … 6, one step, an amplitude even in u/4 … u/2 and a phase 0 … 65,535.
3. **Overtones.** The count from the shape; the first ones of a partial Fisher–Yates over the bridges each get one
   fixed mode (mode 1 … 8, amplitude even in u/8 … u/4, phase 0 … 65,535).
4. **Drift and clearance.** Drift drawn in the shape's range (0 when absent). Clearance u/8 when the shape has it,
   else 0.
5. **Target.** Per tuned island a mode index and a phase step, uniform.
6. **Stones.** Per bridge, the count from the shape; candidate samples k in 2 … M − 2 whose lift at the target (tick
   0) is at least u/4 in magnitude; the first `count` of a partial Fisher–Yates over them, sorted by k; too few: nil.
   Each stone's centre is the rounded mean of sample k over ticks 0 … 6 and its radius u/8 plus the largest distance
   from that centre to the 7 positions (rounded up); orders follow k.
7. **Volumes.** The count from the shape; each takes up to 16 draws of (a uniform setting other than the target, a
   bridge, k in 2 … M − 2) and keeps the first whose sample at tick 0 is farther than u/4 + u/8 from every target
   sample of every bridge at every tick; a sphere (a = b) of radius u/8 there. A volume without a fitting draw: nil.
8. **Start.** Up to 64 draws of one mode index and one phase step per tuned island until the tune distance Σ
   `RingTurns.distance` to the target lies in the shape's tunes; else nil. Fixed controls start at 0.

- **Rationale:** stones on the target's own samples and volumes clear of it make the target win by construction
  (checked again by the judge); a tree of neighbouring cells keeps bridges short and mostly apart; the phase residue
  rule removes exact mirror ties at drift 0.
- **Alternatives:** random stones checked afterwards (acceptance collapses); arbitrary anchors (long crossing
  bridges, clearance failures).

## D3 — Uniqueness repair

- **Decision:** at most 3 rounds, each a solve of the level (id "ha-key", budget 50, work budget 1,000,000); while it
  reports more than one solving setting and a certificate, the certificate's first solution other than the target
  gives one added constraint the target meets and that solution breaks: the first (bridge, k) in bridge then sample
  order with k in 2 … M − 2, no stone of that bridge at k, fewer than 6 stones on the bridge and 24 in all, the
  target's lift at least u/4, and the competitor's tick-0 sample farther than 3 · u/8 from the target's — a stone is
  inserted there (orders renumbered by k); else, with fewer than 16 volumes, a volume at the competitor's first such
  sample; else the recipe is returned as it stands.
- **Rationale:** mirrors Prism's repair; each added constraint keeps the target valid and removes at least the named
  competitor.

## D4 — Ordering, ids and digest

- **Decision:** spec clarification 4; ids `ha-001` … `ha-100`; budget min(50, tunes + slack); the digest through
  `CurriculumText.catalogDigest` with lines `<fingerprint> <tunes> <modes>|<steps>`.

## D5 — Stored resource

- **Decision:** schema 1, sorted keys, no whitespace, LF; keys `digest`, `entries`, `id`, `rejections`, `schema`,
  `seed` (16 hex digits). An entry holds `band`, `contrast` ({island, phase, by, reason} with reason as the judge's
  reason text `stone.b.s`, `volume.b.v` or `crossing.a.b`; absent when nil), `fewestMoves`, `idea` (absent when nil),
  `index`, `level` (`StoredJSONValue` of the level's canonical JSON), `note` (absent when nil), `palette`,
  `solvingSettings`, `target` ({modes, steps}), `tuneCount`, `tunes` ([[island, phase 0/1, by]]) and `variety`.
- **Rationale:** as the three earlier games; the level's own canonical JSON keeps its fingerprint.

## D6 — Test time

- **Decision:** T-R03G0403-002 times one solve of a band-5-shaped level (20,736 settings, 5 bridges, 10 pairs) on the
  host. If one solve exceeds 0.2 s, band 5 uses 8 segments per bridge (pairs cost segments²); the change is recorded in
  the implement log and the spec table. Compilation runs one band per test case; brute force only on bands 1–4.
- **Rationale:** measured, not guessed; the fallback keeps every rule.
- **Result (2026-12-04, `R03-G04-03.probe-r3`):** one solve of the hand-built band-5 level takes about 0.57 s with
  16 segments and 0.33 s with 8 on the host (debug build; about 130 visited nodes, so the evaluators' per-node cost
  dominates). Both exceed 0.2 s, so band 5 uses 8 segments per bridge; bands 1–4 keep 16.

## D7 — Authored levels

- **Decision:** 10 recipes written in code by agent C, the first 2 of each band, each passing every check with tunes
  1 … 50 and its own slack, and using its band's ideas (spec clarification 3).

## D8 — Variety

- **Decision:** `VarietySpec(scope: "r03-g04", palettes: ["lagoon", "aurora", "ember", "tidal", "dusk"], ranges: glow
  0.6 … 1.0, hueShift −0.08 … 0.08, membraneScale 0.8 … 1.2)`; `LevelVarietyPlanner.plan` gets the level seeds
  `derive(seed, index: i)` for i in 0 ..< 100 and the bands `i / 20`. An internal static of the compiler.

## Tuning (T-R03G0403-012, 2026-12-04)

- **Manifest:** unchanged. The first full compile fills every band (`R03-G04-03.host-core`): 162 rejections in all
  (78 `ambiguous`, 82 `noCandidate`, 2 `targetFails`), generated band medians 2, 3, 5, 6, 7 tunes (strictly rising),
  about 25 s for all five bands on one thread.
- **Test time:** the curriculum class first took 121 s on the host. Run serially, the brute force used 315 of 371
  CPU seconds: one band-4 judgement costs about 1.9 ms, and both the full-space brute force and
  `PuzzleValidator.certify` (whose goal test is that judgement) judged all 4,096 settings of each level (about 7.5 s
  each per level). Two test-side changes, no check removed:
  - the brute force tabulates the public `bridgeHolds` once per pair of local settings (a bridge reads only its two
    islands) and judges in full only the settings that pass every bridge;
  - `certify` runs on the puzzle's own moves with the goal test answered from that solved set
    (`ScreenedArchipelagoRules`), the same predicate on every setting `apply` can reach.
  The class now takes 25 to 30 s (`R03-G04-03.host-core-r2`, 128 tests), and the first run's full-space brute force
  agreed with the stored catalog on all 80 levels.
