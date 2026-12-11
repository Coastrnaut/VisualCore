# Tasks: R03-G08-03 — Phase Prism: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G08-03 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, `PhasePrismProbeTests.swift`, the generated resource, tuning of
    `PrismCurriculumManifest.standard`'s attempt limits after the first compile, the API baseline, the package
    manifests, the READMEs, the documents, every run, pin, tick and commit.
  - Agent A drafts `CurriculumAcceptance.swift` and `CurriculumAcceptanceTests.swift`.
  - Agent B drafts `PhasePrismCompiler.swift` and `PhasePrismCompilerTests.swift`.
  - Agent C drafts `PhasePrismCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding, digest,
    load) and `PhasePrismCurriculumTests.swift`, against the compiler contract.
  - Agent D drafts the verdict adoption in the Color Alchemy Spires, Harmonic Archipelago and Prism Symphony
    compilers; agent E in the Gradient Locksmith and Bessel Fountain compilers.
  - Every agent drafts in a scratchpad copy and never builds or commits.
- **Fixtures:** recipes in code; the standard seed; a small test-only manifest for refusals and exhaustion; the three
  spec counterexamples as fixed crystals. Every random draw comes from `SeededRandom` with a derived seed. No
  placeholder levels. Pins follow the "RECORD" rule.
- **Paths:** `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`; `SimTests` is
  `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `Core` is `Packages/ExperiencesRound03/PhasePrism/Core`;
  `Tests` is `Packages/ExperiencesRound03/PhasePrism/CoreTests`; `R3` is `Packages/ExperiencesRound03`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI).
- **Device and owner items:** none ([device] and [owner] tags are not used; no device assertion exists for this pure
  logic feature).

## Phase 1: Setup

- [X] T-R03G0803-001 Baseline: VisualCore, `docs/api` and the R03-G08-01/02 Phase Prism sources are unchanged since
  R03-G08-02's record (`git diff --exit-code --stat 291a63aba` over `Packages/VisualCore/Sources`, `docs/api` and
  `Core`); record it as `--name baseline`. Re-read research §0. — Verified 2026-12-10: run-check baseline exit 0 (no change since 291a63aba)

## Phase 2: Foundational — the shared acceptance verdict and its adoptions (US5, blocks the compiler)

- [X] T-R03G0803-002 [P] [US5] Write tests first in `SimTests/CurriculumAcceptanceTests.swift` (agent A): a passing
  summary gives nil and calls `replays` once; each kind other than `solved` gives its reason and never calls
  `replays`; each later check (`certified` false, not unique, `targetMatches` false, moves below and above the range,
  moves + slack one above the largest budget, no contrast, a failing replay) gives its reason, and each takes
  precedence over every later one (two failures at once give the earlier); `certified: nil` and `targetMatches: nil`
  skip their checks; the boundaries (moves at both range ends, moves + slack equal to the largest budget) pass; the
  same inputs give the same answer twice. — Verified 2026-12-10: 12 tests in CurriculumAcceptanceTests; run-check host-sim exit 0
- [X] T-R03G0803-003 [US5] Write `Sim/CurriculumAcceptance.swift` (agent A) exactly per the contract and research D1,
  with `///` docs (range, cost, determinism); no existing declaration changes. Evidence: `--name host-sim` (`--filter
  CurriculumAcceptanceTests`). — Verified 2026-12-10: agent A draft installed; run-check host-sim exit 0
- [X] T-R03G0803-004 (lead) API baseline (`python3 scripts/check_public_api.py --update`, then `--name api`; only
  `CurriculumAcceptance`, `CurriculumSolveSummary` and `CurriculumSolveKind` are new); the VisualCore README table row
  and paragraph; `check_documented_api.py --sources` on `Sim` (`--name documented-api-sim`). — Verified 2026-12-10: run-checks api and documented-api-sim exit 0; VisualCore README row and paragraph
- [X] T-R03G0803-005 [P] [US5] (agent D) Adoptions in `R3/ColorAlchemySpires/Core/ColorAlchemySpiresCompiler.swift`,
  `R3/HarmonicArchipelago/Core/HarmonicArchipelagoCompiler.swift` and
  `R3/PrismSymphony/Core/PrismSymphonyCompiler.swift`: inside `accept`, the chain after the solver's result becomes
  one `CurriculumAcceptance.verdict` call (`targetMatches: nil`), its `replays` closure the existing rebudget-and-verify
  expression; the pre-solve checks unchanged. Public API, resources, rejection totals and pins unchanged. — Verified 2026-12-10: agent D drafts installed (solver error stays undecided in these games); run-check host-adopt exit 0
- [X] T-R03G0803-006 [P] [US5] (agent E) The same adoption, with every check, in
  `R3/GradientLocksmith/Core/GradientLocksmithCompiler.swift` and `R3/BesselFountain/Core/BesselFountainCompiler.swift`. — Verified 2026-12-10: agent E drafts installed; run-check host-adopt exit 0
- [X] T-R03G0803-007 (lead) Install T-005 and T-006; `check_package_manifest.py --experience <id> --write` for
  r03-g05.color-alchemy-spires, r03-g04.harmonic-archipelago, r03-g03.prism-symphony, r03-g06.gradient-locksmith and
  r03-g07.bessel-fountain. Evidence: `--name host-adopt` (`--filter "ColorAlchemySpiresCoreTests|
  HarmonicArchipelagoCoreTests|PrismSymphonyCoreTests|GradientLocksmithCoreTests|BesselFountainCoreTests"`; the
  per-band byte-equality and pinned digest tests pass unchanged) and `--name manifest-<game>` for the five games. — Verified 2026-12-10: run-checks host-adopt (5 games' core suites, byte equality and pins unchanged) and manifest-<game> x5 exit 0
- [X] T-R03G0803-008 (lead) `R3/Package.swift`: `PhasePrismCore` gains `resources:
  [.copy("Resources/PhasePrismCurriculum.json")]`. Until the first compile the file holds `{}` in the working tree
  only; this task is committed and ticked together with T-R03G0803-015, which replaces the file. — Verified 2026-12-10: Package.swift resources entry for PhasePrismCore; committed with the resource

## Phase 3: User Stories 1 and 3 — a complete catalog of unique, fair crystals (P1) 🎯

- [X] T-R03G0803-009 [P] [US1] [US3] Write tests first in `Tests/PhasePrismCompilerTests.swift` (agent B):
  - **Construction.** For at least 6 fixed recipes (bands 1 … 5, a fixed chamber, a harmonic dial, two packets, a
    trap, an odd arm), `level(from:id:budget:)` gives the recipe's lanes, layers, chambers with start phases, packets
    with start harmonics, beads and traps exactly.
  - **Generation.** For each of the 5 standard shapes, 20 seeded `generate` draws give recipes inside the shape
    (lanes, layers, packet, dial and list-size, adjustable, fixed, bead and trap counts, arms within `maxArm`), with no
    stacked adjustable chambers, every adjustable chamber receiving light at the target, no adjustable chamber below
    the deepest bead or trap, every harmonic dial reached by a fixed odd-arm chamber, beads full and traps dark at the
    target, a target that is a board the judgement solves, and a start whose `dialSteps` lies in the shape's moves;
    the same seed gives the same recipe.
  - **Repair.** A fixed recipe with two solving settings becomes unique after one round that adds a bead, another
    after one that adds a trap; spec counterexample 1 (two adjustable chambers stacked on one lane pair) gives `nil`
    and is rejected `ambiguous`; spec counterexample 2 (a dark dial) has 4 times the solutions of the crystal without
    it.
  - **Acceptance.** Fixed levels give each reason: `targetFails`, `trivial`, `ambiguous`, `outOfBand` (a band-4 start
    one turn from the target), `overBudget`, and an accepted one whose certificate re-checks to 1; on accepted levels
    of at most 4,096 settings an in-test brute force with the public judgement agrees.
  - **Geometry key and ideas.** The key is equal for two levels differing only in id and budget, for a level with its
    chambers, packets or traps listed in another order, and for its lane mirror (spec counterexample 3), and differs
    when a bead moves; `ideas(_:witness:)` follows the contract's idea-use rules for one level per idea. — Verified 2026-12-10: 21 test functions in PhasePrismCompilerTests; run-checks host-core and host-core-r2 exit 0
- [X] T-R03G0803-010 [US1] [US3] Write `Core/PhasePrismCompiler.swift` (agent B) per the contract and research D2,
  D3, D4, D8: rejection keys exactly `noCandidate`, `invalidLevel`, `targetFails`, `trivial`, `unsolvable`,
  `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`,
  `untaught`; acceptance through `CurriculumAcceptance.verdict`; bands through `CurriculumBandAssembly.assemble`; ids
  through `CurriculumText.levelID(prefix: "pp", index:)`; `compileBand` uses global level indices so `compile` equals
  its 5 bands; a geometry key repeated across bands throws `exhausted` with `["duplicate": 1]`. Evidence: `--name
  host-core`; `--name documented-api-core` over `Core`. — Verified 2026-12-10: agent B draft installed; run-checks host-core, host-core-r2 and documented-api-core exit 0
- [X] T-R03G0803-011 (lead) Probe on the Swift code: `Tests/PhasePrismProbeTests.swift` draws 30 candidates per
  standard shape with `generate`, repairs and accepts them, and prints `PROBE <band> …` lines with attempts, accepted,
  rejections by reason, median and largest work, largest certificate, largest space and the move median (no
  wall-clock assertion; it expects each shape to accept at least one candidate). Evidence: `--name probe`
  (`--filter PhasePrismProbeTests`); the figures go to research §Tuning beside the model's (research D6). — Verified 2026-12-10: PhasePrismProbeTests; run-check probe exit 0; figures in research Tuning

## Phase 4: User Stories 2, 4 and 5 — the same catalog everywhere, teaching order, refusals (P1, P2)

- [X] T-R03G0803-012 [P] [US2] [US4] [US5] Write tests first in `Tests/PhasePrismCurriculumTests.swift` (agent C),
  compiling each band of the standard manifest once per process (a shared static per band) and printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion):
  - **Catalog (SC-R03G0803-001, 003).** 100 entries, 20 per band in band order, ids `pp-001` … `pp-100`; every witness
    verifies with `PhasePrismReplay.verify`, and its `PhasePrismReplay.actions(for:)` played through `PhasePrismPlay`
    solve the crystal with moveCount ≤ budget; 0 duplicate fingerprints and geometry keys.
  - **Uniqueness (SC-R03G0803-002).** On all 100 loaded levels the solver's certificate re-checks to 1 with
    `PhasePrismReplay.verifyCertificate`; on the levels of at most 4,096 settings an in-test brute force with the
    public judgement and `PuzzleValidator.certify` agree.
  - **Digest and resource (SC-R03G0803-004).** The digest equals a pinned constant ("RECORD" until two host runs agree,
    printing `PROBE curriculum-digest <value>`); per band (5 test cases) the fresh band's entries encode equal to the
    resource's; when `VC_WRITE_CURRICULUM` is set, the test writes the fresh full catalog instead of comparing; the
    stored rejection totals equal the sum of the fresh per-band counts; a changed seed changes a generated level and
    not the authored ones.
  - **Teaching (SC-R03G0803-005).** The first 2 entries of each band are the authored recipes in order with their idea
    and note ("note 1 … 80 characters"); no entry uses an idea before its introduction (contract).
  - **Progression (SC-R03G0803-006).** Generated move counts non-decreasing within each band; the medians of the 18
    generated levels strictly rising from band 1 to band 5.
  - **Variety (FR-R03G0803-011).** Every entry's palette and variety equal `LevelVarietyPlanner.planCurriculum` for the
    standard seed.
  - **Refusals (SC-R03G0803-007).** At least 6 with `r3-g08.curriculum`: shape ranges, failing authored recipes, an id
    that is not a slug, a note of 81 characters, a decoded schema 2, a tampered digest; one test manifest whose band
    has 1 attempt fails with `.exhausted` naming the band and rejection counts. Seeds 0 and `UInt64.max` are accepted. — Verified 2026-12-10: 27 test functions (27 tests) in PhasePrismCurriculumTests; run-checks host-core and host-core-r2 exit 0
- [X] T-R03G0803-013 [US2] [US4] [US5] Write `Core/PhasePrismCurriculum.swift` (agent C): the types of the data model
  ("5 shapes, 10 recipes, slug id", "note 1 … 80 characters", "attempts 1 … 10,000; moves within 1 … 32; slack
  0 … 10"), `PrismCurriculumManifest.standard` (id `phase-prism`, a fixed 64-bit seed, the spec band table, 10
  authored recipes per the spec's Ideas and research D7), JSON per research D5 through `CurriculumDocument` with
  `CanonicalJSON.encoder`, the digest of clarification 4 through `CurriculumText.catalogDigest`, `decode` with schema
  and digest checks and `PhasePrismLevel.decode` per level, `load()` through `CurriculumText.resourceData(bundle:
  .module, name:)`; manifest checks through the shared `CurriculumManifestCheck`. — Verified 2026-12-10: agent C draft installed (10 authored recipes, each 1 solution); run-check host-core exit 0

## Phase 5: Tuning, resource, pins

- [X] T-R03G0803-014 (lead) Run the full compile; where a band is exhausted, a test class exceeds 30 s or the medians do
  not rise, tune only the standard manifest's attempt limits or authored recipes, or narrow a band by the order of
  clarification 2 (never the checks), recording each change in research.md §Tuning and the spec table. Evidence: the
  rejection totals and `PROBE curriculum-compile-seconds`. — Verified 2026-12-10: no tuning needed: all bands filled, 461 rejections, medians 1/3/4/4.5/6; research Tuning
- [X] T-R03G0803-015 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the digest,
  and run `--name host-core-r2` (all pass, byte equality holds). — Verified 2026-12-10: resource written with VC_WRITE_CURRICULUM, digest equal in two host runs and pinned; run-check host-core-r2 exit 0

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0803-016 Run `--name core-27` and `--name core-26` (Phase Prism core on iOS 27.2 and 26.5; the loaded
  digest equals the pin) and `--name sim-27` and `--name sim-26` (VisualCoreSimulationTests) (SC-R03G0803-004, 008). — Verified 2026-12-10: run-checks core-27, core-26 (149 tests, digest equal to the pin) and sim-27, sim-26 (622 tests) exit 0
- [X] T-R03G0803-017 (lead) Run the CI host commands locally: `--name ci-mirror-a` and `--name ci-mirror-b` (the two
  round-three halves, `--filter 'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'` and
  `'HarmonicHelix|PrismSymphony|RippleClockwork|PhasePrism'`) and `--name baseline-host -- swift test --package-path
  Packages/VisualCore`; the slow type-check scan of the new test files. — Verified 2026-12-10: run-checks ci-mirror-a, ci-mirror-b and baseline-host exit 0; type-check scan at 100 ms of the new files: no expression over the limit, one test body at 119 ms (annotated literals)
- [X] T-R03G0803-018 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-10: run-checks reference-1 and reference-2 exit 0
- [X] T-R03G0803-019 Docs: `docs/automatedtesting.md` (the shared verdict, the probe, the Phase Prism curriculum
  resource) and the README R03-G08 row; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-10: docs/automatedtesting.md and README R03-G08 row; run-check docs exit 0
- [X] T-R03G0803-020 Run the script tests on their own: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-10: run-check script-tests exit 0, run alone
- [X] T-R03G0803-021 (lead) After pushing a commit that holds the resource, read its `ci` run with `gh run list` (never
  watching a queued run); record the outcome, or the run's state if it has not finished, in research.md §Tuning
  (SC-R03G0803-008). — Verified 2026-12-10: pushed 0e1db6c9e; ci run 48695308445 queued at record; previous run's test jobs green, app-build cancelled at its time limit; research Tuning
- [X] T-R03G0803-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then the catalog check
  (`--name catalog`), seal and record. — Verified 2026-12-10: converge round 1 appended T-023..026 (done), round 2 converged; run-check catalog exit 0

## Dependencies

- T-001 → T-009 … T-013 (agents B and C draft against the settled table of research D6).
- T-002 → T-003 → T-004 → T-007; T-005 and T-006 draft against the contract in parallel with T-002/003 and are
  installed by T-007 after T-003; T-003 → T-010 (the compiler uses the shared verdict).
- T-010 → T-011 (the probe calls the compiler); T-010 and T-013 → T-008 → T-014 → T-015 → T-016 … T-022.

## Parallel execution

- Agents A, B, C, D and E draft T-002/003, T-009/010, T-012/013, T-005 and T-006 at the same time in scratchpad
  copies (disjoint files); the lead runs T-001 meanwhile and installs A, then D and E, then B with C.

## Implementation strategy

MVP: US1 and US3 (a compiled, proven catalog) once T-010 and T-013 pass `host-core`; then the stored resource and pins
(US2), the teaching and refusal checks (US4, US5) and the close.

## Phase 7: Convergence

- [X] T-R03G0803-023 Remove the duplicate band compile in `Tests/PhasePrismCurriculumTests.swift`
  `bandEqualsFreshCompile`: `compileBand` is `compileDetailed(…).entries`, so compare the plain call with the shared
  compile only for bands 1–4 (band 5 costs 16 s twice); then measure the suite alone below 30 s and record it in
  research §Tuning. Evidence: `--name host-core-r3`, per plan/research D9 (partial). — Verified 2026-12-10: duplicate band-5 compile removed; suite 13.5 s alone; run-check host-core-r3 exit 0 (149 tests)
- [X] T-R03G0803-024 Correct contract §Adoptions and research D1 to the code: four adopters (Color Alchemy Spires,
  Harmonic Archipelago, Prism Symphony, Gradient Locksmith) map a thrown solver error to `undecided`, Bessel Fountain
  and Phase Prism to `invalidLevel`, all unchanged; per contract §Adoptions (contradicts). — Verified 2026-12-10: contract Adoptions and research D1 corrected; run-check docs-r2 exit 0
- [X] T-R03G0803-025 Correct spec clarification 2 and edge cases and research D2 to the generator: a packet with no
  full facet, or fewer beads than the shape's minimum, redraws the crystal (at most 64 draws, then `noCandidate`);
  per spec clarification 2 (contradicts). — Verified 2026-12-10: spec clarification 2, edge case and research D2 corrected; run-check docs-r2 exit 0
- [X] T-R03G0803-026 Record the public additions `PrismRecipe.start`, `PrismCurriculumManifest.bandCount`,
  `maxNoteLength` and `maxIDLength` in contract §PhasePrismCurriculum.swift; per contract (unrequested). — Verified 2026-12-10: contract lists the four public additions; run-check docs-r2 exit 0
