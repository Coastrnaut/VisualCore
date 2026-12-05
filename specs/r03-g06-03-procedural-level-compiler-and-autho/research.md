# Research: R03-G06-03 — Gradient Locksmith curriculum

## §0 Audit of what exists (read-only, 2026-12-05)

- `GradientLocksmithLevel.init(id:sectors:wheels:pins:budget:certifiedImpossible:hold:schema:)` validates in the
  order of its file header (sectors 3 … 12, wheels 2 … 6, aperiodic paintings with neighbouring sectors different,
  wheel 0 fixed, a free wheel, drivers nearer the core and not fixed, chains of at most 4 links, pins 1 … 60 sorted by
  seam then spoke with δ 1 … 11, fixed seams, budget 1 … 60, hold 8) and throws `startSolved` when the start opens.
  `LockWheel(hues:kind:driver:sign:start:)`, `LockPin(seam:spoke:delta:)`; `freeWheels`, `startOffsets`,
  `fingerprint`, `canonicalData()` (through `CanonicalJSON`).
- `GradientLocksmithLock`: `shown(_:offsets:wheel:spoke:)` (`hues[w][(p − r_w) mod S]`), `turned`, `judge`
  (`isOpen`, pins, conflicts, reason), `firstViolation`, `prefixOffsets(_:free:)` (every geared wheel where its root
  free wheel's displacement from the start puts it), `readoutHash`, `judgementDigest` (nil above 4,096 settings).
- `GradientLocksmithPuzzle` (`PuzzleRules`, `isBoard`), `GradientLocksmithSolver.solve(_:start:budget:)` and
  `GradientLocksmithReplay` (`digest`, `actions(for:)`, `verify`, `verifyCertificate`, `pipelineParts`): signatures
  recorded in spec clarification session 2. The certificate's `solutions` are the opening free-wheel offsets in
  odometer order (last free wheel fastest).
- VisualCoreSimulation: `CurriculumBandFiller.fill`, `CurriculumCandidate`, `CurriculumRejection`,
  `CurriculumFillError`, `LevelVarietyPlanner.planCurriculum`, `VarietySpec`, `CurriculumText` (`isSlug`,
  `canonicalInteger`, `seedHex`, `seed(hex:)`, `joined`, `catalogDigest`, `levelID`, `isWithin`, `resourceData`),
  `SeededRandom` (`int(_:)`, `partialShuffle(_:count:)`), `SeedDerivation`, `PuzzleValidator`, `StoredJSONValue`,
  `CanonicalJSON`, `ProductRefutation`, `RefutationChecker`.
- The five earlier curricula (Harmonic Helix, Ripple Clockwork, Prism Symphony, Harmonic Archipelago, Color Alchemy
  Spires) each hold the same private `Probe { schema }` and `StoredCurriculum { schema, id, seed, entries, rejections,
  digest }`, the same `encoded()` body (game encoder with `.sortedKeys`, then one 0x0A) and the same first four
  decode steps (probe → `.resource`; schema → `.schema(n)`; document → `.resource`; seed hex round trip →
  `.resource`). Only the entry type, the error type and the digest differ.

## D1 — Lifted stored-catalog envelope

- **Decision:** spec clarification 5 and second-pass clarification 3. A generic
  `CurriculumDocument<Entry: Codable & Sendable>` in VisualCoreSimulation holds `schema`, `id`, `seed` (the stored
  hex text), `entries`, `rejections` and `digest`, with the synthesized coding keys of exactly those names. It offers
  `init(schema:id:seed:entries:rejections:digest:)` taking the seed as `UInt64` (stored as
  `CurriculumText.seedHex`), `seedValue`, `encoded(using:)` (the encoder's bytes plus one LF; a failure is a
  programming error) and `decoded(_:schema:) -> Result<CurriculumDocument, CurriculumDocumentError>` with
  `CurriculumDocumentError.resource` and `.schema(Int)`. Each game switches on the result and maps the two cases to
  its own errors; the digest check stays in the game.
- **Rationale:** a `Result` keeps each game's mapping a plain `switch` and avoids a typed-throws `catch` pattern that
  once crashed CI's compiler; the coding keys and the caller's encoder (all five use `.sortedKeys`) keep every stored
  byte identical.
- **Alternatives:** the document computing digests (each game's digest line differs; rejected in clarification 5);
  a protocol each game conforms to (more API, no gain); leaving the copies (a sixth copy).

## D2 — Constructive generation

- **Decision:** `GradientLocksmithCompiler.generate(_:random:)`:
  1. Draw S from the band's sectors, then the free, geared and fixed-ring counts (their sum + 1 = the wheel count,
     else `nil`), shuffle the kinds over wheels 1 … W − 1 (wheel 0 fixed), and give each geared wheel, in wheel
     order, a driver drawn among the smaller non-fixed wheels whose chain depth is below the band's chain limit and a
     sign ±1 (no such driver → `nil`).
  2. Draw a target offset 0 … S − 1 for every free and geared wheel (fixed wheels 0).
  3. Paint wheel 0 as an aperiodic painting with neighbouring sectors different; paint each next wheel sector by
     sector so that its hue at spoke p (sector (p − t_w) mod S) also differs from the inner wheel's shown hue at p.
     At most 8 draws per wheel, then `nil`. Every seam place of the target then shows two different hues.
  4. Draw the pin count, shuffle the seam places outside fixed–fixed seams (`SeededRandom.partialShuffle`) and pin the
     first ones with δ = outer − inner at the target (mod 12), sorted by (seam, spoke).
  5. Draw a turn −⌊S/2⌋ … ⌊S/2⌋ per free wheel (at most 64 draws) until Σ|turn| lies in the band's moves; the start
     is the target displaced by −turn on each free wheel and by sign · the driver's displacement on each geared wheel.
- **Rationale:** the probe's rough draw (step 3 without the seam condition) produced a valid target in 0.5 % of band
  5 attempts; painting against the inner wheel makes every target valid by construction.
- **Alternatives:** pins drawn independently of a target (rejected in clarification 2); a solver-driven search for
  pin sets (slow, no better levels).

## D3 — Uniqueness repair

- **Decision:** second-pass clarification 2. While the solver reports more than one opening setting and fewer than 3
  repairs were made and the pin count is below the band's maximum: take the first setting of
  `certificate.solutions` other than the target's free offsets, compute its full offsets with
  `GradientLocksmithLock.prefixOffsets(level, free:)`, and pin the first unpinned seam place (seam, then spoke,
  fixed–fixed seams skipped) whose outer − inner hue there differs from the target's, with the target's δ. No such
  place, or the limits reached → `ambiguous`; no certificate → `uncertified`.
- **Rationale:** the added pin holds at the target and fails at the competitor, so each repair removes at least one
  opening setting; the probe needed 5 … 11 repairs per 60 drafts.

## D4 — Ordering, ids and digest

- **Decision:** spec clarification 4: authored first, then generated by (turns, fingerprint) through
  `CurriculumBandFiller`; ids `CurriculumText.levelID(prefix: "gl", index:)`; digest line `<fingerprint> <turns>
  <target offsets joined ",">` through `CurriculumText.catalogDigest(id:lines:)`.

## D5 — Stored resource

- **Decision:** `GradientLocksmith/Core/Resources/GradientLocksmithCurriculum.json` through `CurriculumDocument`
  (schema 1) with `CanonicalJSON.encoder` (sorted keys, as the level's own stored form). An entry stores `band`,
  `index`, `level` (the level's canonical
  JSON as `StoredJSONValue`), `target`, `turns` (`[wheel, direction]` rows), `changedWheels`, `openingSettings`,
  `contrast` (`{move: [wheel, direction], reason: text}` or absent), `idea`, `note`, `palette`, `variety`. Decode
  rebuilds each level through `GradientLocksmithLevel.decode`; a malformed entry → `resource`.

- **Amendments A1, A5 (analysis):** see plan.md §Analysis amendments (contrast reason text; level as
  `StoredJSONValue`).

## D6 — Probe of the band shapes

- **Decision:** `GradientLocksmithProbeTests` (lead, planning) draws 60 rough locks per band shape with the spec
  table's values, repairs them as in D3 (up to the pin maximum) and prints the solver's figures.
- **Result (2026-12-05, planning, host, debug build, 60 drafts per shape, 0.19 s in all):**

  | Shape | Attempts | Unique | Ambiguous | Repairs | Median work | Largest work | Largest certificate | Turns |
  |---|---|---|---|---|---|---|---|---|
  | b1 | 117 | 60 | 0 | 5 | 6 | 7 | 6 | 1–3 |
  | b2 | 197 | 57 | 2 | 9 | 13 | 37 | 31 | 2–5 |
  | b3 | 749 | 58 | 2 | 9 | 17 | 57 | 50 | 3–6 |
  | b4 | 3,411 | 57 | 3 | 6 | 21 | 226 | 201 | 4–9 |
  | b5 | 11,916 | 56 | 4 | 11 | 37 | 145 | 133 | 5–12 |

  No draft was uncertified, undecided or out of band; one band-2 draft was invalid. The pins' propagation keeps the
  search tiny (largest certificate 201 entries, far below 65,536).
- **Outcome:** no band is narrowed; the spec table stands. The low draft rate of the rough draw in bands 4 and 5 is
  removed by D2 step 3. Witness turn medians 2, 3, 4, 6, 8 already rise strictly.

## D7 — Authored levels

- **Decision:** 10 recipes written in code by agent C, the first 2 of each band, each passing every check with turns
  1 … 60 and its own slack, and using its band's ideas (spec "Ideas"): band 1 `onePin` (S 4, one pin, one turn) and
  `turnBack` (a −1 turn); band 2 `twoWheels` and `outerSeam`; band 3 `gearWith` and `gearAgainst`; band 4
  `fixedRing` and `chain`; band 5 `bigLock` and `practice`.

## D8 — Variety

- **Decision:** `VarietySpec(scope: "r03-g06", palettes: ["iris", "opal", "aurora", "nacre", "corona"], ranges:
  glow 0.6 … 1.0, hueShift −0.08 … 0.08, ringScale 0.85 … 1.15)` through `LevelVarietyPlanner.planCurriculum(_:seed:
  bands: 5, perBand: 20)`. An internal static of the compiler.

## D9 — Test time

- **Decision:** one band per test case; the brute force with the public judgement and `PuzzleValidator.certify` on
  the levels of at most 4,096 free settings; every certificate re-checked with `verifyCertificate`. Each class stays
  under 30 s on the host (measured; the probe's 300 solves took 0.19 s).

## Tuning (T-R03G0603-014, 2026-12-05)

- **Result: no tuning needed.** The first full compile of the standard manifest filled all 5 bands with the drafted
  attempts (2,000 per level), authored recipes and band table; nothing was narrowed.
- **Measured (host, `R03-G06-03.host-core`):** per-band compile 0.23 … 0.75 s, the whole catalog 1.8 … 2.4 s; the
  Gradient Locksmith core suite 150 tests in 1.4 s, well under 30 s; 94 levels small enough for the brute force.
- **Rejection totals:** `noCandidate` 37, `invalidLevel` 1; no other reason (every ambiguous draw was repaired).
- **Progression:** turns per band 1–3, 2–5, 3–6, 4–9, 5–12; generated turns non-decreasing within each band; band
  medians 2, 3, 4, 5, 7.5 (strictly rising).
- **Digest:** `86a647185391f4b99ed1193fc8267f733a5542d9b90bf9c411e54df80a36cc80`, equal in the writing run and two
  host runs, pinned in `GradientLocksmithCurriculumTests.pinnedDigest`; the resource is 79,057 bytes.
- **CI (T-R03G0603-021):** `ci` run 47563539642 on a101ec12b (the commit that added the resource) completed
  `success`: `round03-host-tests` 1,621 s (limit 45 min), `round02-host-tests` halves a 2,545 s and b 2,873 s,
  `app-build` 1,381 s, `host-tests` 398 s, `simulator-build` 126 s, `checks` 120 s.
