# Tasks: R03-G07-03 — Bessel Fountain: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G07-03 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, `BesselFountainProbeTests.swift`, the generated resource, tuning of
    `FountainCurriculumManifest.standard`'s attempt limits after the first compile, the API baseline, the package
    manifests, the READMEs, the documents, every run, pin, tick and commit.
  - Agent A drafts `CurriculumBandAssembly.swift` and `CurriculumBandAssemblyTests.swift`.
  - Agent B drafts `BesselFountainCompiler.swift` and `BesselFountainCompilerTests.swift`.
  - Agent C drafts `BesselFountainCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding, digest,
    load) and `BesselFountainCurriculumTests.swift`, against the compiler contract.
  - Agent D drafts the assembly adoption in the Gradient Locksmith, Color Alchemy Spires and Harmonic Archipelago
    compilers; agent E in the Prism Symphony and Ripple Clockwork compilers and Ripple Clockwork's
    `CurriculumFillFailure` conformance in its curriculum file.
  - Every agent drafts in a scratchpad copy and never builds or commits.
- **Fixtures:** recipes in code; the standard seed; a small test-only manifest for refusals and exhaustion. Every
  random draw comes from `SeededRandom` with a derived seed. No placeholder levels. Pins follow the "RECORD" rule.
- **Paths:** `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`; `SimTests` is
  `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `Core` is `Packages/ExperiencesRound03/BesselFountain/Core`;
  `Tests` is `Packages/ExperiencesRound03/BesselFountain/CoreTests`; `R3` is `Packages/ExperiencesRound03`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI).
- **Device and owner items:** none ([device] and [owner] tags are not used; no device assertion exists for this pure
  logic feature).

## Phase 1: Setup

- [X] T-R03G0703-001 Baseline: VisualCore, `docs/api` and the R03-G07-01/02 Bessel Fountain sources are unchanged since
  R03-G07-02's record (`git diff --exit-code --stat 384a333db` over `Packages/VisualCore/Sources`, `docs/api` and
  `Core`); record it as `--name baseline`. Re-read research §0. — Verified 2026-12-06: 2026-12-06, run-check baseline exit 0
- [X] T-R03G0703-002 (lead) Probe (research D6): `Tests/BesselFountainProbeTests.swift` (written in planning) draws 60
  rough basins per band shape and prints `PROBE <band> …` lines with work, certificate size, raising count, twins and
  steps (no wall-clock assertion; it expects only that each shape draws a basin). Evidence: `--name probe` and
  `probe-r2` (`--filter BesselFountainProbeTests`, run at planning); the figures agree with research D6. — Verified 2026-12-06: 2026-12-06, run-checks probe and probe-r2 exit 0; figures in research D6

## Phase 2: Foundational — the shared band assembly and its adoptions (US5, blocks the compiler)

- [X] T-R03G0703-003 [P] [US5] Write tests first in `SimTests/CurriculumBandAssemblyTests.swift` (agent A), with a
  test error type conforming to `CurriculumFillFailure` and a fixed seed: a band of 4 values with 2 authored gives the
  authored values first in index order (`check` called with global indices band · 2 + 0 and + 1), then the generated
  values in the filler's order; the `seen` set the candidate closure sees holds the keys `check` inserted; a band index
  of −1 or `shapeCount` → `.shape(band:reason: "band")` before any `check`; an authored count below (band + 1) · 2 →
  `.manifest("authored")` before any `check`; a throwing `check` propagates its own error and stops; a candidate that
  always rejects → `.exhausted` with the band, the first generated level's global index and its counts; the same
  inputs give the same values and rejections twice. — Verified 2026-12-06: 2026-12-06, 8 tests in CurriculumBandAssemblyTests, run-check host-sim exit 0
- [X] T-R03G0703-004 [US5] Write `Sim/CurriculumBandAssembly.swift` (agent A) exactly per the contract and research D1,
  with `///` docs (range, cost, determinism); no existing declaration changes. Evidence: `--name host-sim` (`--filter
  CurriculumBandAssemblyTests`). — Verified 2026-12-06: 2026-12-06, run-check host-sim exit 0
- [X] T-R03G0703-005 (lead) API baseline (`python3 scripts/check_public_api.py --update`, then `--name api`; only
  `CurriculumBandAssembly` and `CurriculumBandAssembled` are new); the VisualCore README table row and paragraph;
  `check_documented_api.py --sources` on `Sim` (`--name documented-api-sim`). — Verified 2026-12-06: 2026-12-06, run-checks api and documented-api-sim exit 0; VisualCore README row and paragraph
- [X] T-R03G0703-006 [P] [US5] (agent D) Adoptions in `R3/GradientLocksmith/Core/GradientLocksmithCompiler.swift`,
  `R3/ColorAlchemySpires/Core/ColorAlchemySpiresCompiler.swift` and
  `R3/HarmonicArchipelago/Core/HarmonicArchipelagoCompiler.swift`: `compileDetailed`'s band check, authored check,
  authored loop and filler call become one `CurriculumBandAssembly.assemble(…, as: <Error>.self, check:,
  candidate:)` call; `checkAuthored`, the candidate closure and `finalEntries` unchanged. Public API, resources,
  rejection totals and pins unchanged. — Verified 2026-12-06: 2026-12-06, agent D drafts installed; run-check host-adopt exit 0
- [X] T-R03G0703-007 [P] [US5] (agent E) The same adoption in `R3/PrismSymphony/Core/PrismSymphonyCompiler.swift` and
  `R3/RippleClockwork/Core/RippleClockworkCompiler.swift` (Ripple's hand-written error mapping goes away), and
  `extension ClockCurriculumError: CurriculumFillFailure {}` replacing its `CurriculumManifestFailure` conformance in
  `R3/RippleClockwork/Core/RippleClockworkCurriculum.swift`. — Verified 2026-12-06: 2026-12-06, agent E drafts installed; run-check host-adopt exit 0
- [X] T-R03G0703-008 (lead) Install T-006 and T-007; `check_package_manifest.py --experience <id> --write` for
  r03-g06.gradient-locksmith, r03-g05.color-alchemy-spires, r03-g04.harmonic-archipelago, r03-g03.prism-symphony and
  r03-g02.ripple-clockwork. Evidence: `--name host-adopt` (`--filter "GradientLocksmithCoreTests|
  ColorAlchemySpiresCoreTests|HarmonicArchipelagoCoreTests|PrismSymphonyCoreTests|RippleClockworkCoreTests"`; the
  per-band byte-equality and pinned digest tests pass unchanged) and `--name manifest-<game>` for the five games. — Verified 2026-12-06: 2026-12-06, run-checks host-adopt (5 games' core suites, byte equality and pins unchanged) and manifest-<game> x5 exit 0
- [X] T-R03G0703-009 (lead) `R3/Package.swift`: `BesselFountainCore` gains `resources:
  [.copy("Resources/BesselFountainCurriculum.json")]`. Until the first compile the file holds `{}` in the working tree
  only; this task is committed and ticked together with T-R03G0703-015, which replaces the file. — Verified 2026-12-06: 2026-12-06, Package.swift resources entry for BesselFountainCore; committed with the resource

## Phase 3: User Stories 1 and 3 — a complete catalog of unique, fair basins (P1) 🎯

- [X] T-R03G0703-010 [P] [US1] [US3] Write tests first in `Tests/BesselFountainCompilerTests.swift` (agent B):
  - **Construction.** For at least 6 fixed recipes (bands 1 … 5, a full slot, a fixed slot, a binding pump, a trough,
    a lid), `level(from:id:budget:)` gives the recipe's rings, limit, pump, kinds, modes, start terms, crowns and lids
    exactly.
  - **Generation.** For each of the 5 standard shapes, 20 seeded `generate` draws give recipes inside the shape
    (rings, slot, adjustable, full, fixed and mode counts, limit, crowns, half-widths in steps of 32, lids), with
    pairwise disjoint adjustable mode lists, nonzero full and fixed target levels, every crown window containing the
    target height on a ring in 0 … R − 1 (h > 0 in bands 1–3), every lid above the target, the pump rule of the band
    (equal to the free sum in bands 1–3, below it and at least the target's Σ |level| in bands 4–5), a target that is
    a board and that the judgement raises, and a start whose `stepCount` lies in the shape's moves; the same seed
    gives the same recipe.
  - **Repair.** A fixed band-2 recipe with one crown that two settings pass becomes unique after repairs with the new
    crown on the first ring where the competitor differs; spec counterexample 1 (two amplitude slots of mode 2 at
    +1 and −1) gives `nil` and is rejected `ambiguous`.
  - **Acceptance.** Fixed levels give each reason: `targetFails`, `trivial`, `ambiguous`, `outOfBand` (a band-4 start
    one step from the target, spec counterexample 3), `overBudget`, and an accepted one whose certificate re-checks to
    1; on accepted levels of at most 4,096 settings an in-test brute force with the public judgement agrees.
  - **Geometry key and ideas.** The key is equal for two levels differing only in id and budget, and for a level and
    its twin with two slots exchanged (spec counterexample 2), and differs when a crown window moves;
    `ideas(_:witness:)` follows the contract's idea-use rules for one level per idea. — Verified 2026-12-06: 2026-12-06, 16 tests in BesselFountainCompilerTests; run-checks host-core and host-core-r2 exit 0
- [X] T-R03G0703-011 [US1] [US3] Write `Core/BesselFountainCompiler.swift` (agent B) per the contract and research D2,
  D3, D8: rejection keys exactly `noCandidate`, `invalidLevel`, `targetFails`, `trivial`, `unsolvable`, `undecided`,
  `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`, `untaught`; bands
  through `CurriculumBandAssembly.assemble`; ids through `CurriculumText.levelID(prefix: "bf", index:)`;
  `compileBand` uses global level indices so `compile` equals its 5 bands; a geometry key repeated across bands throws
  `exhausted` with `["duplicate": 1]`. Evidence: `--name host-core`; `--name documented-api-core` over `Core`. — Verified 2026-12-06: 2026-12-06, agent B draft installed; run-checks host-core, host-core-r2 and documented-api-core exit 0

## Phase 4: User Stories 2, 4 and 5 — the same catalog everywhere, teaching order, refusals (P1, P2)

- [X] T-R03G0703-012 [P] [US2] [US4] [US5] Write tests first in `Tests/BesselFountainCurriculumTests.swift` (agent C),
  compiling each band of the standard manifest once per process (a shared static per band) and printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion):
  - **Catalog (SC-R03G0703-001, 003).** 100 entries, 20 per band in band order, ids `bf-001` … `bf-100`; every witness
    verifies with `BesselFountainReplay.verify`, and its `BesselFountainReplay.actions(for:)` played through
    `BesselFountainPlay` raise the fountain with stepCount ≤ budget; 0 duplicate fingerprints and geometry keys.
  - **Uniqueness (SC-R03G0703-002).** On all 100 loaded levels the solver's certificate re-checks to 1 with
    `BesselFountainReplay.verifyCertificate`; on the levels of at most 4,096 settings an in-test brute force with the
    public judgement and `PuzzleValidator.certify` agree.
  - **Digest and resource (SC-R03G0703-004).** The digest equals a pinned constant ("RECORD" until two host runs agree,
    printing `PROBE curriculum-digest <value>`); per band (5 test cases) the fresh band's entries encode equal to the
    resource's; when `VC_WRITE_CURRICULUM` is set, the test writes the fresh full catalog instead of comparing; the
    stored rejection totals equal the sum of the fresh per-band counts; a changed seed changes a generated level and
    not the authored ones.
  - **Teaching (SC-R03G0703-005).** The first 2 entries of each band are the authored recipes in order with their idea
    and note ("note 1 … 80 characters"); no entry uses an idea before its introduction (contract).
  - **Progression (SC-R03G0703-006).** Generated steps non-decreasing within each band; band medians strictly rising.
  - **Variety (FR-R03G0703-011).** Every entry's palette and variety equal `LevelVarietyPlanner.planCurriculum` for the
    standard seed.
  - **Refusals (SC-R03G0703-007).** At least 6 with `r3-g07.curriculum`: shape ranges, failing authored recipes, an id
    that is not a slug, a note of 81 characters, a decoded schema 2, a tampered digest; one test manifest whose band
    has 1 attempt fails with `.exhausted` naming the band and rejection counts. Seeds 0 and `UInt64.max` are accepted. — Verified 2026-12-06: 2026-12-06, 27 tests in BesselFountainCurriculumTests; run-checks host-core and host-core-r2 exit 0
- [X] T-R03G0703-013 [US2] [US4] [US5] Write `Core/BesselFountainCurriculum.swift` (agent C): the types of the data
  model ("5 shapes, 10 recipes, slug id", "note 1 … 80 characters", "attempts 1 … 10,000; moves within 1 … 32; slack
  0 … 10"), `FountainCurriculumManifest.standard` (id `bessel-fountain`, a fixed 64-bit seed, the spec band table, 10
  authored recipes per the spec's Ideas and research D7), JSON per research D5 through `CurriculumDocument` with
  `CanonicalJSON.encoder`, the digest of clarification 4 through `CurriculumText.catalogDigest`, `decode` with schema
  and digest checks, `load()` through `CurriculumText.resourceData(bundle: .module, name:)`; manifest checks through
  the shared `CurriculumManifestCheck`. — Verified 2026-12-06: 2026-12-06, agent C draft installed (10 authored recipes); run-check host-core exit 0

## Phase 5: Tuning, resource, pins

- [X] T-R03G0703-014 (lead) Run the full compile; where a band is exhausted, a test class exceeds 30 s or the medians do
  not rise, tune only the standard manifest's attempt limits or authored recipes, or narrow a band by the order of
  clarification 2 (never the checks), recording each change in research.md §Tuning and the spec table. Evidence: the
  rejection totals and `PROBE curriculum-compile-seconds`. — Verified 2026-12-06: 2026-12-06, no tuning needed: all bands filled, 174 rejections, medians 1/3/4/6/7.5; research Tuning
- [X] T-R03G0703-015 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the digest,
  and run `--name host-core-r2` (all pass, byte equality holds). — Verified 2026-12-06: 2026-12-06, resource written with VC_WRITE_CURRICULUM, digest equal in two host runs and pinned; run-check host-core-r2 exit 0

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0703-016 Run `--name core-27` and `--name core-26` (Bessel Fountain core on iOS 27.2 and 26.5; the loaded
  digest equals the pin) and `--name sim-27` and `--name sim-26` (VisualCoreSimulationTests) (SC-R03G0703-004, 008). — Verified 2026-12-06: 2026-12-06, run-checks core-27, core-26 (148 tests, digest equal to the pin) and sim-27, sim-26 (610 tests) exit 0
- [X] T-R03G0703-017 (lead) Run the CI host commands locally: `--name ci-local-a` and `--name ci-local-b` (the two
  round-three halves, `--filter 'BesselFountain|GradientLocksmith|ColorAlchemySpires|HarmonicArchipelago'` and
  `'HarmonicHelix|PrismSymphony|RippleClockwork'`) and `--name baseline-host -- swift test --package-path
  Packages/VisualCore`; the slow type-check scan of the new test files. — Verified 2026-12-06: 2026-12-06, run-checks ci-local-a, ci-local-b and baseline-host exit 0; type-check scan at 100 ms of ExperiencesRound03 with tests reported nothing
- [X] T-R03G0703-018 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-06: 2026-12-06, run-checks reference-1 and reference-2 exit 0
- [X] T-R03G0703-019 Docs: `docs/automatedtesting.md` (the shared assembly, the probe, the Bessel Fountain curriculum
  resource) and the README R03-G07 row; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-06: 2026-12-06, docs/automatedtesting.md and README R03-G07 row; run-check docs exit 0
- [X] T-R03G0703-020 Run the script tests on their own: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-06: 2026-12-06, run-check script-tests exit 0, run alone
- [X] T-R03G0703-021 (lead) After pushing a commit that holds the resource, read its `ci` run with `gh run list` (never
  watching a queued run); record the outcome and the `round03-host-tests` job durations, or the run's state if it has
  not finished, in research.md §Tuning (SC-R03G0703-008). — Verified 2026-12-06: 2026-12-06, ci run on fcfc43be1: checks and simulator-build success, host jobs in progress at record; research Tuning
- [X] T-R03G0703-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then the catalog check
  (`--name catalog`), seal and record. — Verified 2026-12-06: 2026-12-06, converge round 1 appended T-023 (done), round 2 converged; run-check catalog exit 0

## Phase 7: Convergence

- [X] T-R03G0703-023 Correct the text to the code: spec clarification 4 names `CurriculumText.joined` for the
  target terms, which takes only `[Int]`; the digest line joins "<mode>.<level>" with "," itself (internal
  `FountainCurriculum.termsText`). The contract's compiler rules gain the authored `untaught` refusal
  (`.recipe(index:reason: "untaught")`, the same idea check as generated levels). Evidence: `validate_docs.py` per
  FR-R03G0703-010 and contract §Compiler (contradicts). — Verified 2026-12-06: 2026-12-06, spec clarification 4 and contract corrected; run-check docs-r2 exit 0

## Dependencies

- T-001 → T-002 (the probe confirms the shapes) → T-010 … T-013 (agents B and C draft against the settled table).
- T-003 → T-004 → T-005 → T-008; T-006 and T-007 draft against the contract in parallel with T-003/004 and are
  installed by T-008 after T-004; T-004 → T-011 (the compiler uses the shared assembly).
- T-011 and T-013 → T-009 → T-014 → T-015 → T-016 … T-022.

## Parallel execution

- Agents A, B, C, D and E draft T-003/004, T-010/011, T-012/013, T-006 and T-007 at the same time in scratchpad
  copies (disjoint files); the lead runs T-001 meanwhile and installs A, then D and E, then B with C.

## Implementation strategy

MVP: US1 and US3 (a compiled, proven catalog) once T-011 and T-013 pass `host-core`; then the stored resource and pins
(US2), the teaching and refusal checks (US4, US5) and the close.
