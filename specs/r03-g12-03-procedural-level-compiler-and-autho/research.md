# Research: R03-G12-03 — Neon Mosaic Route curriculum

## §0 Audit of what exists (read-only, 2026-12-25, commit 6cf54fb3d)

- `NeonMosaicRouteCore` holds the level, wave, play, puzzle, solver and replay of R03-G12-01/02 and no catalog,
  compiler, manifest or resource; `Package.swift` declares no resources for it (`Package.swift:234-237`). Not a
  duplicate.
- `NeonMosaicRouteLevel.init(version: Int = 1, id:rows:columns:walls:delta:source:hues:pinned:budget:
  certifiedImpossible:)` validates and throws `NeonMosaicRouteError` (reason code "r3-g12." + code) in the order
  version, id, size, wall, delta, source, hue, pinned, budget, arrangements, impossibleFlag
  (`NeonMosaicRouteLevel.swift:134`); members `grid`, `openSquares`, `movableSquares`, `startArrangement`,
  `arrangementCount`, `canonicalData()`, `fingerprint` (:185-249). The stored hues are the start arrangement.
- `NeonMosaicRouteWave`: `physicalJudge` (:263), `judge` (:254), `swaps` (:279), `swapped` (:290), `variables`
  (:307, the movable squares in row-major order), `domain` (:313, the sorted distinct movable start hues),
  `arrangement(_:values:)` (:322), `firstViolation` (:343), `squareID` (:365), `square(_:id:)` (:374);
  `MosaicArrangement(hues:)` with `line` (:56-67); `MosaicJudgement.canonicalText` (:86).
- `NeonMosaicRoutePuzzle` is a `PuzzleRules` with `State` `MosaicArrangement`, `Move` `CellPair`, rules id
  "r03-g12-neon-mosaic-route" (`NeonMosaicRoutePuzzle.swift:17-54`).
- `NeonMosaicRouteSolver.solve(_:start:budget:) throws(MosaicSolverError) -> MosaicSolverResult`, `defaultBudget`
  4,000,000, `maxBudget` 100,000,000, `certificateLimit` 65,536 (`NeonMosaicRouteSolver.swift:155-172`); results
  `solved`, `trivial` (a witness with no swaps, the count and the certificate), `stranded(solutionCount:reachable:
  work:certificate:)`, `unsolvable(work:certificate:)`, `undecided(work:)` (:133-150); `MosaicWitness` has `target`,
  `swaps`, `solutionCount`, `searchWork`, `states`, `contrast`, `certificate`, `contradictsFlag`, `swapCount`,
  `isUnique`, `work` (:82-129); `MosaicContrast` has `swap` and `judgement` (:65-75).
- `NeonMosaicRouteReplay.verify(_:witness:)`, `verifyCertificate`, `actions(for:level:)`, `digest`, `pipelineParts`
  (`NeonMosaicRouteReplay.swift:43-129`).
- Shared: `CurriculumSolveKind` has `solved`, `trivial`, `unsolvable`, `undecided` only; `CurriculumAcceptance.accept`
  (`CurriculumAcceptance.swift:109`); `CurriculumRepair.repaired(_:maxRounds:probe:repair:)`;
  `CurriculumDraw.competitor`, `indices`; `CurriculumBandFiller.fill` derives `derive(seed, index: global level)`
  then `derive(levelSeed, index: attempt)`; `CanonicalJSON.leastFingerprint<Value: Encodable>(_:) -> String?`;
  `PuzzleReplay.replayed(_:moves:from:)`; `SeededRandom.int(_:)`; `LevelVarietyPlanner.planCurriculum(_:seed:bands:
  perBand:)`.
- `CellGrid` (`VisualCoreMath/CellGrid.swift`) has no symmetry member; VisualCore declares no `GridSymmetry` and no
  walk over `PuzzleRules` (grep 2026-12-25). The round-two scrambles (Aurora Loom, Moonlit Mechanism, Harmonic
  Bridges) are game-specific draws over their own controls.
- `project.yml` does not link `NeonMosaicRouteCore`; the ci workflow's round-three group c filter names
  `NeonMosaicRoute` (`.github/workflows/ci.yml:312`). `docs/apps/` has no Neon Mosaic Route folder.

### Corrections made at plan time

- None to the spec. The plan's memory figure for the solver uses the R03-G12-02 measurement (about 97 bytes per
  discovered state with the compact table).

## D0 — Copy check against the round-three compilers

- **Decision:** lift the board symmetries and the walk (clarify Q1); keep `checkAuthored`, `finalEntries` and
  `rebudgeted` per game, as R03-G11-03 did (each wraps game types around the shared filler, acceptance and text
  helpers). The route draw and the pin repair are game rules (the wave's fork condition, the hue arrangement) and stay
  in the compiler.
- **Rationale:** the owner's reuse ruling (2026-12-03). Gradient Locksmith's sector rotation is a ring symmetry, not a
  grid one, and stays.

## D1 — The two lifted steps

- **Decision:** `GridSymmetry` in `VisualCoreMath/GridSymmetry.swift` with the `CellGrid` extension members
  `symmetries` and `image(of:under:)`; `PuzzleWalk` (a caseless enum) in `VisualCoreSimulation/PuzzleWalk.swift` with
  `walk(_:from:steps:random:)` (contract [grid-symmetry-walk.md](contracts/grid-symmetry-walk.md)).
- **Alternatives:** a per-game symmetry table (rejected: the next grid game copies it); a walk inside
  `CurriculumDraw` (rejected: it is not a curriculum step and takes no curriculum value); a walk that also returns
  the end state (rejected: `PuzzleReplay.replayed` gives it).

## D2 — Generation (route-first; model changes G1 … G5)

- **Decision:** per attempt, in this draw order: board size (uniform over the band's sizes), wall count w (uniform in
  the band's range, at most rows · columns − 2), source square (uniform over all squares), δ (uniform over the band's
  set); the route: depth-first from the source over `CellGrid.neighbours` shuffled per square (Fisher–Yates with
  `random.int`), refusing square j when an earlier route square i < j − 1 is beside it with (j − 1 − i) mod p = 0
  (p = 12 / gcd(δ, 12)), stopping at length rows · columns − w or after 2,000 expansions (`noRoute`); walls = the
  squares the route misses (G1, G2). Then h0 (0 … 11) and target hues h0 + k · δ mod 12 along the route; m from the
  movable range, extra pins open − 1 − m within the pin range (`movable`) (G3); the movable region grown from a drawn
  open non-source square by adding a drawn square of the sorted frontier until m (G4); arrangements above the band
  limit: `space`. After the repair, a walk length from the walk range and the shared walk (G5).
- **Rationale:** the proposed generator without G1 … G5 filled only band 1 on the model (bands 2 … 5: 77, 49, 15 and 0
  of 100 in 2,000 attempts; `noRoute` 850 … 1,633 and `fork` 131 … 821 per band); with them every band fills
  (§Tuning).
- **Alternatives:** random walls then a route search (30 … 53 % parity failures and 9 … 22 % without a route on the
  model); a route without the fork rule (period-2, -4 and -6 strides fork almost always); the walk length as the move
  count (counterexample 4).
- **Draw details are a proposal:** the Swift draws differ from Python's; the probe test measures the Swift attempts
  and medians (§Tuning) and may narrow the shapes in the order of clarify Q3.

## D3 — Uniqueness repair

- **Decision:** `CurriculumRepair.repaired(recipe, maxRounds: 8, probe:, repair:)`. Probe: build the level with the
  target as start and solve it; a solution count of 1 with a certificate is `settled`; above 1, `ambiguous(goal:
  indices of the target, solutions: the certificate's solution entries in order)`; no certificate: `uncertified`.
  Repair: pin the first movable square in `variables` order whose competitor hue differs (it keeps its target hue);
  nil when the movable count would fall below the band's minimum.
- **Rationale:** a pin removes the competitor (its hue at that square differs from the pinned one) and keeps the
  target; on the model every repair needed one pin (counterexample 2: 2 solutions to 1, search nodes 30,745 to
  3,847).

## D4 — Geometry key

- **Decision:** `CanonicalJSON.leastFingerprint` over the images of the key level (the level rebuilt with id
  "nm-key", budget 60 and the target as hues): for each symmetry of `grid.symmetries`, each hue shift c in 0 … 11,
  and each of (no negation, negation with δ → 12 − δ), the walls, source and pins mapped through `image(of:under:)`
  and sorted, and the hues re-listed in the row-major order of the mapped open squares as (±h + c) mod 12. At most
  8 · 12 · 2 = 192 images; the level itself is the first.
- **Rationale:** the solving set is invariant under each map (spec clarification, exact symmetries); a key over the
  target makes levels that differ only by start one level (the second probe counted 176 band-1 duplicates).

## D5 — Seeds

- **Decision:** the manifest seed 0x0000c20858c7204b; the shared filler derives level and attempt seeds; one
  `SeededRandom` per attempt; nothing else draws. The variety planner gets the manifest seed.

## D6 — Ideas and their introduction

- **Decision:** `MosaicIdea` `swap`, `pin` (band index 0), `wall`, `stride` (1), `echo`, `backward` (2), `bigBoard`,
  `crowd` (3), `maze` (4), `practice` (tag only). Use as in the spec's Ideas section.

## D7 — Stored schema

- **Decision:** clarify Q4 (document keys `digest`, `entries`, `id`, `rejections`, `schema`, `seed`; entry keys
  `authored`, `band`, `contrast`, `idea`, `index`, `level`, `note`, `palette`, `solutionCount`, `states`, `swapCount`,
  `swaps`, `target`, `tier`, `variety`, `work`, `world`).

## D8 — Probe test

- **Decision:** `NeonMosaicRouteProbeTests` compiles one band per test case with the standard manifest and prints,
  per band: attempts, rejections by reason, repairs, swap histogram and median, largest search nodes, states and
  certificate, idea counts, and the wall-clock time of the band (printed, never asserted). It asserts only that each
  band fills and the medians rise strictly. Its output is recorded in §Tuning.

## §Tuning

Model (Python, `g1203/model`, 2026-12-25; first probe without the certificate limit, second with it and the key over
the target hues):

| Band | Attempts (1st / 2nd) | Median | Swaps | Largest search nodes | States | Certificate (max / p90) |
|---|---|---|---|---|---|---|
| 1 | 147 / 363 | 2 | 1–3 | 165 | 18 | 124 / 124 |
| 2 | 153 / 158 | 3 | 2–5 | 1,031 | 111 | 825 / 825 |
| 3 | 339 / 339 | 4 | 4–6 | 7,423 | 617 | 6,186 / 3,221 |
| 4 | 340 / 340 | 5 | 5–8 | 60,621 | 4,302 | 51,961 / 51,961 |
| 5 | 474 / 632 | 8 | 7–10 | 71,561 | 20,784 | 62,616 / 51,961 |

Swift probe, resource size, host times and pins: filled in at implement.
