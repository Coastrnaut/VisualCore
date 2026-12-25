# Tasks: R03-G12-03 — Neon Mosaic Route: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [contracts/grid-symmetry-walk.md](contracts/grid-symmetry-walk.md),
[quickstart.md](quickstart.md), [checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G12-03 --name <check> -- <command>`, with
  relative paths only; the names and commands are plan.md's "Tests and commands" table. Every run stays under 540 s;
  a run that nears it is split by `--filter` into `<check>-a` and `<check>-b` (whole test classes).
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `R3/Package.swift`, `NM/CoreTests/NeonMosaicRouteProbeTests.swift`, the generated resource, tuning
    of `MosaicCurriculumManifest.standard`'s attempt limits after the first compile, the API baseline,
    `Packages/VisualCore/README.md`, `README.md`, `docs/automatedtesting.md`, the spec documents, every run, pin, tick
    and commit.
  - Agent A drafts `Math/GridSymmetry.swift` and `MathTests/GridSymmetryTests.swift`.
  - Agent B drafts `Sim/PuzzleWalk.swift` and `SimTests/PuzzleWalkTests.swift`.
  - Agent C drafts `NM/Core/NeonMosaicRouteCompiler.swift` and `NM/CoreTests/NeonMosaicRouteCompilerTests.swift`,
    against the two lifts' contract.
  - Agent D drafts `NM/Core/NeonMosaicRouteCurriculum.swift` (types, standard manifest, checks, encoding, digest,
    decode, load) and `NM/CoreTests/NeonMosaicRouteCurriculumTests.swift`, against the compiler contract.
  - Agent E drafts `NM/Core/NeonMosaicRouteCurriculum+Authored.swift` (`standardAuthored`, 10 recipes), each checked
    on the lead's Python model.
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead retests every draft
    before a task is ticked (an agent's report is not evidence).
- **Fixtures:** recipes in code; the standard seed 0x0000c20858c7204b (spec clarification 6; never changed after the
  pin); a test-only manifest of 5 small shapes (2 × 3 and 3 × 3 boards, δ 1, movable 3 … 4, attempts 200) for
  `compile` = concatenation, the cross-band duplicate and refusals; one of attempts 1 for exhaustion; the four spec
  counterexamples as fixed levels with the spec's numbers. Every random draw comes from `SeededRandom` with a seed
  derived by `SeedDerivation` from a fixed test constant. No placeholder levels. Pins follow the "RECORD" rule (pin
  after the writing run and two agreeing host runs).
- **Paths:** `Math` is `Packages/VisualCore/Sources/VisualCoreMath`; `MathTests` is
  `Packages/VisualCore/Tests/VisualCoreMathTests`; `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`;
  `SimTests` is `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `R3` is `Packages/ExperiencesRound03`; `NM` is
  `Packages/ExperiencesRound03/NeonMosaicRoute`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI); one band per test case; band 5
  compiled once per suite; no soak, endurance or long replay run; generation always bounded (2,000 route steps, 8
  repair rounds, walks of at most 20 swaps, the shape's attempts).
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure logic; any later
  device check of these levels belongs to the campaign after ImplementationLock-100.

## Lessons carried from R03-G10-03 and R03-G11-03 (applied up front)

- **One band-5 compile per suite**; `compile` = concatenation proven on the small test manifest only.
- **Authored recipes** are checked against moves 1 … 60, their own slack and their band's ideas, never against the
  band shape.
- **Resource bootstrap.** `{}` in the working tree only until the first compile; the `Package.swift` entry is committed
  together with the generated file.
- **CI.** Loops, not nested literals; no `catch let … as` on a typed-throws call; no e-mail- or UUID-shaped literal;
  the API baseline updated before any push with the new public declarations; pushes batched.
- **Text equals code before close** (the last documents task).

## Phase 1: Setup

- [X] T-R03G1203-001 (lead) Baseline: VisualCore sources, `docs/api` and `NM/Core` are unchanged since 6cf54fb3d;
  record `--name baseline` (plan table). Re-read research §0. — Verified 2026-12-25: baseline exit 0 (.autonomy/migration/checks/R03-G12-03.baseline.json)
- [X] T-R03G1203-002 (lead) Resource bootstrap: `NM/Core/Resources/NeonMosaicRouteCurriculum.json` holds `{}` in the
  working tree only; replaced by T-R03G1203-027 and committed only then. Evidence: `host-core-r2`. — Verified 2026-12-25: resource generated (63,779 B) and committed with T-027
- [X] T-R03G1203-003 (lead) `R3/Package.swift`: `NeonMosaicRouteCore` gains `resources:
  [.copy("Resources/NeonMosaicRouteCurriculum.json")]` (no product, target or test target added). Committed with
  T-R03G1203-027. Evidence: `load()` from `Bundle.module` passes in `host-core-r2`, `core-27`, `core-26`. — Verified 2026-12-25: load() from Bundle.module passes in host-core and host-core-r2

## Phase 2: Foundational — the two shared steps (US5)

- [X] T-R03G1203-004 [P] [US5] Write tests first in `MathTests/GridSymmetryTests.swift` (agent A), per
  contracts/grid-symmetry-walk.md (Swift Testing, loops): counts 8 on 3 × 3 and 4 on 3 × 4 in case order; every listed
  symmetry is a bijection on the cells and maps `pairs` onto `pairs`; the 8 images of cell 1 on 3 × 3 by hand; quarter
  turn applied four times is the identity, mirror twice is the identity; nil for `quarterTurn`, `transpose` on 3 × 4,
  for cells −1 and `count`; 1 × 1 and 6 × 6 edges. Check: `--name host-math`. — Verified 2026-12-25: host-math exit 0, 7 tests (GridSymmetryTests)
- [X] T-R03G1203-005 [US5] Write `Math/GridSymmetry.swift` (agent A) exactly per the contract: `GridSymmetry` (8
  cases, `String`, `Sendable`, `Hashable`, `Codable`, `CaseIterable`), `CellGrid.symmetries`,
  `CellGrid.image(of:under:)`; `///` docs with range, cost and determinism. Check: `--name host-math`;
  `--name documented-api-math`. — Verified 2026-12-25: host-math exit 0; documented-api-math exit 0
- [X] T-R03G1203-006 [P] [US5] Write tests first in `SimTests/PuzzleWalkTests.swift` (agent B) with game-free rules
  defined in the test file (a counter on a line 0 … 4 with moves ±1; a two-state toggle): steps −1 → nil; 0 → `[]`;
  same seed → same walk; no step returns to the state before the last move while another move exists; the toggle gives
  nil at step 2; `PuzzleReplay.replayed` of every result is non-nil; one draw per step (two seeds differing only after
  the walk agree on the walk). Check: `--name host-walk`. — Verified 2026-12-25: host-walk exit 0, 8 tests (PuzzleWalkTests; a ring of 5 added for the 50-step walk, the line dead-ends)
- [X] T-R03G1203-007 [US5] Write `Sim/PuzzleWalk.swift` (agent B) exactly per the contract: `PuzzleWalk.walk(_:from:
  steps:random:)`; `///` docs. Check: `--name host-walk`; `--name documented-api-sim`. — Verified 2026-12-25: host-walk exit 0; documented-api-sim exit 0
- [X] T-R03G1203-008 (lead) API baseline: `python3 scripts/check_public_api.py --update`, then `--name api`; only the
  two steps' lines are new, nothing moves. VisualCore README rows in `Packages/VisualCore/README.md`. Pushed only with
  this baseline. — Verified 2026-12-25: API baseline +5 lines (6475); api exit 0; VisualCore README updated

## Phase 3: User Story 1 — a complete, ordered catalog of 100 mosaics (P1) 🎯 MVP

- [X] T-R03G1203-009 [P] [US1] Write tests first in `NM/CoreTests/NeonMosaicRouteCompilerTests.swift` (agent C):
  - **Construction.** For at least 5 fixed recipes (one per band, one with walls, one with δ 5),
    `level(from:id:budget:)` gives rows, columns, walls, δ, source, pins and the start hues exactly and ignores the
    target.
  - **Route.** For each standard δ and 20 seeded draws on 3 × 4 and 4 × 4, `route` returns nil or a path of distinct
    adjacent squares of the asked length starting at the source, with no square j beside an earlier i < j − 1 with
    (j − 1 − i) mod p = 0.
  - **Generation.** For each standard shape, 20 seeded `generate` draws give recipes inside the shape (size, walls, δ,
    movable and extra-pin counts, arrangements), a target that `physicalJudge` solves along a route covering every
    open square, a connected movable region not holding the source, pins sorted and holding the source,
    `start = target`, `slack` = shape slack, `idea` and `note` nil; same seed, same recipe.
  - **Walk.** `walked` gives a start whose movable hue multiset equals the target's and whose pinned hues are equal;
    nil when the walk is nil.
  - **Acceptance.** Fixed levels give `targetFails` (pre-solve), `trivial`, `outOfBand`, `overBudget`, and an accepted
    one whose witness target equals the hidden target and replays with `NeonMosaicRouteReplay.verify` at budget
    swaps + slack.
  - **Compile.** On the small test manifest, `compile` equals the concatenation of its 5 `compileBand` calls with
    summed rejections; ids `nm-001` …; levels rebuilt with id and budget swapCount + slack.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-010 [US1] Write `NM/Core/NeonMosaicRouteCompiler.swift`, part 1 (agent C), per contracts/curriculum.md
  and research D2: `workBudget`, `level(from:id:budget:)`, `route` (fork-aware randomized DFS, at most 2,000
  expansions), `generate` (draw order of D2; rejections `noRoute`, `movable`, `space`, `targetFails`), `walked`
  through `PuzzleWalk.walk` over `NeonMosaicRoutePuzzle(level:)` (adjacent, unpinned, different-hue swaps) and
  `PuzzleReplay.replayed` (`walk`), `accept` through `CurriculumAcceptance.accept`
  (`largestBudget` 60; `stranded` → `unsolvable`; a thrown `MosaicSolverError` → `invalidLevel`), the candidate step
  with rejection keys exactly `noRoute`, `movable`, `space`, `targetFails`, `ambiguous`, `uncertified`, `walk`,
  `invalidLevel`, `trivial`, `unsolvable`, `undecided`, `outOfBand`, `overBudget`, `noContrast`, `unverified`,
  `untaught`, `duplicate`; bands through `CurriculumBandAssembly.assemble`, seeds from the shared filler;
  `finalEntries` with ids `CurriculumText.levelID(prefix: "nm", index:)`, world index / 10 + 1, tier = world, palette
  and variety from `LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)` (scope "r03-g12");
  `compile` through `joinBands`. `///` docs. Check: `--name host-core`; `--name documented-api-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-011 [P] [US1] Write tests first in `NM/CoreTests/NeonMosaicRouteCurriculumTests.swift`, catalog part
  (agent D), each band of the standard manifest compiled once per process (a shared static per band), printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion): 100 entries, 20 per band, ids `nm-001` … `nm-100`,
  world and tier (SC-R03G1203-001); every witness verifies with `NeonMosaicRouteReplay.verify` and its
  `NeonMosaicRouteReplay.actions(for:level:)` applied to a `NeonMosaicRoutePlay` followed by `.commit` give
  `solved` with swapCount = swaps.count ≤ budget ≤ 60; palette and variety equal
  `planCurriculum` for the standard seed (FR-R03G1203-011). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-012 [US1] Write `NM/Core/NeonMosaicRouteCurriculum.swift`, part 1 (agent D): `MosaicIdea`,
  `MosaicRecipe`, `MosaicBoardSize`, `MosaicBandShape`, `MosaicCurriculumManifest` (constants `perBand` 20,
  `authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id `neon-mosaic-route`,
  seed 0x0000c20858c7204b, the spec's band table with names "first-light", "walls-and-strides", "echoes",
  "big-boards", "mazes" and attempts 2,000, `standardAuthored`), `MosaicCurriculumEntry`, `MosaicCurriculumError`
  (reason code `r3-g12.curriculum`, `CurriculumFillFailure`, `CurriculumStoreFailure`), `NeonMosaicRouteCurriculum`
  init. `///` docs. Check: `--name host-core`; `--name documented-api-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-013 (lead) Probe: `NM/CoreTests/NeonMosaicRouteProbeTests.swift` runs the candidate step (generate,
  repair, walk, accept, idea check; no duplicate check) per standard shape until 30 acceptances or the shape's
  attempts, and prints one `PROBE <band>` line (attempts, acceptances, rejections by reason, repairs, swap range and
  median, largest search nodes, states and certificate); expects at least one acceptance per band; no wall-clock
  assertion. Figures go to research §Tuning beside the model's (D8); a band that does not fill is narrowed by the
  fallback order of clarify Q3 and recorded in the spec table. Check: `--name probe`. — Verified 2026-12-25: probe-r2 exit 0, all 5 bands accept 30, medians 2/3/4/5/8 (research Tuning); first probe stopped at 540 s, fixed by MosaicSearchContext

## Phase 4: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1203-014 [P] [US2] Write tests in `NM/CoreTests/NeonMosaicRouteCurriculumTests.swift`, resource part
  (agent D): digest of `load()` equals a pinned constant ("RECORD" until two host runs agree, printing
  `PROBE curriculum-digest <value>`); per band (5 cases) the shared static encodes equal to the resource's entries
  (`VC_WRITE_CURRICULUM` writes the fresh full catalog instead); `decode(encoded())` round trip; stored rejection
  totals equal the per-band sum; LF ending and sorted keys; a changed seed changes a generated band-1 level and none of
  band 1's authored ones; seeds 0 and `UInt64.max` accepted. Check: `--name host-core`, `--name host-core-r2`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-015 [US2] Write `NM/Core/NeonMosaicRouteCurriculum.swift`, part 2 (agent D): `digest` through
  `CurriculumText.catalogDigest` (line `<fingerprint> <swapCount> <target.line>`); `encoded()` through
  `CurriculumDocument` with `CanonicalJSON.encoder` and a final LF; stored fields per clarify Q4 (swap and contrast
  rows as square ids `r<row>c<column>` via `NeonMosaicRouteWave.squareID`); `decode` through
  `CurriculumDocument.decodeCatalog` (levels canonical, rows parsed with `square(_:id:)` and checked as allowed swaps,
  reason text a failing judgement's `canonicalText`, world, tier, swapCount, target a board of the level, every witness
  verified); `load()` through `CurriculumText.resourceData(bundle: .module, name:)`. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0

## Phase 5: User Story 3 — each mosaic unique, reachable, proven and fair (P1)

- [X] T-R03G1203-016 [P] [US3] Write tests in `NM/CoreTests/NeonMosaicRouteCompilerTests.swift`, proof part (agent C),
  with the spec's numbers:
  - **Counterexample 1.** The δ-6 snake on 3 × 3 forks (square 0 beside 1 and 3 with the wanted hue); `route` with
    δ 6 never returns a route with a refused adjacency.
  - **Counterexample 2.** 3 × 3, δ 11, source 6, hues 2,1,8,3,0,9,4,11,10, pins 2,6: 2 solutions; `repair` pins square
    0; then 1 solution; search work 30,745 → 3,847 (printed; asserted only as a decrease).
  - **Counterexample 3.** 3 × 4, wall 0, δ 1, source 1, hues 0,1,2,7,10,9,3,8,6,5,4, pins 1,2,3,7,9,10,11 and its
    half-turn image with h → 7 − h, δ 11: different fingerprints, equal geometry keys, 1 solution at 2 swaps each.
  - **Counterexample 4.** The 4-swap walk of the spec reaches a start the solver solves in 2 swaps to the target.
  - **Images.** For 3 fixed levels, `images` has at most 192 entries, the level first, and every image has the same
    solution count and swap count.
  - **Repair.** 8 rounds without uniqueness or the movable minimum → `ambiguous`; no certificate → `uncertified`.
  - **Geometry key.** Equal under a quarter turn (square board), a half turn, a reflection, a hue shift, a negation and
    for levels differing only in id, budget or start; different for a moved wall and a moved pin.
  - **Brute force.** On every accepted level of the small manifest, enumeration with `physicalJudge` agrees with the
    solver's count.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-017 [US3] Write `NM/Core/NeonMosaicRouteCompiler.swift`, part 2 (agent C), per research D3 and D4:
  `repair`, `repaired` through `CurriculumRepair.repaired` (8 rounds; competitor through `CurriculumDraw.competitor`
  over the certificate's solution entries; the first differing movable square in `variables` order pinned; nil below
  the movable minimum; authored recipes never repaired), `domainVector` through `CurriculumDraw.indices`, `images`
  (at most 192, the key level first, built through `CellGrid.image(of:under:)`), `geometryKey` through
  `CanonicalJSON.leastFingerprint` over the target hues. No second copy of any shared step. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-018 [P] [US3] Write tests in `NM/CoreTests/NeonMosaicRouteCurriculumTests.swift`, uniqueness part
  (agent D): all 100 certificates re-check to 1 with `NeonMosaicRouteReplay.verifyCertificate`; every solve `solved`
  with a contrast and swaps in its band's range (generated) or 1 … 60 (authored); brute force with `physicalJudge` and
  `PuzzleValidator.certify` agree with count 1 on every level of bands 1 … 4; 0 duplicate fingerprints and keys; a
  quarter-turned copy of a square-board level and a half-turned, reflected, hue-shifted and negated copy of a catalog
  level are each refused `duplicate` (SC-R03G1203-002, 003). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0

## Phase 6: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1203-019 [P] [US4] Write `NM/Core/NeonMosaicRouteCurriculum+Authored.swift` (agent E): the internal
  static `MosaicCurriculumManifest.standardAuthored`, 10 recipes in band order with ideas `swap`, `pin`, `wall`,
  `stride`, `echo`, `backward`, `bigBoard`, `crowd`, `maze`, `practice` (research D6), each using only its band's ideas
  or earlier ones, at most 40,320 arrangements, a start that is not the target, slack 0 … 10, an English note of
  1 … 80 characters with no e-mail- or identifier-shaped text, and no level copied from another game. Each first
  checked on the lead's Python model: one solving arrangement, a contrast, swaps 1 … 60. Evidence: `checkAuthored`
  accepts all 10. Check: `--name host-core`. — Verified 2026-12-25: 10 recipes checked on the model (check_output 10 OK); checkAuthored accepts all 10 in host-core
- [X] T-R03G1203-020 [P] [US4] Write tests in `NM/CoreTests/NeonMosaicRouteCurriculumTests.swift`, teaching part
  (agent D): the first 2 entries of each band are the authored recipes in order with idea and note; no entry uses an
  idea introduced in a later band; `practice` never returned by `ideas`; generated swap counts non-decreasing within
  each band; medians of the 18 generated levels strictly rising (SC-R03G1203-005, 006). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-021 [US4] Write `NM/Core/NeonMosaicRouteCompiler.swift`, part 3 (agent C): `ideas(_:)` per the spec's
  use rules, `introduction(of:)`, the idea gate through `CurriculumIdeas.isTaught` (`untaught`), `checkAuthored`
  (moves 1 … 60, own slack, no repair, its band's ideas, the seen check; a failure throws `.recipe(index:reason:)`).
  Unit test in the compiler file: `ideas` for one level per idea; a 4 × 4 board without walls is `bigBoard`. Check:
  `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0

## Phase 7: User Story 5 — refusals and reports (P2)

- [X] T-R03G1203-022 [P] [US5] Write tests in `NM/CoreTests/NeonMosaicRouteCurriculumTests.swift`, refusal part
  (agent D); every refusal carries `r3-g12.curriculum` (SC-R03G1203-007): manifest refusals in check order (not a slug;
  4 shapes; 9 recipes; attempts 10,001; moves 0 … 3; slack 11; `practice` in a shape's ideas; a recipe the level
  refuses with its reason code, for example a pinned list without the source → `r3-g12.pinned`; a target that does not
  solve; start = target; missing idea; note of 81 characters), each naming the first bad value; exhaustion with
  attempts 1 throws `.exhausted(band:level:rejections:)` and returns no partial catalog; decode refusals (schema 2,
  tampered digest, noncanonical level, bad swap row, bad reason text, wrong world, tier or swapCount). Check:
  `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-023 [US5] Write `NM/Core/NeonMosaicRouteCurriculum.swift`, part 3 (agent D): the manifest
  initializer's checks in the contract's order through `CurriculumText.isSlug`, `CurriculumManifestCheck.validate` and
  `CurriculumText.isWithin`; recipe checks with id "nm-key" and budget 60. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0
- [X] T-R03G1203-024 [P] [US5] Write tests in `NM/CoreTests/NeonMosaicRouteCompilerTests.swift`, report part (agent
  C): a failing authored recipe throws `.recipe(index:reason:)`; a geometry key repeated across bands of the small
  manifest throws `.exhausted` with `["duplicate": 1]`. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (151 tests, 10 suites, incl. compiler 19); documented-api-core exit 0

## Phase 8: Integration — install, full compile, tuning, resource and pins

- [X] T-R03G1203-025 (lead) Install the drafts of agents C, D and E; scan them for e-mail- or UUID-shaped literals and
  absolute paths; `swift test --package-path R3 --filter NeonMosaicRouteCompilerTests` until green; run the probe
  (`--name probe`) and record its lines in research §Tuning. Check: `--name documented-api-core`. — Verified 2026-12-25: drafts C/D/E installed, literal scan clean, compiler suite green (19 tests), probe recorded
- [X] T-R03G1203-026 (lead) Full compile; where a band is exhausted, a test class exceeds 30 s or the medians do not
  rise, tune only attempt limits (never above 10,000) or authored recipes, or narrow a band by clarify Q3's fallback
  order (never the checks, never wider), recording each change in research §Tuning and the spec table. Then the
  type-check scan of the new test files with `-warn-long-expression-type-checking=100`; result in research §Tuning. — Verified 2026-12-25: full compile fills all bands without tuning, medians 2/3.5/4/6.5/7.5; type-check scan clean (research Tuning)
- [X] T-R03G1203-027 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the
  digest, record the byte count in research §Tuning (under 1 MB), then `--name host-core` and `--name host-core-r2`.
  Commit the resource with T-002/003. — Verified 2026-12-25: resource 63,779 B, digest 18296361 pinned after the writing run and two agreeing host runs (host-core, host-core-r2)

## Phase 9: Platforms

- [X] T-R03G1203-028 Run `--name core-27` and `--name core-26` (`NeonMosaicRouteCoreTests`; the loaded digest equals
  the pin), `--name math-27`, `--name math-26` (`VisualCoreMathTests` with `GridSymmetryTests`) and `--name sim-27`,
  `--name sim-26` (`VisualCoreSimulationTests` with `PuzzleWalkTests`) (SC-R03G1203-004, 008); iOS 27 and 26 in
  parallel; each under 540 s. — Verified 2026-12-25: core-27 and core-26 exit 0 (151 tests, digest 18296361 loaded), math-27/-26 exit 0 (473 tests), sim-27/-26 exit 0 (689 tests)

## Phase 10: CI

- [X] T-R03G1203-029 (lead) `--name ci-mirror-c` (group c already names `NeonMosaicRoute`; no workflow change; split
  into `-a`/`-b` by whole classes if it nears 540 s) and `--name baseline-host`. — Verified 2026-12-25: ci-mirror-c exit 0 (21 bundles, NeonMosaicRoute 151 tests, 64 s), baseline-host exit 0 (VisualCoreMath 473, VisualCoreSimulation 689: +7 and +8), manifests exit 0 for all 9 (manifests-<game>)
- [ ] T-R03G1203-030 (lead) After pushing the resource commit, read its `ci` run with `gh run list` (never watching a
  queued run); record the outcome in research §Tuning; a failure is fixed before the gate is recorded.

## Phase 11: Reference regression

- [X] T-R03G1203-031 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-25: reference-1 exit 0 (xcframework, ProjectM sim build, clean), reference-2 exit 0 (4/4: ANGLE rendering and ProjectM reference on iOS 27 and 26)

## Phase 12: Documents

- [X] T-R03G1203-032 (lead) `docs/automatedtesting.md` (the two lifts, the mosaic probe, the resource and its
  `VC_WRITE_CURRICULUM` rewrite) and README (R03-G12 row: R03-G12-03 pass and the lifts; the ExperiencesRound03 row;
  the date). Then `--name script-tests` in its three parts, alone. — Verified 2026-12-25: testing doc entry (lifts, probe, resource, VC_WRITE_CURRICULUM, orphan helper lesson), README R03-G12 and ExperiencesRound03 rows; docs exit 0; script-tests-a/-b/-c exit 0
- [X] T-R03G1203-033 (lead) Reconcile the text with the installed code: contracts (every public declaration, internal
  statics as built), research D2/D3/D4 (every redraw and rejection path as built), the spec's band table (any
  narrowing), data-model.md; then `--name docs`. — Verified 2026-12-25: contracts (internal statics, image order, probe mapping, contrast decode, strictly ascending deltas), research D2-D4 as built, spec counterexample 1, plan test time, data model; docs exit 0

## Phase 13: Close

- [ ] T-R03G1203-034 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then the catalog
  check last (`--name catalog`), seal and record.

## Dependencies

- T-001 → every agent brief. T-004 → T-005; T-006 → T-007; T-005, T-007 → T-008, and → T-010, T-017 (the compiler
  calls both lifts).
- Agent C: T-009 → T-010; T-016 → T-017; T-021; T-024. Agent D: T-011 → T-012; T-014 → T-015; T-018; T-020;
  T-022 → T-023. T-012 (types) is the contract C and E compile against; T-019 is read by T-012's `standard`.
- T-010, T-012, T-015, T-017, T-019, T-021, T-023 → T-025 → T-026 → T-027 (with T-002, T-003) → T-028 … T-033 →
  T-034. T-013 needs T-010 and T-017 and runs in T-025.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A, B, C, D and E draft at the same time (disjoint files; C against the lifts' contract); the lead runs
  T-001 … T-003, installs A and B (T-008), writes the probe (T-013), then installs C, D and E together (T-025).
- `core-27`/`core-26`, `math-27`/`math-26` and `sim-27`/`sim-26` in parallel pairs; the reference chunks and script
  tests alone.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 levels whose witnesses replay) once T-010, T-012 and T-019 pass `host-core`; US3's
proofs ride on the same compile; then the stored resource and pins (US2), teaching and refusals (US4, US5), platforms,
CI, reference, documents and the close. The lifts of US5 are foundational because the compiler calls them.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1203-001 | 009, 010, 011, 012, 026 |
| FR-R03G1203-002 | 014, 015, 027 |
| FR-R03G1203-003 | 012, 013, 025, 026 |
| FR-R03G1203-004 | 009, 010, 016, 017 |
| FR-R03G1203-005 | 009, 010, 018 |
| FR-R03G1203-006 | 016, 017, 018 |
| FR-R03G1203-007 | 016, 017, 018 |
| FR-R03G1203-008 | 019, 020, 021 |
| FR-R03G1203-009 | 022, 023, 026 |
| FR-R03G1203-010 | 014, 015, 027 |
| FR-R03G1203-011 | 011 |
| FR-R03G1203-012 | 004 … 008, 022, 023 |
| SC-R03G1203-001 … 008 | 011; 016, 018; 018; 014, 027, 028; 020; 020, 026; 022; 008, 028–031 |

## Analyze amendments (2026-12-25)

Report checked against the committed `CurriculumRepair.repaired`, `CurriculumProbe`, `CurriculumDraw.competitor` and
`indices`, `ProductRefutation.solutions`, `PuzzleRules`, `PuzzleReplay.replayed`, `SeededRandom.int(_:)`,
`LevelVarietyPlanner.planCurriculum`, `NeonMosaicRoutePuzzle(level:)`, `NeonMosaicRoutePlay` and the solver and replay;
0 critical, 0 high, 0 medium, 5 low; coverage 100 %.

- F1 (low): T-R03G1203-011 now names `NeonMosaicRouteReplay.actions(for:level:)` and `.commit` for the play check.
- F2 (low): T-R03G1203-010 now says the walk runs over `NeonMosaicRoutePuzzle(level:)`, whose moves are adjacent,
  unpinned, different-hue swaps.
- F3 (stale assumption, verify at T-R03G1203-017): the repair's goal is the target's indices over the solver's
  per-variable domains of the target-as-start level (`NeonMosaicRouteWave.domain`, the distinct movable hues).
- F4 (low): the archived prompt's unique mechanic and shader signature are owned by R03-G12-01 (rules) and
  R03-G12-04/05 (GLSL); this feature has no shader (checklist CHK023). No artifact change.
- F5 (stale assumption, verify at T-R03G1203-016): counterexample 2's pin of square 0 assumes square 0 is the first
  differing variable of the first listed competitor; the spec number is corrected if the built order differs.
