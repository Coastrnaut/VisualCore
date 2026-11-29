# Research: R02-G24-02

- **R1 No kernel extension.** Decision: feature 531's level, play and puzzle contract stay as built; only the two
  refusals are added. Rationale: every manifest budget (8 … 19) lies in the kernel's 1 … 24, and a move already names a
  piece of the current plan and a plane of the level's cleavage set (at most 612 moves, far fewer on the band
  lattices). Alternatives: a move filter in the kernel (it would change feature 531's fingerprints for nothing).
- **R2 Winning plan first.** Decision: draw the seeds, the bedrock (the lowest-index seed whose chunk holds a bottom-row
  cell) and the planes, then the plan of the band's length p (splits, then lifts, at least one lift, the emphasised
  kind first); compute its pieces, lifts, exposure and support on the chunk grid with the kernel's internal helpers
  (`chunks(width:height:seeds:)`, `startPieces`, `divide`, `exposure`, `adjacency`: a level cannot exist without gems,
  so "the commit with no gems" is this probe, and a test checks the finished level's report of the plan wins); skip
  a plan that leaves rock unsupported; take the targets from exposed cells below row 0 in kept pieces, the other nodes
  from kept pieces, plain seams where the plan's splits cross, the energy = plan cost + slack. Rationale: every
  candidate is solvable by construction and the generating plan wins its own commit; the solver then proves a plan of
  length p minimal or the candidate is skipped. A quick check skips a plan that still wins without one of its actions
  before the solver runs (the solver would find the shorter plan; this only answers sooner).
- **R3 Breadth-first by action count.** Decision: the solver walks depths 0 … p; within a depth it expands plans in
  ascending loss (ties by discovery) and the puzzle contract's move order (feature 531, research R15); reachability
  skips a plan already reached (a plan is its splits in order and its lifts as a set — `CrystalQuarryPlan`, whose lifts
  are canonical); the first win ends the search. Rationale: a plan of s splits and l lifts is always s + l actions from
  the start (no unsplit or unlift moves), so the first win at depth d is minimal and the depths below form the proof.
  Two split orders are different plans: the commit judges splits in plan order (step, energy left, pieces named).
  Alternatives: A* with an admissible heuristic (no simple admissible bound on buried targets per action exists).
- **R4 Measurements.** Decision: the first implementation task measures the real catalog (accepted candidate index per
  band, work per level and catalog, witness lengths, slowest level and group of five) and records it here; adjustment
  ladder if an entry reaches `generation(n)` or a group of five exceeds 6 s: first a lean judge (internal, equal to the
  kernel's report and move order by test, as feature 522's `ErosionPainterJudge`; every reported plan is still replayed
  through the play), then the band's critical chances, then its energy slack (toward 0), then its other-node count,
  never the lattice, p or the manifest's budgets; the candidate bound may be raised (candidates are cheap; feature 522
  went from 1 024 to 4 096). Measured 2026-11-29 (T-R02G2402-003, debug host build, one full catalog build, while
  another host run was going): every entry accepted at the spec's profiles with no ladder step; witness length 2 (bands
  1, 2), 3 (bands 3, 4) and 4 (band 5) for all levels; highest accepted candidate index 182, 8, 123, 130 and 247 by
  band; highest solver work 32, 54, 142, 390 and 1 840 by band (bound 50 000); the whole catalog about 14–16 s, the
  slowest level 97 (about 1.1 s, mostly skipped candidates) and the slowest group of five levels 96 … 100 (about 3.4–4.0
  s); skips over the build: 1 133 shorter, 503 too few qualifying cells, 340 unsupported, 119 disconnected chunks, 31
  not minimal, 1 draw. The catalog build is a shared per-process fixture (cached by `CrystalQuarryCatalog.levels()`):
  the first test that touches it pays the build once; every test's own work stays well under 10 s (measured locally,
  never asserted).
- **R5 Loss.** Decision: 16 × the targets buried + 1 024 when the commit fails `energy`, `gem` (cleaved or carried) or
  `collapse`. Rationale: whole numbers; zero exactly when won; plans opening more targets first.
- **R6 Witness layout.** Decision: as feature 522 (schema 1, sorted keys, pretty-printed, one trailing newline;
  per-action 16-hex state digests of the plan, the selected plane and the actions spent; play fingerprints after
  `begin`, `dismissTutorial` when the level has one, and each action; terminal commit report with the exposed seam
  count, targets exposed of all, the chunk grid and the chunk adjacency, pieces, supported pieces and support graph,
  energy spent and left, outcome; counterexample with nearest miss; difficulty; skipped candidates); written only with
  `CRYSTAL_QUARRY_WRITE_WITNESSES=1`, compared byte for byte otherwise; a stored chunk grid or adjacency that no longer
  matches the level's seeds is refused `witness("chunks")` (the manifest's "counterexample that violates `Voronoi
  chunk adjacency`").
- **R7 Catalog identity and split.** Decision: `PuzzleCatalog<CrystalQuarryPuzzle>.digest(id: "crystal-quarry",
  identities:)` pinned; 20 certification groups of 5; levels cached per process; neighbouring-input seeds 2_532
  (content boundary) and 2_537 (novelty boundary).
- **R8 Source placement.** Decision: new sources in `Core/Content/` so feature 531's scans of `Core/` keep their lists;
  the catalog (cache, build, digest, progression) in its own `CrystalQuarryCatalog.swift`, apart from the generator.
