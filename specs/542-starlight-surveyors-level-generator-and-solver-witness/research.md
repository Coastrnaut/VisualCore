# Research: R02-G25-02

- **R1 No kernel extension.** Decision: feature 541's level, play and puzzle contract stay as built; only the two
  refusals are added. Rationale: every manifest budget (8 … 19) lies in the kernel's 1 … 24; a move already names a
  turnable gimbal and a direction, a neighbouring zoom setting or the lock (at most 9, fixed order); the kernel judges
  each locked checkpoint alone at its own pose (`StarlightSurveyorsSky.checkpointReport`: pairs in level order, then
  bright stars ascending against the checkpoint's lenses), so a state that matters is a pose and a lock count; the
  band profiles (at most 19 stars, 8 designated, 3 bright, 8 lenses, near 16 … 64, radii 4 … 16, start y in −10 … 10
  plus at most 7 turns, so y stays inside ±17) all lie inside the initializer's ranges. Alternatives: a lock-filtering
  move list in the kernel (it would change feature 541's puzzle contract and its tests for nothing).
- **R2 Winning plan first.** Decision: candidate c of entry n draws from `SeededRandom(seed:
  SeedDerivation.derive(plannedSeed, index: c))` in the order of clarification Q1: the turnable gimbals (distinct,
  ascending), the zoom list (consecutive settings of `StarlightSurveyorsLevel.zoomSettings`, the first drawn), the
  start (x, z in 0 … 71, y in −10 … 10, zoom one of the list), the plan of p turns and zooms (kinds uniformly among
  those with a legal move at the current pose, in contract order; a kind's direction drawn at its first use among its
  legal directions, −1 before +1, and kept, the zoom dropping out at the list's end; none legal fails the draw; the
  emphasis fixing the first action), the
  checkpoint positions (last after action p, the others distinct in 1 … p − 1, ascending), per checkpoint and pair a
  lens and a designated star (centre max(|Lx|, |Ly|) ≥ 64, |Lx| + r ≤ 252, |Ly| + r ≤ 252; depth d* in 384 … 512;
  w = round(R·c*, S) with `StarlightSurveyorsSky.basis` at the checkpoint pose; c recomputed by
  `StarlightSurveyorsSky.camera`; the centre moved to (round(256·u), round(256·v)) by `StarlightSurveyorsSky.rounded`),
  the bright stars (each aimed inside a lens of a drawn checkpoint at a pose one turn or zoom off its pose, kept only
  when it glares at no locked pose of the plan, at most `drawTries` 64 draws), the plain stars (components in
  −1024 … 1024, not all zero). Rationale: the plan never turns back, so it is a shortest path between its poses and the
  generating plan wins its own commit by construction (each checkpoint passes at its pose: the recomputed projection is
  the lens centre up to rounding, inside every radius ≥ 4); the solver then proves p minimal or the candidate is
  skipped. Skip reasons (internal `Skip`): `draw`, `refused` (the initializer), `plan` (the plan does not win through
  the play), `shorter` (the solver's minimal plan has fewer than p turns and zooms), `solver` (no plan of p within the
  work bound), `sameSky` (stars, lenses, zoom list and turnable gimbals equal the previous level's, or the fingerprint
  does); at most `candidateBound` 1,024, then `generation(n)`. Alternatives: rejection sampling of random skies (most
  would be unsolvable within p).
- **R3 Breadth-first by turns and zooms, free locks.** Decision: the solver walks depths 0 … p (never beyond the
  budget) over states (pose, locked count), visited across all depths; a layer is settled in discovery order; settling
  counts one unit of work; a settled state with every checkpoint locked wins and ends the search; otherwise, when the
  next checkpoint passes at the state's pose (every pair projected, inside the viewport and its lens, no glare), the
  state with one more lock joins the same layer, and the turns and zooms in contract order add unvisited states to the
  next layer. Rationale: a lock costs nothing and every winning plan holds exactly one lock per checkpoint, so the
  first win at depth d is minimal in turns and zooms (and in all puzzle moves, d + checkpoints); a failing lock can
  never be repaired (unlock is not a move), so taking only passing locks is exact, not pruning by outcome; the locked
  poses do not matter once passed, so (pose, count) is the whole state. The pass verdict is memoised per (checkpoint,
  pose) inside one search. Work bound 486,031 (spec Assumptions: 7 zooms × 9,919 offsets of the L1 ball of radius 19 ×
  7 lock counts), a guard that skips the candidate, never timed. Alternatives: A* (no simple admissible bound on the
  turns left to a lens exists).
- **R4 Measurements.** Decision: the first implementation task measures the real catalog (accepted candidate index per
  band, skip reasons, work per level and catalog, slowest level and group of five, the enumeration and validator times)
  and records it here. Estimates by arithmetic before measurement (plan, Technical Context): states settled at most
  114, 364, 1,956, 4,840, 8,955 by band (with `commit alignment`); about 0.17 s per band-5 candidate at worst; groups of
  five well under 10 s; the whole catalog about 15–20 s at an assumed 5 candidates a level, paid once per process by the
  first catalog test. Adjustment ladder if an entry reaches `generation(n)` or a group of five exceeds 6 s: first the
  memo and a lean pass check (internal, equal to the kernel's checkpoint report by test, every reported plan still
  replayed through the play), then the band's bright-star count, then its radius (larger, toward a level where one
  step off fails), never p, the gimbal or checkpoint counts or the manifest's budgets; the candidate bound may be raised
  (feature 522 went from 1,024 to 4,096). Measured (T-R02G2502-003, 2026-11-29, a scratch
  build at -Onone, local only): all 100 levels generate within 1,024 candidates (largest accepted index 2; skips 8 and 6
  `shorter` in bands 1 and 2, none in bands 3 … 5); solver work per level 39 … 65, 86 … 178, 433 … 754, 919 … 1,801 and
  1,480 … 3,234 by band (catalog total 89,979); the catalog builds once in 4.1 … 4.9 s, the slowest level (92) in
  0.196 s and the slowest group of five in 0.70 s; witness lengths 3, 4, 5, 6, 7 by band; independent checks: validator
  valid on levels 1, 3 (316 explored) and 23, 26 (5,825), enumeration 0 wins on levels 41, 43, 64, 78, 93, 98 (at most
  171,670 nodes, 0.17 s); catalog digest c96489928486697434c08de96a6e22bfac4267aa47fdb4d39cd6c81ae3696e53.
- **R5 Nearest miss and its loss.** Decision: the nearest miss is the state settled below the witness length (start
  included) ranked by `StarlightSurveyorsLoss`: fewest checkpoints unlocked, then fewest failing pairs plus glare
  entries of its next checkpoint at its pose, then the least sum of those pairs' aperture errors, then the earliest
  settled (a later state replaces it only when strictly smaller). The loss stores the per-pair errors (reduced
  `StarlightSurveyorsFraction`s, pair order), not their sum: a sum of two errors e/(256d)² overflows `Int`
  (numerators up to about 3·10¹³ times d² up to about 9·10⁶), so the comparison sums over a common denominator in
  `Int128` (lcm of at most 4 denominators 65,536·d² ≤ 65,536·3,072⁸ ≈ 5.2·10³², numerators ≤ 4 · 3·10¹³ · 3,072⁶ ≈
  10³⁵, inside 1.7·10³⁸) and compares the two sums by `multipliedFullWidth` (256 bits), as the kernel's own fraction
  order cross-multiplies in 128 bits. Its failure is the kernel's first failure with its pose locked for its next
  checkpoint (`StarlightSurveyorsSky.report(level, pose:, locks: locks + [pose]).failure`), in words by
  `failureDescription`.
  Rationale: whole numbers and exact fractions, no overflow, deterministic.
- **R6 Independent check.** Decision: on the two levels with the least solver work in each band. Bands 1–2:
  `PuzzleValidator.certify(PuzzleLevel(rulesID:start:solution: witness moves, uniqueness: .none, budget:
  FairnessBudget(minLength: p + C, maxLength: p + C, maxBranching: 9, nodeBudget: 1_000_000)), rules:)` is `.valid`
  with `shortest == p + C` (positions include the locked poses and actions spent; at most 34,770 positions by
  arithmetic). Bands 3–5: every sequence of exactly p − 1 turns and zooms through the puzzle contract (depth first, no
  visited set), each judged by locking every checkpoint greedily at its earliest passing pose along the sequence
  (start included; optimal for ordered locks), finds no win; a shorter winning plan extends to p − 1 by x turns after
  its last lock (x is turnable and wraps in bands 3–5), so none exists. The kernel's pass verdict is memoised per
  (checkpoint, pose) (at most 4,388 reports); the memo caches kernel results, not search states, so the check stays
  independent of the solver. The validator is not used in bands 3–5: band 4 reaches about 2.9·10⁶ positions and band 3
  with `commit alignment` 613,486, above or near the node budget and far over 10 s. Alternatives: the validator in all
  bands (node budget), a second BFS (not independent).
- **R7 Witness layout.** Decision: as feature 532 (schema 1, sorted keys, pretty-printed, one trailing newline):
  number, the level's stored form, actions (turns, zooms and locks, then `commit`), the state digest after every action
  (16 hex characters of the SHA-256 of `pose=[x,y,z,q];locks=[x,y,z,q],…;spent=s`, locks in lock order, with feature
  541's `[x,y,z,q]` pose text), the play fingerprints after `begin`, `dismissTutorial` when the level has one, and each
  action; the terminal report (per locked checkpoint its pose and per pair star, lens, camera [x, y, z], u, v,
  residual and error as reduced fractions; the outcome); the counterexample (depth p − 1, the states settled there and
  at each smaller depth, the nearest miss's loss, moves and failure in words); the difficulty; the candidates skipped.
  Written only with `STARLIGHT_SURVEYORS_WRITE_WITNESSES=1` and `--no-parallel`, compared byte for byte otherwise.
  Decode: a newer schema `r02-g25.newer-schema`; damaged JSON or a level the kernel refuses `r02-g25.malformed`
  (`malformed("unreadable")`, `malformed("level")`); `verify()` replays the actions and re-derives the level as
  candidate `skipped` of entry `number` with its solver plan, counterexample and difficulty, refusing the first part
  that differs `r02-g25.witness` (`number`, `skipped`, `actions`, `replay …`, `digests`, `fingerprints`, `report`,
  `candidate`, `solution`, `counterexample`, `difficulty`).
- **R8 Catalog identity and split.** Decision: `PuzzleCatalog<StarlightSurveyorsPuzzle>.digest(id:
  "starlight-surveyors", identities:)` over the 100 level fingerprints, pinned; `ProgressionRule.standard` (drop 1,
  jump 3) on the witness lengths 3, 4, 5, 6, 7 by band; 20 certification groups of 5; levels cached per process;
  neighbouring-input seeds 2_542 (content boundary) and 2_547 (novelty boundary), after feature 541's 2_541 and 2_546.
- **R9 Source placement.** Decision: new sources in `Core/Content/` so feature 541's non-recursive scan of `Core/`
  keeps its list; the generator tests scan `Core/Content/` for clock and floating-point tokens; the catalog (cache,
  build, digest, progression) in its own `StarlightSurveyorsCatalog.swift`, apart from the generator.
