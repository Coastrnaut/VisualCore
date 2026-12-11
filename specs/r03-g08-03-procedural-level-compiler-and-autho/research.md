# Research: R03-G08-03 — Phase Prism curriculum

## §0 Audit of what exists (read-only, 2026-12-10, commit 1703d7ecc)

- `PhasePrismCore` holds the level, crystal, play, puzzle, solver and replay of R03-G08-01/02 and no catalog,
  compiler, manifest or resource; `Package.swift` declares no resources for it. Not a duplicate.
- `PhasePrismLevel.init(id:lanes:layers:chambers:packets:traps:budget:certifiedImpossible:version:)
  throws(PhasePrismError)`; `PrismSetting(phases:harmonics:)`; `PhasePrismCrystal.readout(_:_:packet:) ->
  OpticsReadout` with `numerator(layer:lane:)` and `denominator(layer:)`; `PhasePrismSolver.solve(_:start:budget:)`
  with `PrismWitness.certificate?.solutions: [[Int]]` (domain-index vectors in `variables` order, odometer order).
- `CurriculumBandAssembly.assemble` is called by six compilers (Gradient Locksmith, Color Alchemy Spires, Harmonic
  Archipelago, Prism Symphony, Ripple Clockwork, Bessel Fountain); Phase Prism is its seventh caller.
- The acceptance chains after the solve (spec, second clarify session) are identical in Color Alchemy Spires,
  Harmonic Archipelago and Prism Symphony; Gradient Locksmith and Bessel Fountain insert `targetFails` after
  `ambiguous`; Ripple Clockwork omits `uncertified` and uses `ClockRejection`; Harmonic Helix checks `targetFails`
  last. Every one computes `overBudget` as moves + slack above the game's largest budget (60).

## D1 — Lifted acceptance verdict

- **Decision:** `CurriculumAcceptance.verdict(_ summary: CurriculumSolveSummary, moves: ClosedRange<Int>, slack: Int,
  largestBudget: Int, replays: () -> Bool) -> CurriculumRejection?` in VisualCoreSimulation, with
  `CurriculumSolveSummary(kind:certified:unique:targetMatches:moveCount:hasContrast:)` and `CurriculumSolveKind`
  (`solved`, `trivial`, `unsolvable`, `undecided`). Optional `certified` and `targetMatches` skip their check when nil;
  `replays` runs only when every earlier check passed.
- **Adopters:** Phase Prism; Color Alchemy Spires, Harmonic Archipelago and Prism Symphony (`targetMatches: nil`);
  Gradient Locksmith and Bessel Fountain (every check). Each keeps its pre-solve checks (`targetFails` on the
  judgement; a thrown solver error is `undecided` in Color Alchemy Spires, Harmonic Archipelago, Prism Symphony and
  Gradient Locksmith and `invalidLevel` in Bessel Fountain and Phase Prism, each unchanged) and its own types.
- **Kept:** Ripple Clockwork (its own rejection type and no certificate check: adopting would change its type and
  its call shape for one fewer copy) and Harmonic Helix (its `targetFails` comes last; reordering could change the
  rejection totals stored in its resource).
- **Alternatives:** a verdict that runs the solver (every solver and witness type differs); forcing one order on all
  eight (stored rejection totals would move).

## D2 — Constructive generation with twin exclusion

- **Decision:** in this order, at most 64 draws per candidate: lanes and layers; chambers placed by shuffling the
  (layer, lane) places and taking non-overlapping ones until the drawn adjustable plus fixed count is met; arms
  (0 when the shape's arm maximum is 0); fixed start phases and adjustable target phases 0 … 3; packets from
  distinct source lanes, the first `dials` of them with a sorted allowed list of the drawn size and a target harmonic
  from it, the others with harmonic 1 (arm maximum 0) or 1 … 4. Twin exclusion, each a redraw: two adjustable chambers
  on one lane pair in consecutive layers; an adjustable chamber that receives no light from any packet at the target;
  a harmonic dial without a fixed odd-arm chamber that receives its light; an adjustable chamber below the deepest
  bead or trap. Beads per packet: its full facets at the target in layers at or below the first chamber in its reach,
  one per drawn layer, the deepest always included; none, or fewer than the shape's minimum → redraw (64 draws, then
  `noCandidate`). Traps: facets dark for every packet at the
  target and on no bead; fewer than the shape's minimum → redraw.
- **Why the harmonic rule:** the seen phase is (h · arm + dial) mod 4, so an adjustable chamber cancels any harmonic
  change by turning its dial by −Δh · arm; only a fixed chamber with an odd arm (distinct seen phases for 1 … 4)
  makes the harmonic observable on its own. A diagnosis of 200 band-3 drafts without these rules (188 ambiguous) found
  a harmonic dial among the competitor's changes in at least 100 and a dial below every judged facet in at least 41
  (counted over the 12 most frequent change patterns).
- **Alternatives:** random crystals with repair only (band 3: 314 of 337 drafts ambiguous); forbidding arms (removes
  the harmonic dial's meaning).

## D3 — Uniqueness repair

- **Decision:** at most 16 rounds; the competitor is the first solving setting other than the target in the
  certificate's `solutions`; facets are scanned by (packet, layer, lane) for the first numerator that differs between
  target and competitor; a full target facet on a layer where the packet has no bead (and fewer than 8 beads) becomes
  a bead; a facet dark for every packet at the target, on no bead, becomes a trap (fewer than 12 traps); otherwise
  the scan continues. No such facet, or 16 rounds without uniqueness → `ambiguous`; no certificate → `uncertified`.
- **Probe:** 1 … 11 of the accepted drafts per band needed at least one repair round (research D6).

## D4 — Ordering, ids, digest and geometry key

- **Decision:** spec clarification 4. Geometry key: `CanonicalJSON.fingerprint` of `{lanes, layers, chambers sorted by
  (layer, lane) as {adjustable, arm, lane, layer, phase}, packets sorted by their canonical encoding, traps sorted by
  (layer, lane)}`, the smaller (as strings) of the level's key and its lane mirror's key. Start phases and harmonics
  are part of the key (a different start is a different puzzle). Digest lines `<fingerprint> <moves> <phases>
  <harmonics>`.

## D5 — Stored resource

- **Decision:** as Bessel Fountain: `CurriculumDocument` schema 1, `CanonicalJSON.encoder`, sorted keys, LF; each
  entry stores band, index, the level's stored fields, the target, the turns as `[variable, direction]` pairs
  (`variable` "chamber.<i>" or "harmonic.<p>", the play's control names), the move count, changed variables, solution
  count, the contrast (turn and judgement `canonicalText`), idea and note (authored only), palette and variety.

## D6 — Probe of the band shapes

- **Decision:** the lead's planning probe ran the generator of D2 and the repair of D3 on a Python model of the
  committed light rule (`.autonomy/private/lead-scripts/pp_probe.py` with `pp_model.py`; the model agreed with the
  Swift solver on the 24 R03-G08-02 fixtures). The Swift probe test (`PhasePrismProbeTests`, implement) repeats it on
  the Swift code and records the figures in Tuning.
- **Result (2026-12-10, planning, model, seeds 1000 + band):**

  | Shape | Drafts accepted | Attempts | Ambiguous | No candidate | Repaired | Median work | Largest work | Largest certificate | Largest space | Moves (median) |
  |---|---|---|---|---|---|---|---|---|---|---|
  | b1 | 40 | 43 | 3 | 0 | 1 | 5 | 21 | 16 | 16 | 1–2 (2) |
  | b2 | 40 | 79 | 34 | 5 | 4 | 21 | 85 | 64 | 64 | 3–4 (3) |
  | b3 | 30 | 181 | 84 | 67 | 11 | 64 | 256 | 192 | 768 | 3–5 (4) |
  | b4 | 30 | 140 | 105 | 5 | 6 | 85 | 2,731 | 2,048 | 3,072 | 4–7 (5) |
  | b5 | 30 | 451 | 339 | 82 | 10 | 1,024 | 16,385 | 12,288 | 16,384 | 5–10 (7) |

- **Outcome:** three cells narrowed (spec band table): band 1 moves 1–3 → 1–2 and band 2 moves 2–5 → 3–5 (medians
  were 2 and 2; now 2, 3, 4, 5, 7, strictly rising), band 5 adjustable chambers 4–6 → 4–5 (largest space 65,536 →
  16,384, largest certificate 24,576 → 12,288, acceptance 4.4 % → 6.7 %). With about 15 attempts per accepted band-5
  level, 2,000 attempts per level leave a wide margin.

## D7 — Authored levels

- **Decision:** 10 recipes written in code by agent C, the first 2 of each band, each passing every check with moves
  1 … 60 and its own slack, and using its band's ideas: band 1 `beads` (one chamber, one bead, one turn) and
  `turnBack` (a −1 turn); band 2 `trap` and `fixedChamber`; band 3 `harmonicDial` and `arm`; band 4 `twoPackets` and
  `sharedChamber`; band 5 `wideCrystal` and `practice`.

## D8 — Variety

- **Decision:** `VarietySpec(scope: "r03-g08", palettes: ["quartz", "amethyst", "citrine", "opal", "sapphire"],
  ranges: glow 0.6 … 1.0, beadPulse 0.8 … 1.2, facetSheen 0.85 … 1.15)` through
  `LevelVarietyPlanner.planCurriculum(_:seed:bands: 5, perBand: 20)`. An internal static of the compiler.

## D9 — Test time

- **Decision:** one band per test case; the brute force with the public judgement and `PuzzleValidator.certify` on
  the levels of at most 4,096 settings; every certificate re-checked with `verifyCertificate`. Each class stays under
  30 s on the host (measured in Tuning).

## Tuning (implementation, 2026-12-10)

**Swift probe (T-R03G0803-011, run-check `probe`).** `PhasePrismProbeTests` runs the compiler's own candidate step
(generate, repair, accept, idea check; no duplicate check) per standard shape until 30 acceptances:

| Band | Attempts | Ambiguous | No candidate | Median work | Largest work | Largest certificate | Largest space | Moves (median) |
|---|---|---|---|---|---|---|---|---|
| first-light | 30 | 0 | 0 | 5 | 21 | 16 | 16 | 1–2 (2) |
| traps | 51 | 19 | 2 | 21 | 85 | 64 | 64 | 3–4 (3) |
| harmonics | 132 | 47 | 55 | 64 | 171 | 128 | 128 | 3–5 (3) |
| two-packets | 108 | 73 | 5 | 85 | 1,365 | 1,024 | 1,024 | 4–7 (5) |
| wide-crystals | 366 | 202 | 134 | 1,708 | 16,384 | 12,288 | 12,288 | 5–9 (7) |

The Swift figures agree with the model's (D6) in work and certificate size; the harmonics band accepts more often
than the model (132 against 181 attempts for 30) because a draft with too few beads is redrawn inside `generate`
(agent B's reading, counted as one attempt). Every band accepts within its 2,000 attempts per level by a wide margin.

**Full compile (T-R03G0803-014).** No tuning was needed: the standard manifest (2,000 attempts per band) filled every
band on the first compile with 461 rejections in all (ambiguous 290, noCandidate 167, duplicate 4). The medians of the
18 generated move counts per band are 1, 3, 4, 4.5 and 6, strictly rising. Host compile time per band: 0.04, 0.09,
0.47, 1.82 and 16.0 s (band 5 dominates); the whole curriculum suite took 31 s on the host, the brute-force and
certificate checks of 100 levels included (measured, not asserted). The digest
`eff1263751797ad1d46ef0b802ba9da458e011befcf5c16555fbcd3b2b8d6279` was equal in the writing run and the next host run
and is pinned.

**Test time (T-R03G0803-023).** The 31 s of the curriculum suite came from compiling band 5 twice (`compileBand`
after the shared compile in `bandEqualsFreshCompile`). With the plain call compared on bands 1–4 only (it is
`compileDetailed(…).entries` by construction), the suite takes 13.5 s alone and 17.5 s inside the whole core run.

**CI (T-R03G0803-021).** The commits holding the resource were pushed with 0e1db6c9e; its `ci` run 48695308445 was
queued at the record and is read again before the next gate. The run before it (48682392823, R03-G08-02's record) had
every test job green (round-three half a 18 min, half b 26 min) and `app-build` cancelled at its 45-minute limit on a
slow runner (the run before that built the app in 30.5 min); no source of that run had changed the app.
