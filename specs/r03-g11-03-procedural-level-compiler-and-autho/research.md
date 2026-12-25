# Research: R03-G11-03 — Sinewave Sculptor curriculum

## §0 Audit of what exists (read-only, 2026-12-25, commit 21447c4ac)

- `SinewaveSculptorCore` holds the level, loop, play, puzzle, solver and replay of R03-G11-01/02 and no catalog,
  compiler, manifest or resource; `Package.swift` declares no resources for it (`Package.swift:244-247`). Not a
  duplicate.
- `SinewaveSculptorLevel.init(version: Int = 1, id:harmonics:windows:voids:budget:certifiedImpossible:)` validates and
  throws `SinewaveSculptorError` with codes `version`, `id`, `harmonicCount`, `frequency`, `amplitude`, `phase`,
  `reach`, `windowCount`, `window`, `voidCount`, `void`, `budget`, `impossibleFlag`, `settings`, `encoding`
  (`SinewaveSculptorLevel.swift:39-72, 207`); `Harmonic(frequency:amplitude:allowedAmplitudes:phase:allowedPhases:)`
  (:113), `Box(xLo:xHi:yLo:yHi:)` (:147); `startSetting`, `settingCount`, `reach`, `canonicalData()`, `fingerprint`
  (:246-281); `LoopSetting(amplitudes:phases:)` (:405-412).
- `SinewaveSculptorLoop`: `samples` (`SinewaveSculptorLoop.swift:242`), `judge` (:288), `physicalJudge` (:297),
  `variables` (adjustable dials only, harmonic order, amplitude before phase; :319), `domain` (:330),
  `setting(_:values:)` from a domain-index vector (:343), `stepped` (:362), `dialSteps` (:390), `judgementDigest`
  limited to 4,096 settings (:462); `LoopJudgement.canonicalText` (:203).
- `SinewaveSculptorSolver.solve(_:start:budget:)` with `defaultBudget` 4,000,000 (`SinewaveSculptorSolver.swift:163`);
  `SculptorSolverResult` `.solved(SculptorWitness)`, `.trivial(SculptorWitness)`, `.unsolvable(work:certificate:)`,
  `.undecided(work:)` (:130-141); `SculptorWitness` has `target`, `moves`, `changedVariables`, `solutionCount`,
  `work`, `contrast`, `certificate`, `contradictsFlag`, `moveCount`, `isUnique` (:79-126); `SculptorContrast` has
  `move` and `reason` (:61-68).
- `SinewaveSculptorReplay.verify(_:witness:)`, `verifyCertificate`, `actions(for:)`, `pipelineParts`
  (`SinewaveSculptorReplay.swift:55-132`); the play's control ids are `harmonic<i>.amplitude` and
  `harmonic<i>.phase` (`SinewaveSculptorPlay.swift:35`).
- `CurriculumBandFiller` derives seeds as `derive(seed, index: global level index)` then `derive(levelSeed, index:
  attempt)` (`CurriculumBandFiller.swift:107-111`); `CurriculumDraw.start` takes each index modulo its size;
  `CurriculumAcceptance.accept` (`CurriculumAcceptance.swift:109`) over `CurriculumSolveSummary(kind:certified:unique:
  targetMatches:moveCount:hasContrast:)` (:20-35).
- The idea gate `for idea in ideas where introduction(of: idea) > band { return false }; return true` is copied in
  Color Alchemy Spires, Gradient Locksmith, Bessel Fountain, Phase Prism, Polar Waveglass and Standing Wave Garden;
  the twin search `firstTwin(_:target:heights:)` exists in Standing Wave Garden only
  (`StandingWaveGardenCompiler.swift:403-411`).
- `project.yml` links neither `SinewaveSculptorCore` nor `StandingWaveGardenCore`; the ci workflow's round-three group
  c filter names both (`.github/workflows/ci.yml:312`). `docs/apps/standing-wave-garden/` holds stills only, no
  package manifest.

### Corrections made at plan time

- **Garden package manifest.** The spec's proposed-files list implies no manifest change; the audit confirms there is
  none to rewrite (it is first written at X-R03-G10). The plan's `manifests` check confirms the 9 existing manifests
  still pass.

## D0 — Copy check against the round-three compilers

- **Decision:** lift the idea gate and the twin search (clarify Q1); keep `checkAuthored`, `finalEntries` and
  `rebudgeted` per game (each wraps game types around the shared filler, acceptance and text helpers; their bodies
  differ in the level initializer, the witness fields and the entry type).
- **Rationale:** the owner's reuse ruling (2026-12-03); a seventh idea-gate copy and a second twin-search copy would
  otherwise be added. The other five idea-gate copies may adopt the lift later; analyze decides whether this feature
  does it.

## D1 — The two lifted steps

- **Decision:** `CurriculumIdeas` (a caseless enum) in `VisualCoreSimulation/CurriculumIdeas.swift` with
  `isTaught(_:band:introduction:)` and `firstTwin(_:target:key:)` (contract [curriculum-ideas.md](
  contracts/curriculum-ideas.md)). Standing Wave Garden's `isTaught` calls the first with `introduction(of:)`; its
  `firstTwin(_:target:heights:)` calls the second over its height table with key `\.heights` (or the table's own
  rows), so its draws and stored curriculum are unchanged.
- **Alternatives:** a protocol for the idea enums (rejected: six enums change for one comparison); an extension of
  `CurriculumDraw` (rejected: not a draw).

## D2 — Constructive generation with the twin rule

- **Decision:** the draw order of spec clarification 2 from one `SeededRandom`: harmonic count; frequencies (harmonic
  0 at 1; others from a `partialShuffle` of {2 … 6} or {±2 … ±6} by the band's rule); target amplitudes and phases;
  the adjustable dials (a `partialShuffle` of the 2 · H dials, amplitude dials of harmonic 0 included); allowed lists
  (contiguous, holding the target; amplitude lists within 0 … 8, 0 only when the band allows silence; phase lists a
  contiguous run on the ring); `draft` when reach > 16 or space > 4,096; the twin rule through
  `CurriculumIdeas.firstTwin` over every setting in odometer order with key the lexicographically least rotation of
  the 24 samples (`twin` when one exists); windows; aimed voids; the start through `CurriculumDraw.start` with a move
  count `want` drawn from the band's range first and passed as `moves: want...want` (`noCandidate` when none of 64
  draws matches; analyze F2).
- **Rationale:** counterexamples 1 and 2; the specify probe (100 acceptances per band) shows strictly rising medians
  2, 3, 4, 6, 8 with the aimed move count, against 2, 2, 4, 5, 6 without.
- **Alternatives:** a twin check per dial (rejected: twins appear from two dials together); repair alone (rejected:
  a twin cannot be separated).

## D3 — Aimed voids

- **Decision:** per drawn void: the settings the windows alone accept other than the target (from the enumeration of
  D2, judged without voids), the first in odometer order after a drawn offset; its first sample whose point meets no
  target edge; a box of drawn half-width 0 … 3 around it, clamped to −512 … 512 and narrowed by one per side until
  it meets no target edge. As built, only settings no earlier void already refutes are aimed at (two voids never
  spend themselves on one setting); with none left the void is skipped without a draw, and a box equal to an earlier
  one is skipped. Voids are stored sorted by (xLo, xHi, yLo, yHi).
- **Rationale:** with windows only, bands 3–5 of a first probe placed no void at all; aimed voids gave 28, 29, 35 and
  50 levels with voids in bands 2–5 of 100.

## D4 — Uniqueness repair

- **Decision:** `CurriculumRepair.repaired` with at most 16 rounds; the probe solves the candidate level; the repair
  adds a point void at the competitor's first sample that meets no target edge (sorted into the voids); more than 8
  voids, a band without voids, or no such sample is `ambiguous`.
- **As built:** every round adds one void, so the 8-void cap binds before the 16-round limit (`widened(70)` in the
  compiler tests ends `ambiguous` with 8 voids). Two acceptance verdicts cannot occur for a generated candidate and
  are left to the shared step's own tests: `unsolvable` (the target is judged solved before the solve) and
  `noContrast` (a unique solution with an adjustable list of two or more always has a failing single step).
- **Rationale:** the model needed at most 4 rounds; a point void meets only the competitor's own sample point.

## D5 — Seeds, ordering, ids and digest

- **Decision:** the shared filler's seeds (clarify Q3) under the manifest seed 0x0000621364d4137a; authored first,
  then generated by (moves, fingerprint); ids `ss-001` … `ss-100`; digest lines `<fingerprint> <moves> <target
  line>`. If the seed does not give strictly rising generated medians, the next of 0x0000621364d4137b … (ascending,
  at most 8 tries) is taken and recorded in Tuning.

## D6 — Geometry key over 192 exact images

- **Decision:** the key text of a level is the `CanonicalJSON` encoding of (harmonics sorted by frequency, windows in
  order, voids sorted) without id, budget, version and flag; the key is `CanonicalJSON.leastFingerprint` over the 192
  images: quarter turns k = 0 … 3 (phases and allowed phases + 6k mod 24, boxes rotated (x, y) → (−y, x) k times),
  each with and without the reflection ((f, p) → (−f, −p), boxes (x, y) → (x, −y)), and the 24 renumberings s
  (phases and allowed phases + f · s mod 24). Allowed phase lists are re-sorted after each map. All maps are exact
  (spec clarification 1; counterexample 3), so no per-level check is needed.
- **Rationale:** counterexample 3; 192 images of O(harmonics + boxes) each.

## D7 — Stored resource

- **Decision:** clarify Q4; `CurriculumDocument<StoredEntry>` schema 1 through `CanonicalJSON.encoder`; `load()` =
  `CurriculumDocument.decodeCatalog` with `SculptorCurriculumError` conforming to `CurriculumStoreFailure`; every
  stored level re-validated through its Codable initializer and every witness verified.

## D8 — Probe of the band shapes

- **Decision:** a probe test runs the candidate step per standard shape until 30 acceptances with an empty `seen` and
  prints attempts, rejections by reason, work median and maximum, largest certificate, largest space, move range and
  median, most voids and levels with voids (`PROBE` lines, no assertion beyond "every band fills"). The spec's model
  figures are the expectation; the narrowing order of spec clarification 2 applies if a band does not fill.

## D9 — Authored levels

- **Decision:** 10 recipes (2 per band) written by agent E and checked on the Python model first: band 1
  `amplitudeDial`, `phaseDial`; band 2 `void`, `twoDials`; band 3 `counterRotation`, `silence`; band 4 `threeDials`,
  `windowChain`; band 5 `fourHarmonics`, `practice`; notes of at most 80 characters.

## D10 — Variety

- **Decision:** `LevelVarietyPlanner.planCurriculum` with scope "r03-g11", 5 palettes and 3 ranges (loop glow, curve
  thickness, window halo), as Standing Wave Garden's spec with its own names.

## D11 — Test time

- **Decision:** one band per test case; brute force and `PuzzleValidator.certify` on every level (at most 4,096
  settings); every certificate re-checked with `verifyCertificate`; band 5 compiled once per suite. Each class stays
  under 30 s on the host (measured in Tuning).

## Tuning (implementation)

Measured 2026-12-25 on the host (debug build), implement round 1.

- **Probe** (`probe`, 30 acceptances per band, standard seed 0x0000621364d4137a, no tuning needed):

  | Band | Attempts | Rejected | Work median / max | Certificate max | Space max | Moves (median) | Voids max, levels |
  |---|---|---|---|---|---|---|---|
  | first-dial | 53 | noCandidate 22, ambiguous 1 | 5 / 7 | 6 | 6 | 1–3 (1) | 0, 0 |
  | voids | 47 | noCandidate 17 | 19 / 43 | 36 | 36 | 2–5 (3) | 3, 7 |
  | counter-rotation | 83 | noCandidate 53 | 20 / 58 | 50 | 56 | 3–6 (4) | 4, 10 |
  | window-chains | 34 | noCandidate 4 | 101 / 297 | 240 | 245 | 4–9 (5.5) | 5, 10 |
  | five-harmonics | 72 | noCandidate 42 | 121.5 / 631 | 504 | 960 | 6–11 (7) | 4, 20 |

  Beside the model's table the Swift figures agree in shape (every band fills well inside its 2,000 attempts, the
  space stays under 4,096). Band 1's median is 1 rather than the model's 2, because the frequency pool follows D2
  ({±2 … ±6}, no −1) and the start draw aims at a move count drawn from 1 … 3; the catalog medians still rise.
- **Full compile:** the 18 generated levels per band have medians 1, 3, 3.5, 6, 7.5 (strictly rising, SC-006); the
  standard seed is kept (no D5 fallback); attempt limits unchanged (2,000). Band compile times 0.52, 0.65, 0.81,
  1.27, 2.88 s; the curriculum suite 5.5 s, the compiler suite 14 s, the whole `SinewaveSculptorCoreTests` 19–23 s.
- **Resource:** `SinewaveSculptorCurriculum.json`, 106,919 bytes (under 1 MB); digest
  2a4f0f8ac48e3c86642bb0b52264ec6a5831c0a005aaff044fb7df6dcd448fe3, equal in `host-core` and `host-core-r2`.
- **Type check:** the test module rebuilt with `-warn-long-expression-type-checking=100` reports no expression.
- **Install fix:** the curriculum test's image copies kept voids re-sorted while `images` maps voids in order (D6);
  the test helper now keeps the order (a test-side fix; the key was equal either way).
