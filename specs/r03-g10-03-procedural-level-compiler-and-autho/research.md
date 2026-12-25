# Research: R03-G10-03 — Standing Wave Garden curriculum

## §0 Audit of what exists (read-only, 2026-12-24, commit 0c0366c07)

- `StandingWaveGardenCore` holds the level, field, play, puzzle, solver and replay of R03-G10-01/02 and no catalog,
  compiler, manifest or resource; `Package.swift` declares no resources for it (`Package.swift:251-254`). Not a
  duplicate.
- `StandingWaveGardenLevel.init(version: Int = 1, id:width:walls:beds:seeds:thorns:budget:certifiedImpossible:)`
  validates and throws `StandingWaveGardenError` (`StandingWaveGardenLevel.swift:241`); `Wall(position:
  allowedPositions:)`, `Bed(mode:allowedModes:amplitude:)`, `Seed(position:lo:hi:)`, `Thorn(seed:lo:hi:)`
  (:114-181); `canonicalData()`, `fingerprint`, `decode(_:)` refusing non-canonical bytes (:304-331);
  `GardenSetting(walls:modes:)` with `line` "w=…;m=…" (:471-488); `GardenDial` with `controlID` (:494-511).
- `StandingWaveGardenField`: `readout(_:_:)` returns `GardenReadout` with `heights`, `sweeps`, `beds`, `places`
  (`StandingWaveGardenField.swift:100-106, 187`); `judge`, `physicalJudge` (:206, :214); `variables` in garden order
  (:241); `domain` (:252); `setting(_:values:)` from a domain-index vector (:267); `dialSteps` (:314);
  `judgementDigest` limited to 4,096 boards (:151, :383).
- `StandingWaveGardenPuzzle.isBoard(_:)` (`StandingWaveGardenPuzzle.swift:96`).
- `StandingWaveGardenSolver.solve(_:start:budget:)` with `defaultBudget` 4,000,000, `certificateLimit` 65,536
  (`StandingWaveGardenSolver.swift:146-161`); `GardenSolverResult` `.solved(GardenWitness)`, `.trivial(GardenWitness)`,
  `.unsolvable(work:certificate:)`, `.undecided(work:)` (:128-142); `GardenWitness` has `target`, `moves`,
  `changedVariables`, `solutionCount`, `work`, `contrast`, `certificate`, `moveCount`, `isUnique` (:76-125).
- `StandingWaveGardenReplay.verify(_:witness:)`, `verifyCertificate`, `pipelineParts` (`StandingWaveGardenReplay.swift:
  77, 109, 132`).
- `CurriculumBandFiller.fill` derives seeds as `derive(seed, index: global level index)` then `derive(levelSeed,
  index: attempt)` (`CurriculumBandFiller.swift:107-111`); `CurriculumDraw.start` takes each index modulo its size
  (`CurriculumDraw.swift:41`); `CurriculumAcceptance.verdict` (`CurriculumAcceptance.swift:66`).
- `project.yml` links `PolarWaveglassCore` (lines 380-384) and not `StandingWaveGardenCore`; the ci workflow's
  round-three group c filter names both `PolarWaveglass` and `StandingWaveGarden` (`.github/workflows/ci.yml:312`).

### Corrections made at plan time

- **Wall start draw.** The specify text clamped a wall offset at the list's end; the committed `CurriculumDraw.start`
  wraps every index modulo its size. Every index of a wall's list is a valid start position and the distance is
  measured by `dialSteps` on the line, so the spec now says the shared draw wraps (spec clarification 2 and edge
  cases amended 2026-12-24). The specify-time model used the wrapping draw, so the band table is unchanged.

## D1 — The six lifted steps

- **Decision:** clarify session 2 Q1, contract curriculum-lifts.md. Two new files (`CurriculumRepair.swift`,
  `CurriculumStore.swift`) and four additions to committed files (`CurriculumDraw.indices`,
  `CurriculumAcceptance.accept`, `CanonicalJSON.leastFingerprint`, `CurriculumBandAssembly.joinBands`).
- **Read-only audit (2026-12-24) of the nine committed compilers.** Repair loop: Bessel Fountain 277-307, Phase Prism
  443-473, Polar Waveglass 409-438 (older forms in Color Alchemy Spires 329-372, Gradient Locksmith 248-283). Domain
  vector: Bessel Fountain 311-322, Phase Prism 476-491, Polar Waveglass 442-455. Acceptance from a witness: Bessel
  Fountain 366-393, Color Alchemy Spires 415-439, Gradient Locksmith 311-339, Harmonic Archipelago 385-409, Prism
  Symphony 298-322, Phase Prism 522-547, Polar Waveglass 488-511. Least key: Gradient Locksmith 348-373, Phase Prism
  559-579, Polar Waveglass 524-533. Catalog driver: eight copies (Polar Waveglass 664-680). Stored decode: nine
  copies (Polar Waveglass curriculum 472-486).
- **Why byte identity holds for Polar Waveglass:** each lift is the body of Polar Waveglass's copy with its
  game-specific calls moved into closures; the order of checks, the rejection strings and the random draws are
  unchanged (`repaired` draws nothing; `accept` replays only after every check; `joinBands` checks keys after
  joining, as `compile` does; `decodeCatalog` checks the digest last). Its byte-equality, pinned-digest and probe
  tests prove it.
- **Alternatives:** a generic compiler (rejected: recipes, twin rules, repairs and witnesses differ); lifting the
  authored check, the candidate pipeline or entry placement (rejected for this feature: mostly game glue); adopting
  the lifts in the other seven compilers (optional, only if analyze admits it; it would touch seven other games'
  sources and package manifests).

## D2 — Constructive generation with the twin rule

- **Decision:** the draw order of the specify-time model (`.autonomy/private/lead-scripts/g1003/probe.py`), all from
  the filler's `SeededRandom` with `int(_:)` and `partialShuffle(_:count:)`:
  1. wall count `int(shape.walls)`, width `int(shape.widths)`, dial count `int(shape.dials)`;
  2. dial slots: `partialShuffle` of the candidate dials (bed i mode, wall i in garden order) within the shape's wall-
     and mode-dial caps; too few: redraw;
  3. target walls: sorted `partialShuffle` of 2 … W − 2 with every bed at least 4 cells (else redraw); an adjustable
     wall gets a contiguous list of `int(shape.wallList)` positions containing the target at offset
     `int(0…k−1)`, kept 2 cells from its neighbours' lists (else redraw);
  4. per bed: target mode `int(1…6)`, amplitude `int(1…maxAmplitude)`; an adjustable mode list = the target plus a
     `partialShuffle` of the other modes, sorted;
  5. seeds: one strictly inside every bed whose mode turns (at the target), the rest a `partialShuffle` of the free
     cells, sorted; early bands redraw a seed inside an adjustable wall's span (`bedChange`);
  6. the level is validated at budget 60; **twin rule:** every setting's `readout(...).heights` is compared with the
     target's, and any other setting with the same vector redraws;
  7. sockets: target height − `int(halfWidth)` … target height + `int(halfWidth)`, clamped to −64 … 64; early bands
     redraw a socket wholly below 0 (`trough`) or containing 0 (`restingSeed`);
  8. thorns (D3); 9. start (`CurriculumDraw.start`, 64 tries; half width ⌊k/2⌋ for a mode, k − 1 for a wall).
- **Rationale:** exact sockets leave exactly the settings with the target's height vector (5,590 of 5,590 targets on
  the model), so the twin rule makes uniqueness reachable by socket narrowing alone; twins from a wall and a mode
  changing together (7 … 9 of 300 drafts per band) need the whole-vector comparison.
- **Alternatives:** per-dial twin pre-checks (miss joint twins); repair alone (13 … 77 ambiguous per 100 on the model).

## D3 — Aimed thorns

- **Decision:** per drawn thorn (`int(shape.thorns)`): a seed by `int`; the heights hc that seed reaches in any
  setting whose other seeds sit in their sockets, beyond the target's height h (above if h ≥ 0, below otherwise);
  none: skip. One hc by `int` over them in ascending order; band from h + `int(1…hc−h)` to hc + `int(0…4)` (mirrored
  below 0), clamped to −64 … 64; the seed's socket is widened to hc (as the spec and the model; corrected at
  T-R03G1003-034 from "hc − 1"), so the thorn alone refutes that setting; a band leaving −64 … 64 or repeating a thorn
  is skipped without another draw; thorns are stored sorted by (seed, lo, hi).
- **Rationale:** a thorn is exactly a socket clip (1,081,665 pairs on the model); a thorn drawn a fixed gap beyond the
  target refutes nothing in most draws (13 of 137 … 22 of 289); aimed, 39 of 43 … 51 of 57 do.
- **Alternatives:** plain thorns (decoration); thorns in repair (a socket narrowing is the same cut).

## D4 — Uniqueness repair

- **Decision:** `CurriculumRepair.repaired(recipe, maxRounds: 16, probe:, repair:)`. Probe: build the "swg-key"
  level at budget 60 (refused: "invalidLevel"), solve at 4,000,000 (thrown: "invalidLevel"); not `.solved` with more
  than one solution: `settled`; no certificate: failure "uncertified"; the target's `CurriculumDraw.indices` over
  `variables`/`domain` nil: `settled`; else `ambiguous(goal, certificate.solutions)`. Repair: the competitor vector
  → `setting(_:values:)` (nil: no repair); the lowest seed whose competitor height differs has its socket narrowed
  to exclude it (hi = hc − 1 when hc > h, lo = hc + 1 when hc < h); none: no repair.
- **Rationale:** on the model the repair needed at most 3 rounds and always kept the target (counterexample 2).

## D5 — Seeds, ordering, ids and digest

- **Decision:** the shared filler's seeds (clarify Q3); authored first, then generated by (moves, fingerprint);
  ids `swg-001` … `swg-100`; digest lines `<fingerprint> <moves> <target line>`; the standard seed chosen by agent D
  and frozen at the pin, the first of "SWGARDN1" … "SWGARDN9" whose generated medians rise strictly (the rule of
  R03-G09-03 Tuning).

## D6 — Geometry key with the exact mirror

- **Decision:** the key text of a level is the `CanonicalJSON` encoding of (width, walls, beds, seeds, thorns sorted
  by (seed, lo, hi)) without id, budget, version and flag; the key is `CanonicalJSON.leastFingerprint` over the level
  and, when exact, its mirror (X → W − X; walls and their lists mirrored and reversed, beds reversed, seeds mirrored
  and reversed with sockets kept for odd modes and negated for even ones; the mirror requires all modes of every bed
  of one parity). Exactness: for every setting of the level, the mirrored setting's height vector in the image equals
  the original's reversed (and negated for even modes); else the key is the level's own fingerprint text.
- **Rationale:** counterexample 3; ties occur only in beds of length 16, 32, 48, 64, 80, and the check costs at most
  3,072 readouts.

## D7 — Stored resource

- **Decision:** clarify Q4; `CurriculumDocument<StoredEntry>` schema 1 through `CanonicalJSON.encoder`; `load()` =
  `CurriculumDocument.decodeCatalog` with `GardenCurriculumError` conforming to `CurriculumStoreFailure`; every
  stored level re-validated through its Codable initializer.

## D8 — Probe of the band shapes

- **Decision:** a probe test runs the candidate step per standard shape until 30 acceptances with an empty `seen`
  and prints attempts, rejections by reason, work median and maximum, largest certificate, largest space, move range
  and median, most thorns and effective thorns (`PROBE` lines, no assertion beyond "every band fills"). The spec's
  model figures are the expectation; the narrowing order of spec clarification 2 applies if a band does not fill.

## D9 — Authored levels

- **Decision:** 10 recipes (2 per band) written by agent E and checked on the Python model first: band 1 `wallDial`
  (one adjustable wall), `modeDial` (one adjustable mode); band 2 `thorn`, `trough`; band 3 `restingSeed`,
  `twoWalls`; band 4 `bedChange`, `twoModes`; band 5 `fourWalls`, `practice`; notes of at most 80 characters.

## D10 — Variety

- **Decision:** `LevelVarietyPlanner.planCurriculum` with scope "r03-g10", 5 palettes and 3 ranges (membrane
  ripple, crest glow, seed size), as Polar Waveglass's spec with its own names.

## D11 — Test time

- **Decision:** one band per test case; brute force and `PuzzleValidator.certify` on every level (at most 3,072
  settings); every certificate re-checked with `verifyCertificate`; band 5 compiled once per suite. Each class stays
  under 30 s on the host (measured in Tuning).

## Tuning (implementation)

Measured 2026-12-25 on the host (Swift, installed drafts; `.autonomy/logs/migration/R03-G10-03.*.log`).

- **Probe** (`probe`, exit 0; 30 acceptances per band, empty `seen`):

  | Band | attempts | rejected | work med / max | cert. max | space max | moves (median) | thorns max (effective) |
  |---|---|---|---|---|---|---|---|
  | first-dial | 30 | 0 | 3 / 5 | 4 | 4 | 1–2 (1) | 0 (0) |
  | thorns-and-troughs | 30 | 0 | 10 / 25 | 20 | 24 | 2–5 (2) | 2 (1) |
  | two-walls | 30 | 0 | 13 / 36 | 30 | 144 | 3–7 (4) | 2 (1) |
  | changing-beds | 30 | 0 | 33 / 68 | 56 | 240 | 4–9 (5) | 2 (1) |
  | four-walls | 30 | 0 | 44 / 207 | 177 | 2,016 | 5–11 (6) | 3 (2) |

  Every band fills at the first attempt or close to it (the twin rule and the aimed thorns redraw inside `generate`,
  so few candidates reach a counted rejection); no band was narrowed and no attempt limit changed (2,000 each).
- **Seed:** "SWGARDN1" (`0x5357_4741_5244_4E31`) already gives strictly rising generated medians 1, 2, 4, 5, 6, so
  research D5 keeps it.
- **Full compile:** 100 levels, rejections `{"noCandidate": 2}`; generated move ranges per band 1–2, 2–5, 3–6, 4–8,
  5–11; `PROBE curriculum-compile-seconds` 0.28 s for the whole catalog.
- **Pin:** the writing run and two host runs (`host-core`, `host-core-r2`, 162 tests in 10 suites each) agree on
  `1f954616c5667de765ec9e6b0573be93b16ce2d7c859553aaf1d6a2fa98d0b5b`; the resource is 94,328 bytes (under 1 MB).
- **Mirror:** one catalog level (swg-004) has an exact mirror image; its even modes negate the sockets, so the image
  can show another idea (a trough). The twin test therefore checks the mirror twin against the last band, where every
  idea is taught, and the key alone refuses it (`duplicate`).
- **Type check:** `swift build --build-tests -Xfrontend -warn-long-expression-type-checking=100` reports no expression
  over the limit in the new files.
- **CI:** run 51731021558 (commit of T-029, which holds the resource) was still queued without a runner after 18
  minutes (no job started); the earlier runs of this gate were cancelled by later pushes. The local mirror of group c
  (`ci-mirror-c`) and the VisualCore host run (`baseline-host`) pass; the next completed `ci` run is read before the
  gate is recorded.
- **Polar Waveglass:** after the adoption `polar-unchanged` (218 tests) keeps the digest `c34251b0…`, the per-band
  byte equality and the probe lines of X-R03-G09; the package manifest moved only the two source hashes.
