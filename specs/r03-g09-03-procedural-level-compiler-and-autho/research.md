# Research: R03-G09-03 — Polar Waveglass curriculum

## §0 Audit of what exists (read-only, 2026-12-11, commit c79af7508)

- `PolarWaveglassCore` holds the level, rim, play, puzzle, solver and replay of R03-G09-01/02 and no catalog,
  compiler, manifest or resource; `Package.swift` declares no resources for it (`Package.swift:64-67`). Not a
  duplicate.
- `PolarWaveglassLevel.init(id:base:lenses:gates:shards:budget:certifiedImpossible:version:)
  throws(PolarWaveglassError)` (`PolarWaveglassLevel.swift:231`); `Lens(petals:allowedPetals:amplitude:
  allowedAmplitudes:twist:twistAdjustable:)` with `petalsAdjustable`, `amplitudeAdjustable`, `isAdjustable`,
  `largestAmplitude`; `Gate(spoke:lo:hi:)`; `Shard(sector:lo:hi:)`; `maxIDLength` 32; reason codes "r3-g09.<code>".
- `PolarWaveglassRim.variables(_:)` lists the adjustable dials lens by lens in the order petals, amplitude, twist
  (`PolarWaveglassRim.swift:210`); `domain` gives the sorted allowed list or 0 … 23; `setting(_:values:)` builds a
  setting from a domain-index vector with fixed dials at their start; `dialSteps` sums `RingTurns.distance` per dial.
- `PolarWaveglassSolver.solve(_:start:budget:) throws(PolarSolverError) -> PolarSolverResult` with `.solved`,
  `.trivial`, `.unsolvable`, `.undecided`; `PolarWitness` has `target`, `moves`, `changedVariables`,
  `solutionCount`, `work`, `contrast`, `certificate: ProductRefutation?`, `moveCount`, `isUnique`
  (`PolarWaveglassSolver.swift:72-116`). `ProductRefutation.solutions` lists the solution vectors in entry order.
- `PolarWaveglassReplay.verify(_:witness:)` and `verifyCertificate(_:_:) throws(RefutationError) -> Int`
  (`PolarWaveglassReplay.swift:78, 112`).
- Phase Prism's compiler holds the two steps to lift: `drawStart` (`PhasePrismCompiler.swift:263-288`, 64 tries,
  per variable `random.int((-half)...half)` with half 2 for a phase and `count / 2` for a harmonic, then skip equal,
  skip solving, keep the first whose `dialSteps` lies in the moves) and `competitor`
  (`PhasePrismCompiler.swift:490-495`, the first solution other than the goal, as a setting). Its test calls
  `Compiler.competitor(level, goal:solutions:)` (`PhasePrismCompilerTests.swift:565`), so the wrapper keeps its
  signature.
- `CurriculumAcceptance.verdict` is committed and called by six compilers (R03-G08-03); `CurriculumBandFiller.fill`
  derives seeds as `derive(seed, index: global level index)` then `derive(levelSeed, index: attempt)`
  (`CurriculumBandFiller.swift:107-111`).
- `CurriculumDocument` stores the seed as 16 lowercase hex digits (`CurriculumText.seedHex`,
  `CurriculumDocument.swift:41-46`).
- `project.yml` does not link `PolarWaveglassCore`; the ci workflow's round-three half b filter already names
  `PolarWaveglass` (`.github/workflows/ci.yml:295`).

### Contradictions between the spec and the committed code (for `/speckit-analyze`)

- **C1 Seeds.** Clarify Q3 says seeds come from `SeedDerivation.derive(_:label:)` with "band-<n>" and then
  `derive(_:index:)` per attempt. FR-R03G0903-012 requires the shared `CurriculumBandFiller`, which derives from the
  manifest seed by the global level index, then by the attempt index, with no label. The plan follows the committed
  filler (as Phase Prism does); a band label would need a second filler or a filler change that moves every earlier
  catalog. Proposed amendment: "derive(seed, index: global level index), then derive(·, index: attempt), inside the
  shared filler".
- **C2 Seed text.** Clarify Q4 says `seed` is stored "as a decimal string"; the committed `CurriculumDocument`
  stores 16 lowercase hex digits and refuses any other text on decode. The plan uses the committed form.
- **C3 Stored entry.** Clarify Q4 lists "the start, the witness move count and the solve work"; the spec's input
  schema lists the witness (target, steps, changed variables, solution count), contrast, idea, world, tier and
  variety. The plan stores the union: the start is the level's own lens start values (not stored twice), and
  `work` is stored as the solver's visited-node count.
- **C4 Reuse audit.** Clarify Q2 says the seven other compilers "convert game values differently and stay as they
  are". The audit (D7) finds two exact copies of the competitor pick (Gradient Locksmith, Bessel Fountain). The plan
  keeps the clarified scope and offers their adoption as an optional package.

## D1 — Lifted start draw and competitor pick

- **Decision:** `CurriculumDraw` in VisualCoreSimulation (contracts/curriculum-draw.md). `start` draws, per try and per
  variable in order, one `random.int((-h)...h)` and takes index `((t + shift) % size + size) % size`; it skips a draw
  equal to the target, then one that `solves`, then one whose `distance` is nil or outside `moves`; it returns the
  first remaining draw or nil after `tries`. Input checks come first and consume no random draw. `competitor`
  returns the first solution other than the goal.
- **Why byte identity holds for Phase Prism:** its forwarding `drawStart` passes the target's domain vector (every
  target value lies in its domain, so `firstIndex ?? 0` never takes the fallback), sizes, half widths 2 (phase, size
  4) and `count / 2` (harmonic), its moves, 64 tries, and closures that build the setting with
  `PhasePrismCrystal.setting(_:values:)` from the draft level (whose fixed values equal the target's) and apply
  `judge` and `dialSteps` exactly as today. The random calls, their order and the skip order are unchanged; vector
  equality equals setting equality because the map is one-to-one. `competitor` forwards and converts the vector as
  today. The unchanged resource and pin prove it.
- **Alternatives:** generic over game settings (each game's setting type differs); a second copy in
  `PolarWaveglassCore` (rejected by the reuse ruling).

## D2 — Constructive generation with twin exclusion

- **Decision:** per crystal draw (at most 64), in this order, every value from the attempt's `SeededRandom`:
  1. lens count `int(shape.lenses)`; dial count `int(shape.dials)`;
  2. target petals: the first n of `partialShuffle([1, 2, 3, 4, 5, 6], count: n)` (pairwise distinct);
  3. dial slots: `partialShuffle` of every (lens, kind) with kind in `shape.kinds` (lens-major, kinds in the order
     petals, amplitude, twist), taken in that order, skipping a twist beyond `shape.twistDials`, until the dial count
     is met (too few: redraw);
  4. per lens: target amplitude `int(1...maxAmplitude)`, target twist `int(0...23)`; a petal dial's list: size
     `int(listSizes)` capped at 6, the target plus the first size − 1 of a `partialShuffle` of the other petal
     counts, sorted; an amplitude dial's list: size capped at `maxAmplitude`, likewise from 1 … `maxAmplitude`;
  5. swap rule: two lenses whose target values each lie in the other's domains (twist free or equal) → redraw;
  6. base: 16 · Σ largest allowed amplitude + `int(8...32)`; above 255 → redraw;
  7. target rim crests: 0 or more than 12 → redraw; gates are the crests in spoke order, each window the crest
     radius widened by `int(halfWidth)` below and `int(halfWidth)` above, clamped to 1 … 511;
  8. shards: count `int(shape.shards)`; sectors the first count of `partialShuffle(0 ..< 24)`; per sector gap
     `int(1...6)`, height `int(0...8)`, side `int(0...1)` (1 below when lo − gap − height ≥ 1, else above); a band
     outside 1 … 511 → redraw; shards stored sorted by (sector, lo, hi);
  9. the level ("pw-key", budget 60) must validate and the target must be a board that `judge` solves → else redraw;
  10. start: `CurriculumDraw.start` with half widths 6 (twist) and ⌊size / 2⌋ (petal, amplitude), 64 tries; nil →
     `generate` returns nil (`noCandidate`), as Phase Prism's does.
- **As built (T-R03G0903-036, 2026-12-11):** the order above is the code's; step 9 also requires the target to be a
  board of the level (`PolarWaveglassPuzzle.isBoard`), and a sector without a defined sweep redraws.
- **Band kinds:** band 1 draws only amplitude and twist dials (spec table "1 (twist or amplitude)"; `petalDial` is
  introduced in band 2), so a correct generator never meets `untaught`.
- **Why the twin rules:** spec clarification 2 (exhaustive over two lenses: 3,487 twin classes, none mixing distinct
  and equal petals) and counterexample 1. Without them band 5 of the model met 8 identical-rim twins in 108 drafts.
- **Alternatives:** gates drawn independently of a target (mostly unsolvable); random windows with repair only
  (identical-rim twins cannot be repaired).

## D3 — Uniqueness repair

- **Decision:** at most 16 rounds; each builds the "pw-key" level at budget 60 and solves it; while it is solved with
  more than one solving setting, the competitor is `CurriculumDraw.competitor(goal: target vector, solutions:
  certificate.solutions)`. Separators in order: the lowest gate whose competitor radius differs from the target's:
  `hi = rc − 1` when rc > rt, else `lo = rc + 1` (the target stays inside); else the first sector 0 … 23 whose swept
  interval differs where the competitor exceeds the target: a shard `[th + 1, ch]` above or `[cl, tl − 1]` below,
  not equal to an existing shard, while shards < `shape.shards.upperBound` (authored recipes are never
  repaired). No separator, or 16 rounds without uniqueness → `ambiguous`; no certificate → `uncertified`; a
  refused level or solve → `invalidLevel`.
- **As built (T-R03G0903-036, 2026-12-11):** a narrowed window is clamped to the old one (`hi = min(hi, rc − 1)`,
  `lo = max(lo, rc + 1)`); only the first separating sector is tried, and when its shard is already present or the
  shard count has reached min(`shape.shards.upperBound`, 24) the repair returns nil (`ambiguous`) without trying a
  later sector; a competitor equal to the target or off the board also returns nil.
- **Counterexamples 2 and 3** fix the expected rounds: from w = 16 four narrowing rounds end at 146 … 159; the mirror
  twin needs the sector-0 shard 164 … 169.

## D4 — Seeds, ordering, ids and digest

- **Decision:** seeds as the shared filler derives them (C1). Ordering and ids as spec clarification 4: authored
  first in written order, then generated by (moves, fingerprint of the "pw-key" level); ids
  `CurriculumText.levelID(prefix: "pw", index:)`; final budget moves + slack (at most 60). Digest:
  `CurriculumText.catalogDigest(id:entries:line:)` with lines `<final level fingerprint> <moveCount>
  <target.line>`. World `index / 10 + 1` (0-based index) and tier equal to the world (the archive gives world w the
  complexity tier w, round3.md lines 1130-1139).

## D5 — Geometry key

- **Decision:** `CanonicalJSON.fingerprint` of `{base, lenses, gates, shards}` with lenses sorted by their canonical
  encoding (lens order is not part of the puzzle), gates by spoke, shards by (sector, lo, hi); the smallest over the
  images under the dihedral maps of spec clarification 4: rotation by k (spoke s → s + k, sector → sector + k, every
  twist and start twist t → t + petals · k, all mod 24) for each k in 0 … 23 admitted (for every lens, petals · k mod
  24 equal over its allowed petals), each with and without the reflection (spoke s → −s, sector k → −k − 1, twist
  t → −t). At most 48 images. Start values and windows are part of the key (a different start is a different puzzle).
- **Note:** lens sorting goes beyond clarification 4's wording (which names shards) and follows its intent ("listed
  in another order"); analyze may record it.

## D6 — Stored resource

- **Decision:** as Phase Prism: `CurriculumDocument` schema 1 with `CanonicalJSON.encoder`, sorted keys, LF; each entry
  stores band, index, world, tier, authored, the level's canonical JSON object (`StoredJSONValue`), the target, the
  moves as `[controlID, direction]` rows (`lens<i>.petals|amplitude|twist`), moveCount, changedVariables,
  solutionCount, work, the contrast (move row and judgement `canonicalText`), idea and note (authored only), palette
  and variety. Decode re-checks each level with `PolarWaveglassLevel.decode`, parses rows with
  `PolarVariable(controlID:)`, parses the judgement text, checks world, tier and moveCount, then the digest.

## D7 — Reuse audit of the other seven compilers (read-only, 2026-12-11)

| Compiler | Start draw | Competitor pick |
|---|---|---|
| Gradient Locksmith | own (`drawStart`, line 716; sectors and drivers) | exact copy: `for solution in certificate.solutions where solution != goal { return solution }` (line 283) |
| Bessel Fountain | own (line 732; pump and levels interleaved with draws) | same pick, then terms (`competitor`, lines 325-337) |
| Color Alchemy Spires | own (line 837; stacks and tray) | filters by length and converts first (line 372) |
| Harmonic Archipelago | own (line 747) | filters by length and converts first (line 344) |
| Prism Symphony | own (line 786, `drawStarts`) | converts to full indices first (lines 238-246) |
| Ripple Clockwork | own (line 584; dials and selectors) | none |
| Harmonic Helix | own (line 510) | none |

- **Decision:** start draws stay (each interleaves game values with its random draws; forwarding would change the
  draw order and the stored catalogs). The competitor pick of Gradient Locksmith and Bessel Fountain could forward to
  `CurriculumDraw.competitor` with no behaviour change; the clarified scope keeps them, and the plan offers their
  adoption as optional agent E work if analyze admits it (proof: their byte-equality and pinned-digest tests and
  their package manifests).

## D8 — Probe of the band shapes

- **Model figures (specify, 2026-12-11, not Swift facts):** spec band table, from the lead's model
  (`.autonomy/private/lead-scripts/g0903/probe.py` with `pw_model.py`, seeds 3000 + band, 100 acceptances per band):
  attempts 119, 104, 100, 100, 100; ambiguous 19, 4, 0, 0, 0; largest space 24, 72, 216, 1,728, 5,184; move medians
  1, 2, 5, 6, 7.
- **Model gaps the Swift probe must close:** the model draws dial slots from all three kinds in band 1 (a petal dial
  there would be `untaught` in Swift); it has no idea, duplicate or budget check; its random source differs. Its
  competitor order (lexicographic over lens values) matches the solver's domain-index order in expectation; the
  Swift probe decides.
- **Decision:** `PolarWaveglassProbeTests` (lead) runs the compiler's own candidate step (generate, repair, accept,
  idea check; no duplicate check) per standard shape until 30 acceptances or the attempt limit, printing one `PROBE`
  line per band (attempts, acceptances, rejections by reason, median and largest work, largest certificate, largest
  space, moves and median, most shards). Figures go to Tuning. Narrowing, if needed, follows the fallback order of
  clarification 2 and is recorded in the spec table.

## D9 — Authored levels

- **Decision:** 10 recipes written by agent D in `PolarWaveglassCurriculum+Authored.swift`, the first 2 of each band,
  each passing every check with moves 1 … 60 and its own slack and using its band's ideas: band 1 `twistDial` (one
  lens, a twist dial), `amplitudeDial` (one lens, an amplitude dial); band 2 `petalDial`, `shard`; band 3
  `twoModes`, `fixedLens`; band 4 `twinTwists`, `threeModes`; band 5 `fourModes`, `practice`. Each is checked first on
  the Python model (one solving setting, a contrast); the Swift compile is the evidence.
- **As built (T-R03G0903-038, 2026-12-11):** an authored recipe is checked against moves 1 … 60, its own slack, the
  level rules and its band's ideas, never against the band's shape. Two band-2 recipes use that freedom: `petalDial`
  has no shard (so the petal dial is taught alone; the shape asks for 1 … 3), and `shard` has windows 92 … 114 so
  that both amplitudes fit the gates and only the shard parts them (a single lens's crests otherwise fix petals,
  twist and amplitude, and a shard could never matter in band 2). Some authored shards are teaching filler, placed 2
  clear of the target's sweep to show the band's shard count; the comments in the file name which shard is needed.

## D10 — Variety

- **Decision:** `VarietySpec(scope: "r03-g09", palettes: ["moonglass", "tidepool", "nacre", "aurora", "ember"],
  ranges: shimmer 0.6 … 1.0, bloom 0.8 … 1.2, ripple 0.85 … 1.15)` through
  `LevelVarietyPlanner.planCurriculum(_:seed:bands: 5, perBand: 20)`. An internal static of the compiler. The names
  are proposals for R03-G09-04/05 to read.

## D11 — Test time

- **Decision:** one band per test case; brute force and `PuzzleValidator.certify` on the levels of at most 4,096
  settings; every certificate re-checked with `verifyCertificate`; band 5 compiled once per suite (the R03-G08-03
  lesson: a second band-5 compile doubled the suite). Each class stays under 30 s on the host (measured in Tuning).

## Tuning (implementation)

Measured 2026-12-11 on the installed code (host, debug build).

- **Probe** (T-R03G0903-026, `.autonomy/logs/migration/R03-G09-03.probe.log`; the candidate step per standard shape
  until 30 acceptances, empty `seen`):

  | Band | Attempts | Rejected | Work median / max | Largest certificate | Largest space | Moves (median) | Most shards |
  |---|---|---|---|---|---|---|---|
  | 1 first-twist | 39 | ambiguous 9 | 5 / 25 | 24 | 24 | 1–3 (1) | 0 |
  | 2 petals-and-shards | 31 | ambiguous 1 | 51 / 76 | 72 | 72 | 2–5 (2) | 3 |
  | 3 two-lenses | 45 | ambiguous 1, noCandidate 14 | 51.5 / 132 | 102 | 216 | 3–7 (5) | 4 |
  | 4 twin-twists | 35 | noCandidate 5 | 84 / 1,225 | 1,152 | 1,728 | 4–9 (6) | 6 |
  | 5 four-lenses | 41 | noCandidate 11 | 144.5 / 1,626 | 1,528 | 3,456 | 5–12 (6.5) | 7 |

  Every band fills with a wide margin under its 2,000 attempts; no shape was narrowed and no attempt limit changed.
- **Seed** (T-R03G0903-015, T-R03G0903-027). The first candidate, `0x5057_474C_4153_5331` ("PWGLASS1"), compiled all
  100 levels but gave generated medians 2, 2, 5, 6.5, 7: bands 1 and 2 tie, failing SC-R03G0903-006. The rule
  applied: try "PWGLASS2" … "PWGLASS9" in order and keep the first whose medians rise strictly. "PWGLASS2"
  (`0x5057_474C_4153_5332`) gives 1, 3, 5, 6, 7 and is the standard seed, frozen with the digest pin. (Of the
  others, "PWGLASS5" and "PWGLASS8" tie or fall at band 5 and the rest also rise.) No check, shape or recipe
  was changed.
- **Full compile** (T-R03G0903-027): 13 rejections in total (`ambiguous` 4, `noCandidate` 9); compile seconds per
  band 0.24, 0.21, 0.33, 0.43, 1.03 (`PROBE curriculum-compile-seconds`, no assertion).
- **Pin** (T-R03G0903-028): the writing run and two host runs agree on the digest
  `c34251b0571341fe6ac6a13b4bedbef796d04f16912258896bb6b7eee667d15b`; the resource is 100,051 bytes (under 1 MB).
  `host-core` and `host-core-r2`: 159 tests in 10 suites, about 5.6 s each; the slowest class,
  `PolarWaveglassCompilerTests`, 5.6 s (under 30 s).
- **CI** (T-R03G0903-032): the `ci` run of the resource commit (d7e9e6eff, run 48804307505) passed 8 of 9 jobs,
  among them `round03-host-tests` half b, which runs the Phase Prism and Polar Waveglass suites, `host-tests`,
  `checks` and `simulator-build`. `app-build` never received a runner (no step ran; cancelled after 32 minutes in
  the queue); it was re-run on 2026-12-11 and its result is read before the next gate's push.
- **Type check** (T-R03G0903-029): the four new test files built with `-warn-long-expression-type-checking=100`
  report no expression over the limit.
