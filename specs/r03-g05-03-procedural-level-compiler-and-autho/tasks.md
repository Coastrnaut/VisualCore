# Tasks: R03-G05-03 — Color Alchemy Spires: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G05-03 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, `ColorAlchemySpiresProbeTests.swift`, the generated resource, tuning of
    `SpireCurriculumManifest.standard`'s attempt limits after the first compile, the API baseline, the package
    manifests, the READMEs, the documents, every run, pin, tick and commit.
  - Agent A drafts `CurriculumText.swift` and `LevelVariety.swift` (additions only) and `CurriculumHelpersTests.swift`.
  - Agent B drafts `ColorAlchemySpiresCompiler.swift` and `ColorAlchemySpiresCompilerTests.swift`.
  - Agent C drafts `ColorAlchemySpiresCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding,
    digest, load) and `ColorAlchemySpiresCurriculumTests.swift`, against the compiler contract.
  - Agent D drafts the forwards in the Harmonic Helix and Ripple Clockwork compiler and curriculum files; agent E in
    the Prism Symphony and Harmonic Archipelago compiler and curriculum files.
  - Every agent drafts in a scratchpad copy and never builds or commits.
- **Fixtures:** recipes in code; the standard seed; a small test-only manifest for refusals and exhaustion. Every
  random draw comes from `SeededRandom` with a derived seed. No placeholder levels. Pins follow the "RECORD" rule.
- **Paths:** `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`; `SimTests` is
  `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `Core` is
  `Packages/ExperiencesRound03/ColorAlchemySpires/Core`; `Tests` is
  `Packages/ExperiencesRound03/ColorAlchemySpires/CoreTests`; `R3` is `Packages/ExperiencesRound03`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI).
- **Device and owner items:** none ([device] and [owner] tags are not used; no device assertion exists for this pure
  logic feature).

## Phase 1: Setup

- [X] T-R03G0503-001 Baseline: VisualCore, `docs/api` and the R03-G05-01/02 Color Alchemy Spires sources are unchanged
  since R03-G05-02's record (`git diff --exit-code --stat 9f8972aac` over `Packages/VisualCore/Sources`, `docs/api`
  and `Core`); record it as `--name baseline`. Re-read research §0. — Verified 2026-12-04: baseline exit 0: no change since the R03-G05-02 record (9f8972aac) in Packages/VisualCore/Sources, docs/api or ColorAlchemySpires/Core; research §0 re-read
- [X] T-R03G0503-002 (lead) Probe (research D6): `Tests/ColorAlchemySpiresProbeTests.swift` (written in planning)
  draws 20 rough levels per kept band shape and prints `PROBE <band> …` lines with work, certificate size and solving
  count (no wall-clock assertion; it expects only that each shape draws a level). Evidence: `--name probe`
  (`--filter ColorAlchemySpiresProbeTests`); the figures agree with research D6's kept rows. — Verified 2026-12-04: probe exit 0: 20 levels per kept band shape drawn and solved in 2.5 s; figures match research D6's kept rows

## Phase 2: Foundational — lifted curriculum helpers and adoptions (US5, blocks the curriculum)

- [X] T-R03G0503-003 [P] [US5] Write tests first in `SimTests/CurriculumHelpersTests.swift` (agent A):
  `levelID(prefix: "cas", index: 0)` is "cas-001", index 99 "cas-100", index 999 "cas-1000", and for "hh", "rc", "ps"
  and "ha" the same strings as the earlier games' `levelID` and `String(format: "hh-%03d", i + 1)` for i in 0 ..< 100;
  `isWithin` true for equal and inner ranges and false when either end leaves the bounds; `resourceData(bundle:
  .module, name:)` nil for a missing name (and the bytes for a test resource only if one exists; no new resource is
  added for this); `planCurriculum(spec, seed:, bands: 5, perBand: 20)` equals `plan(spec, seeds:, bands:)` over
  `SeedDerivation.derive(seed, index: i)` and i / 20 for seeds 0, 1 and `UInt64.max`, and is empty for bands 0 or
  perBand 0. — Verified 2026-12-04: CurriculumText levelID/isWithin/resourceData and LevelVarietyPlanner.planCurriculum in VisualCoreSimulation; run-check R03-G05-03.host-sim exit 0
- [X] T-R03G0503-004 [US5] Write the additions in `Sim/CurriculumText.swift` (adding `import Foundation`) and
  `Sim/LevelVariety.swift` (agent A) exactly per the contract and research D1, with `///` docs (range, cost,
  determinism); no existing declaration changes. Evidence: `--name host-sim` (`--filter
  "CurriculumTextTests|CurriculumHelpersTests"`). — Verified 2026-12-04: CurriculumHelpersTests (suite CurriculumHelpers) pass in host-sim; check_documented_api VisualCoreSimulation PASS
- [X] T-R03G0503-005 (lead) API baseline (`python3 scripts/check_public_api.py --update`, then `--name api`); the
  VisualCore README paragraph on the curriculum helpers; `check_documented_api.py` on `Sim`. — Verified 2026-12-04: run-check R03-G05-03.api exit 0 (baseline +4 declarations); VisualCore README paragraph and table row updated
- [X] T-R03G0503-006 [P] [US5] (agent D) Adoptions in `R3/HarmonicHelix/Core/HarmonicHelix{Compiler,Curriculum}.swift`
  and `R3/RippleClockwork/Core/RippleClockwork{Compiler,Curriculum}.swift`: `within`, `levelID`, `plannedVariety`
  and `resourceData` become one-line forwards (Harmonic Helix's inline id and plan call the shared helpers);
  public API, resources and pins unchanged. — Verified 2026-12-04: Harmonic Helix and Ripple Clockwork forward to the shared helpers; run-check R03-G05-03.host-adopt exit 0
- [X] T-R03G0503-007 [P] [US5] (agent E) The same adoptions in `R3/PrismSymphony/Core/PrismSymphony{Compiler,
  Curriculum}.swift` and `R3/HarmonicArchipelago/Core/HarmonicArchipelago{Compiler,Curriculum}.swift`. — Verified 2026-12-04: Prism Symphony and Harmonic Archipelago forward to the shared helpers; run-check R03-G05-03.host-adopt exit 0
- [X] T-R03G0503-008 (lead) Install T-006 and T-007; `check_package_manifest.py --experience <id> --write` for
  r03-g01.harmonic-helix, r03-g02.ripple-clockwork, r03-g03.prism-symphony and r03-g04.harmonic-archipelago.
  Evidence: `--name host-adopt` (`--filter "HarmonicHelixCoreTests|RippleClockworkCoreTests|PrismSymphonyCoreTests|
  HarmonicArchipelagoCoreTests"`; the per-band byte-equality and pinned digest tests pass unchanged). — Verified 2026-12-04: host-adopt exit 0 (four suites: 156/171/122/186 tests, byte-equality and pinned digests unchanged); package manifests rewritten for the four games
- [X] T-R03G0503-009 (lead) `R3/Package.swift`: `ColorAlchemySpiresCore` gains
  `resources: [.copy("Resources/ColorAlchemySpiresCurriculum.json")]`. Until the first compile the file holds `{}` in
  the working tree only; this task is committed and ticked together with T-R03G0503-015, which replaces the file. — Verified 2026-12-04: Package.swift copies Resources/ColorAlchemySpiresCurriculum.json into ColorAlchemySpiresCore; committed with the resource (T-015); host-core-r2 exit 0

## Phase 3: User Stories 1 and 3 — a complete catalog of unique, fair levels (P1) 🎯

- [X] T-R03G0503-010 [P] [US1] [US3] Write tests first in `Tests/ColorAlchemySpiresCompilerTests.swift` (agent B):
  - **Construction.** For at least 6 fixed recipes, `level(from:id:budget:)` gives the recipe's cells, tray and beams
    exactly, and `arrival` equals the judge's arrival of the target's trace for every beam.
  - **Generation.** For each of the 5 standard shapes, 20 seeded `generate` draws give recipes inside the shape (board,
    heights, kinds with distinct ascending transfers, beam count and axes, rocks, fixed spires, spare), whose target
    has no neighbouring conflict, does not overdraw the tray and is judged solved, every target plinth disc lies
    under a beam of its height, every beam's line holds a target disc at its height, and the start's move distance
    lies in the shape's moves; the same seed gives the same recipe.
  - **Repair.** Fixed ambiguous recipes for each step of research D3 (a spare disc, an unreached empty plinth, two
    discs whose transfers sum to 12 on one line) become unique after at most `maxRepairs` repairs; one that stays
    ambiguous is rejected `ambiguous`.
  - **Acceptance.** Fixed levels give each reason: `targetFails`, `trivial`, `unsolvable`, `ambiguous`, `outOfBand`,
    `overBudget`, `noContrast`, and an accepted one whose certificate re-checks to 1; on accepted levels of at most
    4,096 boards an in-test brute force with the public judge agrees.
  - **Geometry key and ideas.** The key is equal for two levels differing only in id and plinth starts and different
    when a beam moves; `ideas(_:witness:)` follows the data model's idea-use rules for one level per idea. — Verified 2026-12-04: ColorAlchemySpiresCompilerTests 18 tests pass in host-core-r2 (exit 0); construction, generation, repair, acceptance, brute force, geometry key, ideas
- [X] T-R03G0503-011 [US1] [US3] Write `Core/ColorAlchemySpiresCompiler.swift` (agent B) per the contract and research
  D2, D3, D8: rejection keys exactly `noCandidate`, `invalidLevel`, `targetFails`, `trivial`, `unsolvable`,
  `undecided`, `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`,
  `untaught`; generated levels through `CurriculumBandFiller.fill`; ids through `CurriculumText.levelID(prefix:
  "cas", index:)`; `compileBand` uses global level indices so `compile` equals its 5 bands; a geometry key repeated
  across bands throws `exhausted` with `["duplicate": 1]`. Evidence: `--name host-core`. — Verified 2026-12-04: ColorAlchemySpiresCompiler.swift; host-core exit 1 only on the empty resource, host-core-r2 exit 0 (137 tests); partialShuffle forwards to SeededRandom (amendment A7, host-adopt-r2 exit 0)

## Phase 4: User Stories 2, 4 and 5 — the same catalog everywhere, teaching order, refusals (P1, P2)

- [X] T-R03G0503-012 [P] [US2] [US4] [US5] Write tests first in `Tests/ColorAlchemySpiresCurriculumTests.swift`
  (agent C), compiling each band of the standard manifest once per process (a shared static per band) and printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion):
  - **Catalog (SC-R03G0503-001, 003).** 100 entries, 20 per band in band order, ids `cas-001` … `cas-100`; every
    witness verifies with `ColorAlchemySpiresReplay.verify`, and its moves played through `ColorAlchemySpiresPlay`
    with a commit give `solved` with moveCount ≤ budget; 0 duplicate fingerprints and geometry keys.
  - **Uniqueness (SC-R03G0503-002).** On all 100 loaded levels the solver's certificate re-checks to 1 with
    `ColorAlchemySpiresReplay.verifyCertificate`; on the levels of at most 4,096 boards an in-test brute force with
    the public judge and `PuzzleValidator.certify` agree.
  - **Digest and resource (SC-R03G0503-004).** The digest equals a pinned constant ("RECORD" until two host runs
    agree, printing `PROBE curriculum-digest <value>`); per band (5 test cases) the fresh band's entries encode equal
    to the resource's; when `VC_WRITE_CURRICULUM` is set, the test writes the fresh full catalog instead of comparing;
    the stored rejection totals equal the sum of the fresh per-band counts; a changed seed changes a generated level
    and not the authored ones.
  - **Teaching (SC-R03G0503-005).** The first 2 entries of each band are the authored recipes in order with their
    idea and note ("note 1 … 80 characters"); no entry uses an idea before its introduction (data model).
  - **Progression (SC-R03G0503-006).** Generated moves non-decreasing within each band; band medians strictly rising.
  - **Variety (FR-R03G0503-011).** Every entry's palette and variety equal `LevelVarietyPlanner.planCurriculum` for
    the standard seed.
  - **Refusals (SC-R03G0503-007).** At least 6 with `r3-g05.curriculum`: shape ranges, failing authored recipes, an
    id that is not a slug, a note of 81 characters, a decoded schema 2, a tampered digest; one test manifest whose band
    has 1 attempt fails with `.exhausted` naming the band and rejection counts. Seeds 0 and `UInt64.max` are accepted. — Verified 2026-12-04: ColorAlchemySpiresCurriculumTests pass in host-core-r2 (exit 0): 100 levels, certificates re-check to 1, brute force and certify, byte equality per band, refusals
- [X] T-R03G0503-013 [US2] [US4] [US5] Write `Core/ColorAlchemySpiresCurriculum.swift` (agent C): the types of the
  data model ("5 shapes, 10 recipes, slug id", "note 1 … 80 characters", "attempts 1 … 10,000; moves within 1 … 30;
  slack 0 … 10; spare within 0 … 1"), `SpireCurriculumManifest.standard` (id `color-alchemy-spires`, a fixed 64-bit
  seed, the spec band table, 10 authored recipes per the spec's Ideas), JSON per research D5, the digest of
  clarification 4 through `CurriculumText.catalogDigest`, `decode` with schema and digest checks, `load()` through
  `CurriculumText.resourceData(bundle: .module, name:)`. — Verified 2026-12-04: ColorAlchemySpiresCurriculum.swift: standard manifest, 10 authored recipes, D5 JSON, digest, load via CurriculumText.resourceData; host-core-r2 exit 0

## Phase 5: Tuning, resource, pins

- [X] T-R03G0503-014 (lead) Run the full compile; where a band is exhausted, a test class exceeds 30 s or the medians
  do not rise, tune only the standard manifest's attempt limits or authored recipes, or narrow a band by the order of
  clarification 2 (never the checks), recording each change in research.md §Tuning and the spec table. Evidence: the
  rejection totals and `PROBE curriculum-compile-seconds`. — Verified 2026-12-04: full compile filled all 5 bands with no tuning (research §Tuning): 6.0 s, rejections untaught 199, ambiguous 166, noCandidate 47, invalidLevel 41; medians 1, 2, 3, 4, 6
- [X] T-R03G0503-015 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the
  digest, and run `--name host-core-r2` (all pass, byte equality holds). — Verified 2026-12-04: resource written with VC_WRITE_CURRICULUM (115,815 bytes); digest 9b05a9f4… equal in write, host-core-r1 and host-core-r2; pinned; host-core-r2 exit 0

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0503-016 Run `--name core-27` and `--name core-26` (Color Alchemy Spires core on iOS 27.2 and 26.5; the
  loaded digest equals the pin), `--name sim-27` and `--name sim-26` (VisualCoreSimulationTests) and `--name adopt-27`
  (the four earlier cores on iOS 27.2) (SC-R03G0503-004, 008). — Verified 2026-12-04: core-27 and core-26 exit 0 (137 tests each, loaded digest 9b05a9f4… equals the pin); sim-27 and sim-26 exit 0 (527 tests); adopt-27 exit 0 (156/171/122/186 tests)
- [X] T-R03G0503-017 (lead) Run the CI host commands locally: `--name ci-local -- swift test --package-path
  Packages/ExperiencesRound03` and `--name baseline-host -- swift test --package-path Packages/VisualCore`;
  `--name documented-api` over `Core` and `Sim`; `--name manifest-helix`, `manifest-ripple`, `manifest-prism`,
  `manifest-archipelago` (`check_package_manifest.py --experience <id>`). — Verified 2026-12-04: ci-local exit 0 (whole ExperiencesRound03); baseline-host exit 0 (VisualCore); documented-api-core and documented-api-sim exit 0 (documented-api exit 2 was a usage error: one --sources per run); manifest-helix/-ripple/-prism/-archipelago exit 0
- [X] T-R03G0503-018 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-04: reference-1 exit 0 (3/3 steps) and reference-2 exit 0 (4/4 steps)
- [X] T-R03G0503-019 Docs: `docs/automatedtesting.md` (the lifted helpers, the probe, the Color Alchemy Spires
  curriculum resource) and the README R03-G05 row; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-04: docs/automatedtesting.md R03-G05-03 entry and README R03-G05 row updated; docs exit 0 (523 dossiers, 0 problems)
- [X] T-R03G0503-020 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-04: script-tests exit 0, run alone (ledger tree unchanged)
- [ ] T-R03G0503-021 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then the catalog
  check (`--name catalog`), seal and record.

## Dependencies

- T-001 → T-002 (the probe confirms the kept shapes) → T-010 … T-013 (agents B and C draft against the settled table).
- T-003 → T-004 → T-005 → T-008; T-006 and T-007 draft against the contract in parallel with T-003/004 and are
  installed by T-008 after T-004; T-004 → T-013 (the curriculum uses the lifted helpers).
- T-011 and T-013 → T-009 → T-014 → T-015 → T-016 … T-021.

## Parallel execution

- Agents A, B, C, D and E draft T-003/004, T-010/011, T-012/013, T-006 and T-007 at the same time in scratchpad
  copies (disjoint files); the lead runs T-001 and T-002 meanwhile and installs A, then D and E, then B with C.

## Implementation strategy

MVP: US1 and US3 (a compiled, proven catalog) once T-011 and T-013 pass `host-core`; then the stored resource and pins
(US2), the teaching and refusal checks (US4, US5) and the close.

## Phase 7: Convergence

- [X] T-R03G0503-022 Confirm on GitHub that the `ci` run of a commit holding the Color Alchemy Spires resource passes,
  and record the `round03-host-tests` job duration against its limit (plan amendment A1) per SC-R03G0503-008
  (partial: the suites pass locally in `ci-local`, but no CI run has finished since they were added) — Verified 2026-12-05: ci run 47478353206 for d9e46f1a1 (the resource commit) completed success, all 7 jobs; round03-host-tests 23 m 49 s of its 45-minute limit (53 %), no split needed (A1)
- [X] T-R03G0503-023 Add `SeededRandom.partialShuffle(_:count:)` (plan amendment A7) to the VisualCoreSimulation
  section of `contracts/curriculum.md`, with its draw rule and its three adopters, per FR-R03G0503-012 (partial: the
  contract lists only the four helpers of clarification 5) — Verified 2026-12-04: contracts/curriculum.md lists SeededRandom.partialShuffle(_:count:) with its draw rule and three adopters; host-shuffle and host-adopt-r2 exit 0
- [X] T-R03G0503-024 State in research D3 step 1 the compiler's added condition that the lowered tray count is below
  the competitor's use, so the step always breaks the competitor, per plan: research D3 (contradicts: the compiler
  skips a kind the research text would lower without effect) — Verified 2026-12-04: research D3 step 1 states the below-the-competitor's-use condition the compiler applies (ColorAlchemySpiresCompiler.swift header); repairLowersASpareTrayCount passes in host-core-r2
