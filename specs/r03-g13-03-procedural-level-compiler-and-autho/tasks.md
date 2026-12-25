# Tasks: R03-G13-03 — Spectrum Garden: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md),
[contracts/modular-rank-transpose.md](contracts/modular-rank-transpose.md), [quickstart.md](quickstart.md),
[checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G13-03 --name <check> -- <command>`, with
  relative paths only; the names and commands are plan.md's "Tests and commands" table. Every run stays under 540 s;
  a run that nears it is split by `--filter` into `<check>-a` and `<check>-b` (whole test classes).
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `R3/Package.swift`, `SG/CoreTests/SpectrumGardenProbeTests.swift`, the generated resource, tuning of
    `GardenCurriculumManifest.standard`'s attempt limits, the API baseline, `Packages/VisualCore/README.md`,
    `README.md`, `docs/automatedtesting.md`, the spec documents, every run, pin, tick and commit.
  - Agent A drafts `Math/ModularRank.swift` and `MathTests/ModularRankTests.swift`.
  - Agent B drafts `Math/CellGrid+Transpose.swift` and `MathTests/CellGridTransposeTests.swift`.
  - Agent C drafts `SG/Core/SpectrumGardenCompiler.swift` and `SG/CoreTests/SpectrumGardenCompilerTests.swift`,
    against the two lifts' contract.
  - Agent D drafts `SG/Core/SpectrumGardenCurriculum.swift` and `SG/CoreTests/SpectrumGardenCurriculumTests.swift`,
    against the compiler contract.
  - Agent E drafts `SG/Core/SpectrumGardenCurriculum+Authored.swift` (`standardAuthored`, 10 recipes from the
    specify-time model, `g1303/report.md` §7).
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead retests every draft
    before a task is ticked (an agent's report is not evidence).
- **Fixtures:** recipes in code; the standard seed 0x00000d20d4eac3c6 (never changed after the pin); a test-only
  manifest of 5 small shapes (3 × 3 boards, 1 … 2 turnable lamps, attempts 200) for `compile` = concatenation, the
  cross-band duplicate and refusals; one of attempts 1 for exhaustion; the three spec counterexamples as fixed levels
  with the spec's numbers. Every random draw comes from `SeededRandom` with a seed derived by `SeedDerivation` from a
  fixed test constant. No placeholder levels. Pins follow the "RECORD" rule (pin after the writing run and two
  agreeing host runs).
- **Paths:** `Math` is `Packages/VisualCore/Sources/VisualCoreMath`; `MathTests` is
  `Packages/VisualCore/Tests/VisualCoreMathTests`; `R3` is `Packages/ExperiencesRound03`; `SG` is
  `Packages/ExperiencesRound03/SpectrumGarden`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI); one band per test case; band 5
  compiled once per suite; no soak or long replay run; generation always bounded (8 repair rounds, 64 start tries,
  the shape's attempts).
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure logic; any later
  device check of these levels belongs to the campaign after ImplementationLock-100.

## Lessons carried from R03-G12-03 (applied up front)

- **One band-5 compile per suite**; `compile` = concatenation proven on the small test manifest only.
- **Authored recipes** are checked against moves 1 … 56, their own slack and their band's ideas, never against the
  band shape.
- **Resource bootstrap.** `{}` in the working tree only until the first compile; the `Package.swift` entry is committed
  together with the generated file.
- **CI.** Loops, not nested literals; no `catch let … as` on a typed-throws call; no e-mail- or UUID-shaped literal;
  the API baseline updated before any push with the new public declarations; pushes batched.
- **Text equals code before close** (the last documents task).

## Phase 1: Setup

- [X] T-R03G1303-001 (lead) Baseline: VisualCore sources, `docs/api` and `SG/Core` are unchanged since c3473c02b;
  record `--name baseline` (plan table). — Verified 2026-12-25: baseline exit 0 (.autonomy/migration/checks/R03-G13-03.baseline.json)
- [X] T-R03G1303-002 (lead) Resource bootstrap: `SG/Core/Resources/SpectrumGardenCurriculum.json` holds `{}` in the
  working tree only; replaced by T-R03G1303-027 and committed only then. Evidence: `host-core-r2`. — Verified 2026-12-25: resource generated and committed with T-027; load() from Bundle.module passes in host-core and host-core-r2
- [X] T-R03G1303-003 (lead) `R3/Package.swift`: `SpectrumGardenCore` gains `resources:
  [.copy("Resources/SpectrumGardenCurriculum.json")]` (no product, target or test target added). Committed with
  T-R03G1303-027. Evidence: `load()` from `Bundle.module` passes in `host-core-r2`, `core-27`, `core-26`. — Verified 2026-12-25: resource generated and committed with T-027; load() from Bundle.module passes in host-core and host-core-r2

## Phase 2: Foundational — the two shared steps (US5)

- [X] T-R03G1303-004 [P] [US5] Write tests first in `MathTests/ModularRankTests.swift` (agent A), per
  contracts/modular-rank-transpose.md (Swift Testing, loops): `rank` against brute-force span counting on seeded random
  matrices up to 4 × 4 modulo 2, 3, 5 and 7; negative and large entries reduced; empty matrix rank 0; nil for modulus
  1, 4, 0 and ragged rows; `columnsIndependent` modulo 12 against a walk of every vector of Z₁₂ⁿ (n ≤ 3) on seeded
  random 0/1 tables of up to 6 rows; two equal columns dependent; a 5-cycle incidence (det 2) dependent modulo 12 and
  independent modulo 3; no columns independent; nil for n < 2. Check: `--name host-math`. — Verified 2026-12-25: host-math exit 0, 14 tests (ModularRankTests 9, CellGridTransposeTests 5); documented-api-math exit 0
- [X] T-R03G1303-005 [US5] Write `Math/ModularRank.swift` (agent A) exactly per the contract: `ModularRank.rank(_:
  modulo:)`, `ModularRank.columnsIndependent(_:modulo:)`; `///` docs with range, cost and determinism. Check:
  `--name host-math`; `--name documented-api-math`. — Verified 2026-12-25: host-math exit 0, 14 tests (ModularRankTests 9, CellGridTransposeTests 5); documented-api-math exit 0
- [X] T-R03G1303-006 [P] [US5] Write tests first in `MathTests/CellGridTransposeTests.swift` (agent B): for every
  size 2 … 6 × 2 … 6, `transposed` has rows and columns swapped; each of the 4 swapping symmetries is a bijection onto
  `transposed` and maps 4-adjacent pairs to 4-adjacent pairs; the documented formulas on 3 × 4 by hand; equality with
  `image(of:under:)` on square grids; nil for the other 4 symmetries and for cells −1 and `count`. Check:
  `--name host-math`. — Verified 2026-12-25: host-math exit 0 (CellGridTransposeTests 5 tests); documented-api-math exit 0
- [X] T-R03G1303-007 [US5] Write `Math/CellGrid+Transpose.swift` (agent B) exactly per the contract:
  `CellGrid.transposed`, `CellGrid.transposedImage(of:under:)`; `///` docs. Check: `--name host-math`;
  `--name documented-api-math`. — Verified 2026-12-25: host-math exit 0 (CellGridTransposeTests 5 tests); documented-api-math exit 0
- [X] T-R03G1303-008 (lead) API baseline: `python3 scripts/check_public_api.py --update`, then `--name api`; only the
  two steps' lines are new, nothing moves. VisualCore README rows in `Packages/VisualCore/README.md`. Pushed only with
  this baseline. — Verified 2026-12-25: API baseline +5 lines (6480); api exit 0; VisualCore README updated

## Phase 3: User Story 1 — a complete, ordered catalog of 100 gardens (P1) 🎯 MVP

- [X] T-R03G1303-009 [P] [US1] Write tests first in `SG/CoreTests/SpectrumGardenCompilerTests.swift` (agent C):
  - **Construction.** For at least 5 fixed recipes (one per band), `level(from:id:budget:)` gives rows, columns, lamps,
    flowers, lampHues = start, pinned, blooms = `blooms()`, pattern and panes exactly and ignores the target.
  - **Generation.** For each standard shape, 20 seeded `generate` draws give recipes inside the shape (size, turnable,
    pinned, flower and marked counts, transfers 0 in bands 1 and 2), every lamp and flower in a pane, no inert flower,
    `isTwinFree` true, a pattern whose marked rows have full rank modulo 2 and 3, marked blooms equal to the target
    mixes and unmarked ones different, `start = target`; same seed, same recipe.
  - **Spine.** For the generated drafts, the target is the only setting meeting every marked bloom (brute force over
    the turnable lamps).
  - **Acceptance.** Fixed levels give `targetFails` (pre-solve), `outOfBand`, `overBudget`, and an accepted one whose
    witness target equals the hidden target and replays with `SpectrumGardenReplay.verify` at budget moves + slack.
  - **Compile.** On the small test manifest, `compile` equals the concatenation of its 5 `compileBand` calls with
    summed rejections; ids `sg-001` …; levels rebuilt with id and budget moveCount + slack.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-010 [US1] Write `SG/Core/SpectrumGardenCompiler.swift`, part 1 (agent C), per contracts/curriculum.md
  and research D2: `workBudget`, `level(from:id:budget:)`, `generate` (draw order of D2; rejections `isolated`,
  `inert`, `twin`), `isTwinFree` through `ModularRank.columnsIndependent(_:modulo: 12)`, `spine`, the start through
  `CurriculumDraw.start` (sizes 12, half widths 6, moves n … n, 64 tries; `noCandidate`), `accept` through
  `CurriculumAcceptance.accept` (`largestBudget` 60; a thrown `GardenSolverError` → `invalidLevel`), the candidate
  step with rejection keys exactly `isolated`, `inert`, `twin`, `ambiguous`, `uncertified`, `noCandidate`,
  `invalidLevel`, `trivial`, `unsolvable`, `undecided`, `targetFails`, `outOfBand`, `overBudget`, `noContrast`,
  `unverified`, `turnsMismatch`, `untaught`, `duplicate`; bands through `CurriculumBandAssembly.assemble`, seeds from
  the shared filler; `finalEntries` with ids `CurriculumText.levelID(prefix: "sg", index:)`, world index / 10 + 1, tier
  = world, palette and variety from `LevelVarietyPlanner.planCurriculum(varietySpec, seed:, bands: 5, perBand: 20)`
  (scope "r03-g13"); `compile` through `joinBands`. `///` docs. Check: `--name host-core`;
  `--name documented-api-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-011 [P] [US1] Write tests first in `SG/CoreTests/SpectrumGardenCurriculumTests.swift`, catalog part
  (agent D), each band of the standard manifest compiled once per process (a shared static per band), printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion): 100 entries, 20 per band, ids `sg-001` … `sg-100`,
  world and tier (SC-R03G1303-001); every witness verifies with `SpectrumGardenReplay.verify` and its
  `SpectrumGardenReplay.actions(for:in:)` (ending in their own `commit(tick:)`) played on a `SpectrumGardenPlay` give
  `solved` with
  moveCount = turns.count ≤ budget ≤ 60; palette and variety equal `planCurriculum` for the standard seed
  (FR-R03G1303-011). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-012 [US1] Write `SG/Core/SpectrumGardenCurriculum.swift`, part 1 (agent D): `GardenIdea`,
  `GardenRecipe` (with `blooms()`), `GardenBoardSize`, `GardenBandShape`, `GardenCurriculumManifest` (constants
  `perBand` 20, `authoredPerBand` 2, `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id
  `spectrum-garden`, seed 0x00000d20d4eac3c6, the spec's band table with names "first-light", "shared-light",
  "glass-and-pins", "crowded-beds", "full-garden" and attempts 2,000, `standardAuthored`), `GardenCurriculumEntry`,
  `GardenCurriculumError` (reason code `r3-g13.curriculum`, `CurriculumFillFailure`, `CurriculumStoreFailure`),
  `SpectrumGardenCurriculum` init. `///` docs. Check: `--name host-core`; `--name documented-api-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-013 (lead) Probe: `SG/CoreTests/SpectrumGardenProbeTests.swift` runs the candidate step (generate,
  repair, start, accept, idea check; no duplicate check) per standard shape until 30 acceptances or the shape's
  attempts, and prints one `PROBE <band>` line (attempts, acceptances, rejections by reason, repairs, move range and
  median, largest search work and certificate); expects at least one acceptance per band; no wall-clock assertion.
  Figures go to research §Tuning beside the model's; a band that does not fill is narrowed (never widened) and
  recorded in the spec table. Check: `--name probe`. — Verified 2026-12-25: probe exit 0, all 5 bands accept 30 in 35-68 attempts, medians 3/6/9.5/13/16 (research Tuning)

## Phase 4: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1303-014 [P] [US2] Write tests in `SG/CoreTests/SpectrumGardenCurriculumTests.swift`, resource part
  (agent D): digest of `load()` equals a pinned constant ("RECORD" until two host runs agree, printing
  `PROBE curriculum-digest <value>`); per band (5 cases) the shared static encodes equal to the resource's entries
  (`VC_WRITE_CURRICULUM` writes the fresh full catalog instead); `decode(encoded())` round trip; stored rejection
  totals equal the per-band sum; LF ending and sorted keys; a changed seed changes a generated band-1 level and none of
  band 1's authored ones; seeds 0 and `UInt64.max` accepted. Check: `--name host-core`, `--name host-core-r2`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-015 [US2] Write `SG/Core/SpectrumGardenCurriculum.swift`, part 2 (agent D): `digest` through
  `CurriculumText.catalogDigest` (line `<fingerprint> <moveCount> <target.line>`); `encoded()` through
  `CurriculumDocument` with `CanonicalJSON.encoder` and a final LF; stored fields per clarify Q4 (turn and contrast rows
  as lamp bed ids via `SpectrumGardenLight.bedID` with direction ±1); `decode` through
  `CurriculumDocument.decodeCatalog` (levels canonical, rows parsed with `bed(_:id:)` and checked as turnable lamps,
  reason text the `physicalJudge` `canonicalText` of the turned target, world, tier, moveCount, target a setting of the
  level, every witness verified); `load()` through `CurriculumText.resourceData(bundle: .module, name:)`. Check:
  `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0

## Phase 5: User Story 3 — each garden unique, reachable, proven and fair (P1)

- [X] T-R03G1303-016 [P] [US3] Write tests in `SG/CoreTests/SpectrumGardenCompilerTests.swift`, proof part (agent C),
  with the spec's numbers:
  - **Counterexample 1.** The twin draft: `isTwinFree` false; the solver counts 12 solutions and reaches [2, 0] in 5
    turns; over every bloom pair and pattern the count is 0 or 12.
  - **Counterexample 2.** Authored level 5 and its rotated, gauged and negated copy: different fingerprints, equal
    geometry keys, 1 solution at 10 turns each.
  - **Counterexample 3.** 11 solutions; after `repair` aims flower 8 (bloom 0) still 11; then `repair` returns nil and
    the shared loop rejects `ambiguous`.
  - **Twin oracle.** `isTwinFree` agrees with `CurriculumIdeas.firstTwin` over every setting on 50 seeded drafts.
  - **Images.** For 3 fixed levels (square, 4 × 5, 5 × 6), every image keeps the solution count and fewest turns.
  - **Geometry key.** Equal under each board map, a transposed copy of a rectangle, a lamp gauge, a one-pane flower
    gauge, negation and for levels differing only in id, budget or start; different for a moved lamp, a moved pin and a
    changed unmarked excess.
  - **Repair probe.** A target whose first one-turn neighbour solves uses the next one; no certificate →
    `uncertified`.
  - Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-017 [US3] Write `SG/Core/SpectrumGardenCompiler.swift`, part 2 (agent C), per research D3 and D4:
  `repair` (aim the first unaimed unmarked flower whose competitor mix differs), `repaired` through
  `CurriculumRepair.repaired` (8 rounds; competitor through `CurriculumDraw.competitor` over the certificate's
  solution entries as hue indices; the probe of D3), `excess`, the images (board maps of `grid.symmetries`, on a
  rectangle the 4 maps of `transposedImage(of:under:)`, each with ± excess; at most 16), `geometryKey` through
  `CanonicalJSON.leastFingerprint`. No second copy of any shared step. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-018 [P] [US3] Write tests in `SG/CoreTests/SpectrumGardenCurriculumTests.swift`, uniqueness part
  (agent D): all 100 certificates re-check to 1 with `SpectrumGardenReplay.verifyCertificate`; every solve `solved`
  with a contrast and moves in its band's range (generated) or 1 … 56 (authored); brute force with `physicalJudge` and
  `PuzzleValidator.certify` agree with count 1 on every level of bands 1 … 4 and on the first 4 levels of band 5;
  0 duplicate fingerprints and keys; a rotated, a mirrored, a lamp-gauged, a flower-gauged and a negated copy of a
  catalog level are each refused `duplicate` (SC-R03G1303-002, 003). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0

## Phase 6: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1303-019 [P] [US4] Write `SG/Core/SpectrumGardenCurriculum+Authored.swift` (agent E): the internal static
  `GardenCurriculumManifest.standardAuthored`, the 10 recipes of `g1303/report.md` §7 in band order with ideas
  `bloom`, `wrap`, `shared`, `stray`, `pane`, `pinned`, `triple`, `hub`, `aimed`, `crowd` (research D6); level 9 with
  its pre-repair bloom for flower 7 (spec clarify Q5); each with slack 0 … 10 and an English note of 1 … 80 characters
  with no e-mail- or identifier-shaped text. Evidence: the authored check accepts all 10 with the model's turns.
  Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-020 [P] [US4] Write tests in `SG/CoreTests/SpectrumGardenCurriculumTests.swift`, teaching part
  (agent D): the first 2 entries of each band are the authored recipes in order with idea and note; no entry uses an
  idea introduced in a later band; level 9's construction used exactly 1 repair round and the others none; generated
  move counts non-decreasing within each band; medians of the 18 generated levels strictly rising (SC-R03G1303-005,
  006). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-021 [US4] Write `SG/Core/SpectrumGardenCompiler.swift`, part 3 (agent C): `ideas(_:witness:
  repaired:)` per the spec's use rules, `introduction(of:)`, the idea gate through `CurriculumIdeas.isTaught`
  (`untaught`), `checkAuthored` (moves 1 … 56, own slack, the repair loop with 1 round for `aimed` and 0 otherwise, its
  band's ideas, the seen check; a failure throws `.recipe(index:reason:)`). Unit test in the compiler file: `ideas` for
  one level per idea. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0

## Phase 7: User Story 5 — refusals and reports (P2)

- [X] T-R03G1303-022 [P] [US5] Write tests in `SG/CoreTests/SpectrumGardenCurriculumTests.swift`, refusal part (agent
  D); every refusal carries `r3-g13.curriculum` (SC-R03G1303-007): manifest refusals in check order (not a slug;
  4 shapes; 9 recipes; attempts 10,001; moves 0 … 3; slack 11; turnable 0 … 6; a recipe the level refuses with its
  reason code, for example an isolated lamp → `r3-g13.isolated`; a target that does not solve; start = target; an
  unmarked bloom equal to its target mix; missing idea; note of 81 characters), each naming the first bad value;
  exhaustion with attempts 1 throws `.exhausted(band:level:rejections:)` and returns no partial catalog; decode
  refusals (schema 2, tampered digest, noncanonical level, bad turn row, bad reason text, wrong world, tier or
  moveCount). Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-023 [US5] Write `SG/Core/SpectrumGardenCurriculum.swift`, part 3 (agent D): the manifest
  initializer's checks in the contract's order through `CurriculumText.isSlug`, `CurriculumManifestCheck.validate` and
  `CurriculumText.isWithin`; recipe checks with id "sg-key" and budget 60. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0
- [X] T-R03G1303-024 [P] [US5] Write tests in `SG/CoreTests/SpectrumGardenCompilerTests.swift`, report part (agent
  C): a failing authored recipe throws `.recipe(index:reason:)`; a geometry key repeated across bands of the small
  manifest throws `.exhausted` with `["duplicate": 1]`. Check: `--name host-core`. — Verified 2026-12-25: host-core and host-core-r2 exit 0 (145 tests, 10 suites; compiler 15, curriculum 26); documented-api-core exit 0

## Phase 8: Integration — install, full compile, tuning, resource and pins

- [X] T-R03G1303-025 (lead) Install the drafts of agents C, D and E; scan them for e-mail- or UUID-shaped literals and
  absolute paths; `swift test --package-path R3 --filter SpectrumGardenCompilerTests` until green; run the probe
  (`--name probe`) and record its lines in research §Tuning. Check: `--name documented-api-core`. — Verified 2026-12-25: drafts C, D, E installed and scanned; probe and documented-api-core exit 0
- [X] T-R03G1303-026 (lead) Full compile; where a band is exhausted, a test class exceeds 30 s or the medians do not
  rise, tune only attempt limits (never above 10,000) or authored recipes, or narrow a band (never the checks, never
  wider), recording each change in research §Tuning and the spec table. Then the type-check scan of the new test files
  with `-warn-long-expression-type-checking=100`; result in research §Tuning. — Verified 2026-12-25: full compile 0.58 s, no tuning needed; type-check scan clean (research Tuning)
- [X] T-R03G1303-027 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the
  digest, record the byte count in research §Tuning (under 1 MB), then `--name host-core` and `--name host-core-r2`.
  Commit the resource with T-002/003. — Verified 2026-12-25: resource 67,083 B, digest pinned after the writing run and two agreeing host runs; host-core and host-core-r2 exit 0

## Phase 9: Platforms

- [X] T-R03G1303-028 Run `--name core-27` and `--name core-26` (`SpectrumGardenCoreTests`; the loaded digest equals
  the pin) and `--name math-27`, `--name math-26` (`VisualCoreMathTests` with the two new test classes)
  (SC-R03G1303-004, 008); iOS 27 and 26 in parallel; each under 540 s. — Verified 2026-12-25: core-27 and core-26 exit 0 (145 tests each, pinned digest loaded); math-27 and math-26 exit 0 (487 tests incl. the two new classes)

## Phase 10: CI

- [X] T-R03G1303-029 (lead) `--name ci-mirror-c` (group c already names `SpectrumGarden`; no workflow change; split
  into `-a`/`-b` by whole classes if it nears 540 s) and `--name baseline-host`. — Verified 2026-12-25: ci-mirror-c exit 0 (424 s); baseline-host exit 0
- [ ] T-R03G1303-030 (lead) After pushing the resource commit, read its `ci` run with `gh run list` (never watching a
  queued run); record the outcome in research §Tuning; a failure is fixed before the gate is recorded.

## Phase 11: Reference regression

- [X] T-R03G1303-031 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-25: reference-1 and reference-2 exit 0

## Phase 12: Documents

- [X] T-R03G1303-032 (lead) `docs/automatedtesting.md` (the two lifts, the garden probe, the resource and its
  `VC_WRITE_CURRICULUM` rewrite) and README (R03-G13 row: R03-G13-03 pass and the lifts; the ExperiencesRound03 row;
  the date). Then `--name script-tests` in its three parts, alone. — Verified 2026-12-25: testing doc and README row written (055d89a25); script-tests-a/b/c exit 0 (557, 508, 352 tests)
- [X] T-R03G1303-033 (lead) Reconcile the text with the installed code: contracts (every public declaration, internal
  statics as built), research D2/D3/D4 (every rejection path as built), the spec's band table (any narrowing),
  data-model.md; then `--name docs`. — Verified 2026-12-25: contracts, research D2 and Tuning reconciled with the code (055d89a25); docs exit 0

## Phase 13: Close

- [ ] T-R03G1303-034 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then the catalog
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
- `core-27`/`core-26` and `math-27`/`math-26` in parallel pairs; the reference chunks and script tests alone.

## Implementation strategy

MVP: US1 (a compiled catalog of 100 levels whose witnesses replay) once T-010, T-012 and T-019 pass `host-core`;
US3's proofs ride on the same compile; then the stored resource and pins (US2), teaching and refusals (US4, US5),
platforms, CI, reference, documents and the close. The lifts of US5 are foundational because the compiler calls them.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1303-001 | 009, 010, 011, 012, 026 |
| FR-R03G1303-002 | 014, 015, 027 |
| FR-R03G1303-003 | 012, 013, 025, 026 |
| FR-R03G1303-004 | 009, 010, 016, 017 |
| FR-R03G1303-005 | 009, 010, 018 |
| FR-R03G1303-006 | 016, 017, 018 |
| FR-R03G1303-007 | 016, 017, 018 |
| FR-R03G1303-008 | 019, 020, 021 |
| FR-R03G1303-009 | 022, 023, 026 |
| FR-R03G1303-010 | 014, 015, 027 |
| FR-R03G1303-011 | 011 |
| FR-R03G1303-012 | 004 … 008, 022, 023 |
| SC-R03G1303-001 … 008 | 011; 016, 018; 018; 014, 027, 028; 020; 020, 026; 022; 008, 028–031 |

## Analyze amendments (2026-12-25)

Report checked against the committed `CurriculumText` (`catalogDigest`, `levelID`, `isWithin`, `resourceData`),
`LevelVarietyPlanner.planCurriculum`, `ProductRefutation.solutions`, `CurriculumRepair`, `CurriculumProbe`,
`CurriculumDraw`, `GridSymmetry` and the Spectrum Garden level, light, solver, replay and play; 0 critical, 0 high,
0 medium, 4 low; coverage 100 %.

- I1 (low): T-R03G1303-011 now plays the replay actions as listed; they end in their own `commit(tick:)`.
- U1 (stale assumption, verify at T-R03G1303-016): `solve(level, start: target)` returns `trivial` with the full
  witness, certificate included (`outcome.bestCost == 0`), which the repair probe of research D3 relies on.
- U2 (stale assumption, verify at T-R03G1303-017): the certificate's solution entries are hue values (domain index =
  hue, sizes 12, R03-G13-02), so the competitor converts to a `GardenSetting` without a domain table.
- C1 (low): the archived prompt's unique mechanic and shader signature are owned by R03-G13-01 (rules) and
  R03-G13-04/05 (GLSL); this feature has no shader. No artifact change.
