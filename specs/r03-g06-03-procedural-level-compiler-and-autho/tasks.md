# Tasks: R03-G06-03 — Gradient Locksmith: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G06-03 --name <check> -- <command>`, with
  relative paths only.
- **Commits:** commit after each task with explicit paths and no trailers; push after `prepush_scan.py` passes.
- **Order:** write the tests before the code they prove.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, `GradientLocksmithProbeTests.swift`, the generated resource, tuning of
    `LockCurriculumManifest.standard`'s attempt limits after the first compile, the API baseline, the package
    manifests, the READMEs, the documents, every run, pin, tick and commit.
  - Agent A drafts `CurriculumDocument.swift` and `CurriculumDocumentTests.swift`.
  - Agent B drafts `GradientLocksmithCompiler.swift` and `GradientLocksmithCompilerTests.swift`.
  - Agent C drafts `GradientLocksmithCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding,
    digest, load) and `GradientLocksmithCurriculumTests.swift`, against the compiler contract.
  - Agent D drafts the envelope adoption in the Harmonic Helix and Ripple Clockwork curriculum files; agent E in the
    Prism Symphony, Harmonic Archipelago and Color Alchemy Spires curriculum files.
  - Every agent drafts in a scratchpad copy and never builds or commits.
- **Fixtures:** recipes in code; the standard seed; a small test-only manifest for refusals and exhaustion. Every
  random draw comes from `SeededRandom` with a derived seed. No placeholder levels. Pins follow the "RECORD" rule.
- **Paths:** `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`; `SimTests` is
  `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `Core` is
  `Packages/ExperiencesRound03/GradientLocksmith/Core`; `Tests` is
  `Packages/ExperiencesRound03/GradientLocksmith/CoreTests`; `R3` is `Packages/ExperiencesRound03`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI).
- **Device and owner items:** none ([device] and [owner] tags are not used; no device assertion exists for this pure
  logic feature).

## Phase 1: Setup

- [X] T-R03G0603-001 Baseline: VisualCore, `docs/api` and the R03-G06-01/02 Gradient Locksmith sources are unchanged
  since R03-G06-02's record (`git diff --exit-code --stat 8140c7a04` over `Packages/VisualCore/Sources`, `docs/api` and
  `Core`); record it as `--name baseline`. Re-read research §0. — Verified 2026-12-05: baseline exit 0: no change since
  the R03-G06-02 record (8140c7a04) in Packages/VisualCore/Sources, docs/api or GradientLocksmith/Core; research §0
  re-read
- [X] T-R03G0603-002 (lead) Probe (research D6): `Tests/GradientLocksmithProbeTests.swift` (written in planning) draws
  60 rough locks per band shape and prints `PROBE <band> …` lines with work, certificate size, opening count and turns
  (no wall-clock assertion; it expects only that each shape draws a lock). Evidence: `--name probe` (`--filter
  GradientLocksmithProbeTests`); the figures agree with research D6. — Verified 2026-12-05: probe exit 0: 60 locks per
  band shape solved in 0.19 s; figures match research D6 (largest certificate 201)

## Phase 2: Foundational — the shared stored-catalog envelope and its adoptions (US5, blocks the curriculum)

- [X] T-R03G0603-003 [P] [US5] Write tests first in `SimTests/CurriculumDocumentTests.swift` (agent A): a document of a
  small `Codable` entry type encodes with a `.sortedKeys` encoder to exactly a hand-written byte string with keys
  `digest`, `entries`, `id`, `rejections`, `schema`, `seed` and one trailing LF; `decoded` round-trips it (all six
  fields and `seedValue`) for seeds 0, 1 and `UInt64.max`; refusals: unreadable bytes → `.resource`, `{"schema":2}` →
  `.schema(2)`, schema 1 with a missing field → `.resource`, a seed "zz" and a non-canonical seed text (upper-case or
  unpadded hex) → `.resource`. — Verified 2026-12-05: CurriculumDocumentTests (suite CurriculumDocument, 7 tests: byte
  fixture, round trip for seeds 0/1/max, 4 refusal kinds) pass in host-sim exit 0
- [X] T-R03G0603-004 [US5] Write `Sim/CurriculumDocument.swift` (agent A) exactly per the contract and research D1, with
  `///` docs (range, cost, determinism); no existing declaration changes. Evidence: `--name host-sim` (`--filter
  CurriculumDocumentTests`). — Verified 2026-12-05: Sim/CurriculumDocument.swift per contract and research D1; run-check
  R03-G06-03.host-sim exit 0
- [X] T-R03G0603-005 (lead) API baseline (`python3 scripts/check_public_api.py --update`, then `--name api`; only
  `CurriculumDocument` and `CurriculumDocumentError` are new); the VisualCore README table row and paragraph;
  `check_documented_api.py --sources` on `Sim`. — Verified 2026-12-05: api exit 0 (baseline +7 lines, only
  CurriculumDocument and CurriculumDocumentError); documented-api-sim exit 0; VisualCore README row and paragraph
- [X] T-R03G0603-006 [P] [US5] (agent D) Adoptions in `R3/HarmonicHelix/Core/HarmonicHelixCurriculum.swift` and
  `R3/RippleClockwork/Core/RippleClockworkCurriculum.swift`: the private `Probe` and `StoredCurriculum` are removed;
  `encoded()` builds a `CurriculumDocument<StoredEntry>` and calls `encoded(using:)` with the game's current encoder;
  `decode` switches on `CurriculumDocument<StoredEntry>.decoded(data, schema: Self.schema)` and maps `.resource` and
  `.schema(n)` to the game's own cases; the digest check stays. Public API, resources and pins unchanged. — Verified
  2026-12-05: Harmonic Helix and Ripple Clockwork store through CurriculumDocument (dead hex helpers removed); run-check
  R03-G06-03.host-adopt exit 0
- [X] T-R03G0603-007 [P] [US5] (agent E) The same adoption in `R3/PrismSymphony/Core/PrismSymphonyCurriculum.swift`,
  `R3/HarmonicArchipelago/Core/HarmonicArchipelagoCurriculum.swift` and
  `R3/ColorAlchemySpires/Core/ColorAlchemySpiresCurriculum.swift`. — Verified 2026-12-05: Prism Symphony, Harmonic
  Archipelago and Color Alchemy Spires store through CurriculumDocument; host-adopt exit 0
- [X] T-R03G0603-008 (lead) Install T-006 and T-007; `check_package_manifest.py --experience <id> --write` for
  r03-g01.harmonic-helix, r03-g02.ripple-clockwork, r03-g03.prism-symphony, r03-g04.harmonic-archipelago and
  r03-g05.color-alchemy-spires. Evidence: `--name host-adopt` (`--filter "HarmonicHelixCoreTests|
  RippleClockworkCoreTests|PrismSymphonyCoreTests|HarmonicArchipelagoCoreTests|ColorAlchemySpiresCoreTests"`; the
  per-band byte-equality and pinned digest tests pass unchanged). — Verified 2026-12-05: host-adopt exit 0: 5 runs, 830
  tests, byte-equality and pinned digests unchanged; 5 package manifests written
- [X] T-R03G0603-009 (lead) `R3/Package.swift`: `GradientLocksmithCore` gains `resources:
  [.copy("Resources/GradientLocksmithCurriculum.json")]`. Until the first compile the file holds `{}` in the working
  tree only; this task is committed and ticked together with T-R03G0603-015, which replaces the file. — Verified
  2026-12-05: Package.swift: GradientLocksmithCore resources [.copy(Resources/GradientLocksmithCurriculum.json)];
  committed with the generated resource (T-015)

## Phase 3: User Stories 1 and 3 — a complete catalog of unique, fair locks (P1) 🎯

- [X] T-R03G0603-010 [P] [US1] [US3] Write tests first in `Tests/GradientLocksmithCompilerTests.swift` (agent B):
  - **Construction.** For at least 6 fixed recipes (bands 1 … 5, a geared wheel of each sign, a chain, a fixed ring),
    `level(from:id:budget:)` gives the recipe's paintings, kinds, drivers, signs, starts and pins exactly.
  - **Generation.** For each of the 5 standard shapes, 20 seeded `generate` draws give recipes inside the shape
    (sectors, wheel count, free, geared, chain depth, fixed rings, pins), with aperiodic paintings whose neighbouring
    sectors differ, distinct hues at every seam place of the target, pins with the target's δ and none on a
    fixed–fixed seam, a target that is a board and that the judgement opens, and a start whose free turns
    Σ|turn| lie in the shape's moves; the same seed gives the same recipe.
  - **Repair.** A fixed band-2 recipe whose pins all sit on seam 0 (spec counterexample 1) becomes unique after at most
    `maxRepairs` repairs with the added pin on seam 1; one whose competitor matches the target's differences at every
    unpinned place gives `nil` and is rejected `ambiguous`.
  - **Acceptance.** Fixed levels give each reason: `targetFails`, `trivial`, `ambiguous`, `outOfBand` (a band-4 start
    one turn from the target, spec counterexample 3), `overBudget`, and an accepted one whose certificate re-checks to
    1; on accepted levels of at most 4,096 free settings an in-test brute force with the public judgement agrees.
  - **Geometry key and ideas.** The key is equal for two levels differing only in id, budget and starts, for a level and
    its twin with every painting and pin turned by one spoke, and for its twin with every hue plus 1 (spec
    counterexample 2), and differs when a pin moves; `ideas(_:witness:)` follows the contract's idea-use rules for one
    level per idea. — Verified 2026-12-05: GradientLocksmithCompilerTests: 16 tests (construction, generation, repair,
    acceptance, geometry key, ideas) pass in host-core exit 0
- [X] T-R03G0603-011 [US1] [US3] Write `Core/GradientLocksmithCompiler.swift` (agent B) per the contract and research
  D2, D3, D8: rejection keys exactly `noCandidate`, `invalidLevel`, `targetFails`, `trivial`, `unsolvable`, `undecided`,
  `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`, `untaught`; generated
  levels through `CurriculumBandFiller.fill`; ids through `CurriculumText.levelID(prefix: "gl", index:)`; `compileBand`
  uses global level indices so `compile` equals its 5 bands; a geometry key repeated across bands throws `exhausted`
  with `["duplicate": 1]`. Evidence: `--name host-core`. — Verified 2026-12-05: Core/GradientLocksmithCompiler.swift per
  contract and research D2, D3, D8; host-core exit 0; documented-api-core exit 0

## Phase 4: User Stories 2, 4 and 5 — the same catalog everywhere, teaching order, refusals (P1, P2)

- [X] T-R03G0603-012 [P] [US2] [US4] [US5] Write tests first in `Tests/GradientLocksmithCurriculumTests.swift`
  (agent C), compiling each band of the standard manifest once per process (a shared static per band) and printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion):
  - **Catalog (SC-R03G0603-001, 003).** 100 entries, 20 per band in band order, ids `gl-001` … `gl-100`; every
    witness verifies with `GradientLocksmithReplay.verify`, and its `GradientLocksmithReplay.actions(for:)` (turns,
    then `commit(control: "commit", …)`) played through `GradientLocksmithPlay` open the lock with turnCount ≤
    budget; 0 duplicate fingerprints and geometry keys.
  - **Uniqueness (SC-R03G0603-002).** On all 100 loaded levels the solver's certificate re-checks to 1 with
    `GradientLocksmithReplay.verifyCertificate`; on the levels of at most 4,096 free settings an in-test brute force
    with the public judgement and `PuzzleValidator.certify` agree.
  - **Digest and resource (SC-R03G0603-004).** The digest equals a pinned constant ("RECORD" until two host runs
    agree, printing `PROBE curriculum-digest <value>`); per band (5 test cases) the fresh band's entries encode equal
    to the resource's; when `VC_WRITE_CURRICULUM` is set, the test writes the fresh full catalog instead of comparing;
    the stored rejection totals equal the sum of the fresh per-band counts; a changed seed changes a generated level
    and not the authored ones.
  - **Teaching (SC-R03G0603-005).** The first 2 entries of each band are the authored recipes in order with their
    idea and note ("note 1 … 80 characters"); no entry uses an idea before its introduction (contract).
  - **Progression (SC-R03G0603-006).** Generated turns non-decreasing within each band; band medians strictly rising.
  - **Variety (FR-R03G0603-011).** Every entry's palette and variety equal `LevelVarietyPlanner.planCurriculum` for
    the standard seed.
  - **Refusals (SC-R03G0603-007).** At least 6 with `r3-g06.curriculum`: shape ranges, failing authored recipes, an id
    that is not a slug, a note of 81 characters, a decoded schema 2, a tampered digest; one test manifest whose band has
    1 attempt fails with `.exhausted` naming the band and rejection counts. Seeds 0 and `UInt64.max` are accepted. —
    Verified 2026-12-05: GradientLocksmithCurriculumTests pass in host-core and host-core-r2 (exit 0): catalog,
    uniqueness, digest, resource, teaching, progression, variety, refusals
- [X] T-R03G0603-013 [US2] [US4] [US5] Write `Core/GradientLocksmithCurriculum.swift` (agent C): the types of the data
  model ("5 shapes, 10 recipes, slug id", "note 1 … 80 characters", "attempts 1 … 10,000; moves within 1 … 30; slack 0 …
  10"), `LockCurriculumManifest.standard` (id `gradient-locksmith`, a fixed 64-bit seed, the spec band table, 10
  authored recipes per the spec's Ideas and research D7), JSON per research D5 through `CurriculumDocument` with
  `CanonicalJSON.encoder`, the digest of clarification 4 through `CurriculumText.catalogDigest`, `decode` with schema
  and digest checks, `load()` through `CurriculumText.resourceData(bundle: .module, name:)`. — Verified 2026-12-05:
  Core/GradientLocksmithCurriculum.swift: types, standard manifest (10 authored recipes), CurriculumDocument storage,
  digest, load; host-core exit 0

## Phase 5: Tuning, resource, pins

- [X] T-R03G0603-014 (lead) Run the full compile; where a band is exhausted, a test class exceeds 30 s or the medians do
  not rise, tune only the standard manifest's attempt limits or authored recipes, or narrow a band by the order of
  clarification 2 (never the checks), recording each change in research.md §Tuning and the spec table. Evidence: the
  rejection totals and `PROBE curriculum-compile-seconds`. — Verified 2026-12-05: no tuning needed: all 5 bands filled
  (rejections noCandidate 37, invalidLevel 1); medians 2,3,4,5,7.5; research §Tuning
- [X] T-R03G0603-015 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the digest,
  and run `--name host-core-r2` (all pass, byte equality holds). — Verified 2026-12-05: resource written (79,057 bytes);
  digest 86a64718… equal in 3 runs and pinned; host-core-r2 exit 0

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0603-016 Run `--name core-27` and `--name core-26` (Gradient Locksmith core on iOS 27.2 and 26.5; the loaded
  digest equals the pin), `--name sim-27` and `--name sim-26` (VisualCoreSimulationTests) and `--name adopt-27` (the
  five earlier cores on iOS 27.2) (SC-R03G0603-004, 008). — Verified 2026-12-05: core-27 and core-26 exit 0 (Gradient
  Locksmith core with the pinned digest on iOS 27.2 and 26.5); sim-27 and sim-26 exit 0 (VisualCoreSimulationTests);
  adopt-27 and adopt-27b exit 0 (five earlier cores on iOS 27.2)
- [X] T-R03G0603-017 (lead) Run the CI host commands locally: `--name ci-local -- swift test --package-path
  Packages/ExperiencesRound03` and `--name baseline-host -- swift test --package-path Packages/VisualCore`; `--name
  documented-api-core` over `Core` and `--name documented-api-sim` over `Sim` (one `--sources` per run); `--name
  manifest-helix`, `manifest-ripple`, `manifest-prism`, `manifest-archipelago`, `manifest-spires`
  (`check_package_manifest.py --experience <id>`); the slow type-check scan of the new test files. — Verified
  2026-12-05: ci-local exit 0 (whole ExperiencesRound03); baseline-host exit 0 (VisualCore); documented-api-core and
  documented-api-sim exit 0; manifest-helix/-ripple/-prism/-archipelago/-spires exit 0; slow type-check scan clean
- [X] T-R03G0603-018 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. —
  Verified 2026-12-05: reference-1 exit 0 (engine xcframework, projectM iOS simulator build, clean); reference-2 exit 0
  (ANGLE rendering and projectM reference on iOS 27 and 26): 7 of 7
- [X] T-R03G0603-019 Docs: `docs/automatedtesting.md` (the shared envelope, the probe, the Gradient Locksmith curriculum
  resource) and the README R03-G06 row; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-05:
  docs/automatedtesting.md lesson and Last updated; README R03-G06 row; run-check R03-G06-03.docs exit 0
- [X] T-R03G0603-020 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-05: 2026-12-05
  script-tests exit 0, run alone (ledger tree unchanged 77ab2909cd5f3ba6); attestation R03-G06-03.script-tests.json
- [X] T-R03G0603-021 (lead) After pushing a commit that holds the resource, read its `ci` run with `gh run list` (never
  watching a queued run); record the outcome and the `round03-host-tests` job durations, or the run's state if it has
  not finished, in research.md §Tuning (SC-R03G0603-008). — Verified 2026-12-05: 2026-12-05 gh run list: ci run
  47563539642 (a101ec12b) completed success; round03-host-tests 1,621 s; recorded in research.md §Tuning
- [X] T-R03G0603-022 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then the catalog check
  (`--name catalog`), seal and record. — Verified 2026-12-05: 2026-12-05 converge pass 1 appended T-023…025 and pass 2
  appended T-026…028 (lifts into VisualCoreSimulation), both implemented with evidence; pass 3 converged with nothing
  appended; catalog exit 0 (run last)

## Dependencies

- T-001 → T-002 (the probe confirms the shapes) → T-010 … T-013 (agents B and C draft against the settled table).
- T-003 → T-004 → T-005 → T-008; T-006 and T-007 draft against the contract in parallel with T-003/004 and are
  installed by T-008 after T-004; T-004 → T-013 (the curriculum uses the shared envelope).
- T-011 and T-013 → T-009 → T-014 → T-015 → T-016 … T-022.

## Parallel execution

- Agents A, B, C, D and E draft T-003/004, T-010/011, T-012/013, T-006 and T-007 at the same time in scratchpad
  copies (disjoint files); the lead runs T-001 and T-002 meanwhile and installs A, then D and E, then B with C.

## Implementation strategy

MVP: US1 and US3 (a compiled, proven catalog) once T-011 and T-013 pass `host-core`; then the stored resource and pins
(US2), the teaching and refusal checks (US4, US5) and the close.

## Phase 7: Convergence

- [X] T-R03G0603-023 Lift the manifest validation order copied in all six round-three curricula (`guard shapes.count ==
  Self.bandCount`, the authored count, then the first `shapeProblem` by band and the first `recipeProblem` by index)
  into `Packages/VisualCore/Sources/VisualCoreSimulation/CurriculumManifestCheck.swift` with tests
  (`CurriculumManifestCheckTests`), `///` docs and an API baseline update. Adopt it in the six `*Curriculum.swift` files
  with identical error precedence; the game keeps its id check and maps the shared problem to its own error. Rewrite the
  six package manifests per FR-R03G0603-012 and Principle XIII reuse (partial). — Verified 2026-12-05: 2026-12-05
  CurriculumManifestCheck + CurriculumManifestFailure adopted by all six curricula; host-sim-c1 exit 0
  (CurriculumManifestCheckTests), api-c1 and documented-api-sim-c1 exit 0 (baseline +4), ci-local-c1 exit 0 (every
  refusal test unchanged), manifest-{helix,ripple,prism,archipelago,spires}-c1 exit 0
- [X] T-R03G0603-024 Lift the digest-lines loop copied in Gradient Locksmith, Color Alchemy Spires and Harmonic
  Archipelago (one `digestLine` per entry, then `CurriculumText.catalogDigest(id:lines:)`) into a
  `CurriculumText.catalogDigest(id:entries:line:)` overload with a test, and adopt it in those three games; every pinned
  digest stays unchanged per FR-R03G0603-010 and Principle XIII reuse (partial). — Verified 2026-12-05: 2026-12-05
  CurriculumText.catalogDigest(id:entries:line:) adopted by all six curricula (not only three);
  digestOverloadEqualsTheLineList passed in host-sim-c1; ci-local-c1 exit 0 with every pinned digest unchanged
- [X] T-R03G0603-025 Re-run the evidence after T-023 and T-024: `api`, `documented-api-sim`, `host-sim`, the six-game
  host run (`host-adopt`), `host-core`, `core-27`, `core-26`, `adopt-27`, the six manifest checks, `ci-local` and the
  reference regression in two chunks, per SC-R03G0603-008 (partial). — Verified 2026-12-05: 2026-12-05 all exit 0:
  api-c1, documented-api-sim-c1, host-sim-c1, ci-local-c1 (the whole round-three package, a superset of host-adopt and
  host-core: 1,562 passing tests, the same count as ci-local), core-27-c1, core-26-c1, adopt-27-c1, adopt-27b-c1,
  manifest-*-c1 (5; Gradient Locksmith has no package manifest before its X gate), reference-1-c1 and reference-2-c1 (7
  of 7)

## Phase 8: Convergence

- [X] T-R03G0603-026 Lift the band-fill error mapping copied in the Gradient Locksmith, Color Alchemy Spires, Harmonic
  Archipelago and Prism Symphony compilers (`do throws(CurriculumFillError) { … } catch { switch error { .exhausted →
  .exhausted(band:level:rejections:), .shape(reason) → .shape(band:reason:) } }`) into a `CurriculumBandFiller.fill(…,
  as:)` overload that throws the game's error through a `CurriculumFillFailure` protocol (refining
  `CurriculumManifestFailure` with `exhausted(band:level:rejections:)`), with tests in `CurriculumBandFillerTests`,
  `///` docs and the API baseline; adopt it in the four compilers per FR-R03G0603-009 and Principle XIII reuse
  (partial). — Verified 2026-12-05: 2026-12-05 CurriculumBandFiller.fill(…, as:) + CurriculumFillFailure adopted by the
  four compilers; host-sim-c2 exit 0 (CurriculumBandFiller mapped to a game error: success unchanged, exhausted kept,
  shape gains the band), api-c2 and documented-api-sim-c2 exit 0, ci-local-c2 exit 0 (1,562 passing, every exhausted and
  shape refusal test unchanged)
- [X] T-R03G0603-027 Lift the stored-entry level conversion copied in the Gradient Locksmith, Color Alchemy Spires and
  Harmonic Archipelago curricula (`JSONDecoder().decode(StoredJSONValue.self, from: level.canonicalData())` with
  `preconditionFailure` on failure) into a `StoredJSONValue` initializer for trusted canonical bytes, with a test, and
  adopt it in the three games; stored resources stay byte-identical per FR-R03G0603-012 and Principle XIII reuse
  (partial). — Verified 2026-12-05: 2026-12-05 StoredJSONValue(trustedJSON:) adopted by all six curricula (not only
  three); trustedJSON test passed in host-sim-c2; ci-local-c2 exit 0 with every stored resource byte-identical
  (byte-equality tests and pinned digests unchanged); manifest-*-c2 exit 0
- [X] T-R03G0603-028 Re-run the evidence after T-026 and T-027: `api`, `documented-api-sim`, the shared suites,
  `ci-local` (the whole round-three package), `core-27`, `core-26`, `adopt-27`, `adopt-27b`, the five manifest checks
  and the reference regression in two chunks, per SC-R03G0603-008 (partial). — Verified 2026-12-05: 2026-12-05 all exit
  0: api-c2, documented-api-sim-c2, host-sim-c2, ci-local-c2 (whole round-three package, 1,562 passing), core-27-c2,
  core-26-c2, adopt-27-c2, adopt-27b-c2, manifest-*-c2 (5), reference-1-c2; reference-2-c2 exit 1
  (projectm-reference-ios26 square preset within8 0.9708, a near-miss of floor − 0.01 = 0.9717, no other xcodebuild
  running; kept as evidence), rerun once as reference-2-c2b exit 0 (7 of 7) per the documented noise-floor procedure
