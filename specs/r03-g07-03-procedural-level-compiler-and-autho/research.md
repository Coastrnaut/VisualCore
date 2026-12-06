# Research: R03-G07-03 — Bessel Fountain curriculum

## §0 Audit of what exists (read-only, 2026-12-06, commit 384a333db)

- `BesselFountainLevel.init(id:rings:limit:pump:slots:crowns:lids:budget:certifiedImpossible:hold:schema:)`
  validates in the order of its file header (R 8, 12 or 16; L 1 … 3; P 1 … 12; 1 … 4 slots with modes strictly
  increasing in 1 … 5, exactly 1 for fixed and amplitude, 2 … 5 for full; a start term in range; an adjustable slot;
  Σ |start level| ≤ P; crowns 1 … R + 1 sorted, one per ring; lids 0 … 8 sorted by (first, last); no informative
  crown or lid on the rim; at most 1,000,000 settings; budget 1 … 60; hold 6) and throws `startRises` when the start
  rises. `FountainSlot(kind:modes:mode:level:)`, `FountainCrown(ring:low:high:)`, `FountainLid(first:last:ceiling:)`;
  `startSetting`, `adjustableSlots`, `fingerprint`, `canonicalData()` (through `CanonicalJSON`), `decode`.
- `BesselFountainBasin`: `heights(_:setting:)` (`DrumModes.profile`), `judge(_:setting:)` (`rises`, reason: the first
  crown missed, else the first lid contact), `domain(_:slot:)` (mode-major, then level −L … L), `assigned`, `bounds`,
  `firstViolation`, `readoutHash`, `judgementDigest` (nil above 4,096 boards).
- `BesselFountainPuzzle` (`PuzzleRules`, `isBoard`), `BesselFountainSolver.solve(_:start:budget:)` and `stepCount`,
  and `BesselFountainReplay` (`digest`, `actions(for:)`, `verify`, `verifyCertificate`, `pipelineParts`): signatures
  recorded in spec clarification session 2. The certificate's `solutions` are the raising settings as domain-index
  vectors of the adjustable slots in odometer order (last adjustable slot fastest).
- VisualCoreSimulation: `CurriculumBandFiller.fill` (plain and `as: Failure.Type`), `CurriculumFillFailure`
  (refining `CurriculumManifestFailure`: `manifest`, `shape(band:reason:)`, `recipe(index:reason:)`, plus
  `exhausted`), `CurriculumCandidate`, `CurriculumRejection`, `CurriculumDocument`, `LevelVarietyPlanner`,
  `VarietySpec`, `CurriculumText`, `SeededRandom` (`int(_:)`, `partialShuffle(_:count:)`), `SeedDerivation`,
  `PuzzleValidator`, `StoredJSONValue`, `CanonicalJSON`, `ProductRefutation`, `RefutationChecker`.
- The compilers of Gradient Locksmith, Color Alchemy Spires, Harmonic Archipelago and Prism Symphony hold the same
  `compileDetailed` body: band index check (`.shape(band:reason: "band")`), authored count check
  (`.manifest("authored")`), the band's authored recipes through `checkAuthored(recipe, index:, seen: &seen)`, the
  filler with `as: <Error>.self` and the game's candidate closure, the generated values appended, then
  `finalEntries`. Ripple Clockwork's is the same except that it maps the filler's error by hand (its error conforms
  only to `CurriculumManifestFailure`) and holds tuples. Harmonic Helix fills in its own loop.

## D1 — Lifted band assembly

- **Decision:** spec clarification 5 and second-pass clarification 3. A game-free `enum CurriculumBandAssembly` in
  VisualCoreSimulation with `assemble<Value: Sendable, Failure: CurriculumFillFailure>(band:shapeCount:perBand:
  authored:authoredCount:attempts:seed:as:check:candidate:) throws(Failure) -> CurriculumBandAssembled<Value>` (a
  small struct of `values` and `rejections`), the order of the clarification. `check` is
  `(Int, inout Set<String>) throws(Failure) -> Value` and is called with the global authored index
  `band · authored + position`.
- **Rationale:** each adopter keeps its own `checkAuthored`, candidate closure, `finalEntries` and error type; only
  the order and bookkeeping move, so the stored bytes cannot change.
- **Alternatives:** a generic compiler owning entries and digests (rejected in clarification 5); leaving the copies (a
  sixth copy).

## D2 — Constructive generation

- **Decision:** `BesselFountainCompiler.generate(_:band:random:)`:
  1. Draw R from the band's rings, the slot count, the fixed count (the adjustable count = slots − fixed must be in
     the band's range, else `nil`), the full count (at most the adjustable count) and L; shuffle the kinds over the
     slots.
  2. Modes: a shuffled pool of 1 … 5; each adjustable slot takes its list from the pool without reuse (a full slot
     draws its count from the band's mode range; `nil` when the pool is short), sorted; a fixed slot draws any one
     mode. Target terms: a mode from the list and a level in −L … L, nonzero for full and fixed slots; at least one
     adjustable slot nonzero. Pairwise disjoint adjustable lists and nonzero full levels exclude the target's
     profile twins (pre-mortem row 1).
  3. Pump: bands 1–3 Σ L over adjustable slots + Σ |fixed level|; bands 4–5 drawn in max(1, the target's Σ |level|)
     … that sum − 1 (`nil` when empty). Outside 1 … 12: `nil`.
  4. Crowns: the count, then rings drawn without repetition among 0 … R − 1 with h ≠ 0 at the target (bands 1–3
     h > 0), sorted; each window h − w … h + w with w = 32 · a draw from the band's half-width range (spec second
     pass), clipped to ±12,288. Too few rings: `nil`.
  5. Lids: the count; each a first ring in 0 … R − 1, a length 1 … 3 (clipped at R − 1), a ceiling the target's
     highest height on the span + 32 · a draw in 2 … 8, clipped; a repeated lid → `nil`; sorted by (first, last).
  6. Start: at most 64 draws as spec second pass 2; the first whose `stepCount` lies in the band's moves.
- **Rationale:** the probe's first run without step 2's rules saw 33 of 60 band-4 drafts and 41 of 60 band-5 drafts
  end in a twin no crown separates; with them, none.
- **Alternatives:** crowns drawn independently of a target (rejected in clarification 2); a solver-driven crown search
  (slow, no better levels).

## D3 — Uniqueness repair

- **Decision:** spec clarification 2 and second pass 1. While the solver reports more than one raising setting: take
  the first vector of `certificate.solutions` other than the target's domain-index vector, map it to terms with
  `BesselFountainBasin.domain`, compute both profiles with `DrumModes.profile`, and at the first ring in 0 … R − 1
  whose heights differ set a crown h_t ± min(32 · the band's largest half-width step, |h_c − h_t| − 1): replacing the
  crown already on that ring, or added when the crown count is below the band's maximum (else `ambiguous`). No
  differing ring → `ambiguous`; no certificate → `uncertified`.
- **Rationale:** the new crown holds at the target and fails at the competitor, so each repair removes at least that
  competitor; the probe needed 0 … 14 repairs per 60 drafts.

## D4 — Ordering, ids and digest

- **Decision:** spec clarification 4: authored first, then generated by (steps, fingerprint) through the shared
  assembly and filler; ids `CurriculumText.levelID(prefix: "bf", index:)`; digest line `<fingerprint> <steps>
  <terms mode.level joined ",">` through `CurriculumText.catalogDigest(id:lines:)`.

## D5 — Stored resource

- **Decision:** `BesselFountain/Core/Resources/BesselFountainCurriculum.json` through `CurriculumDocument` (schema
  1) with `CanonicalJSON.encoder`. An entry stores `band`, `index`, `level` (the level's canonical JSON as
  `StoredJSONValue`), `target` (`[mode, level]` rows), `steps` (`[slot, dial, direction]` rows, dial "mode" or
  "level"), `changedSlots`, `raisingSettings`, `contrast` (`{move: [slot, dial, direction], reason: text}` or absent,
  the reason `crown.<ring>` or `lid.<lid>.<ring>` as the judgement digest writes it), `idea`, `note`, `palette`,
  `variety`. Decode rebuilds each level through `BesselFountainLevel.decode`; a malformed entry → `resource`.

## D6 — Probe of the band shapes

- **Decision:** `BesselFountainProbeTests` (lead, planning) draws 60 rough basins per band shape with the spec
  table's values, repairs them as in D3 and prints the solver's figures.
- **Result (2026-12-06, planning, host, debug build, 60 drafts per shape; run-checks `probe` and `probe-r2`):**

  | Shape | Attempts | Unique | Ambiguous | Twins | Repairs | Median work | Largest work | Largest certificate | Steps |
  |---|---|---|---|---|---|---|---|---|---|
  | b1 | 92 | 54 | 6 | 0 | 13 | 6 | 6 | 5 | 1–3 |
  | b2 | 73 | 56 | 4 | 0 | 14 | 16 | 31 | 25 | 2–5 |
  | b3 | 125 | 59 | 1 | 0 | 12 | 26 | 81 | 75 | 3–7 |
  | b4 | 122 | 60 | 0 | 0 | 3 | 86 | 435 | 409 | 4–9 |
  | b5 | 425 | 60 | 0 | 0 | 0 | 86 | 610 | 537 | 5–12 |

  The first run (`probe`, without D2 step 2's rules) had 12, 18, 33 and 41 twins in bands 2 … 5. No draft was
  uncertified, undecided, invalid, out of band or without a contrast; the largest space was 1,372 settings.
- **Outcome:** no band is narrowed; the spec table stands with D2 step 2's rules (disjoint adjustable mode lists,
  nonzero full and fixed target levels). Witness step medians already rise (2, 3, 4, 6, 7).

## D7 — Authored levels

- **Decision:** 10 recipes written in code by agent C, the first 2 of each band, each passing every check with steps
  1 … 60 and its own slack, and using its band's ideas (spec "Ideas"): band 1 `oneCrown` (one amplitude slot, one
  crown, one raising step) and `lower` (a level −1 step); band 2 `twoSlots` and `lid`; band 3 `modeDial` and
  `fixedSlot`; band 4 `pumpBinds` and `trough`; band 5 `wideBasin` and `practice`.

## D8 — Variety

- **Decision:** `VarietySpec(scope: "r03-g07", palettes: ["spring", "lagoon", "ember", "moonwell", "aurora"],
  ranges: glow 0.6 … 1.0, swell 0.85 … 1.15, rippleSpeed 0.8 … 1.2)` through `LevelVarietyPlanner.planCurriculum(_:
  seed:bands: 5, perBand: 20)`. An internal static of the compiler.

## D9 — Test time

- **Decision:** one band per test case; the brute force with the public judgement and `PuzzleValidator.certify` on
  the levels of at most 4,096 settings (every probe draft qualifies); every certificate re-checked with
  `verifyCertificate`. Each class stays under 30 s on the host (measured; the probe's 300 solves took 0.19 s).

## Tuning

- **First compile (2026-12-06, host, debug build, run-checks `host-core` and `host-core-r2`).** Every band filled at
  the standard manifest's 2,000 attempts per level; 174 rejections in all; the test prints
  `PROBE curriculum-compile-seconds` 0.040, 0.085, 0.192, 0.347 and 0.403 for bands 1 … 5; band medians of witness
  steps 1, 3, 4, 6, 7.5 (strictly rising); 100 of 100 levels brute-forced (largest space 1,372 settings); the
  resource is 76,511 bytes; digest `0fad941534227e9b86996385b464ca28843120f8a57cd9da363c6081f244fbcf`, equal in the
  writing run and two host runs, pinned. No attempt limit, authored recipe or band was changed.
- **CI (2026-12-06, T-R03G0703-021).** The `ci` run on the commit holding the resource (fcfc43be1) passed `checks`
  and `simulator-build`; `round03-host-tests`, both `round02-host-tests` halves, `host-tests` and `app-build` were
  in progress at the record. Its outcome is read with `gh run list` before the next gate's first push.
