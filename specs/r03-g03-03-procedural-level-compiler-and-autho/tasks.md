# Tasks: R03-G03-03 — Prism Symphony: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G03-03 --name <check> -- <command>`.
- **Commits:** commit after each task with explicit paths and no trailers. Pushes stay held while the pre-push scan
  reports the 5 known findings (`docs/release/owner-push-blocked-2026-12-03.md`).
- **Order:** write the tests before the code they prove.
- **Ownership (no overlaps):**
  - The lead owns `Package.swift`, `RippleClockworkCompiler.swift` (adoption), the generated resource, tuning of
    `PrismCurriculumManifest.standard`'s numbers after the first compile, the API baseline, the READMEs, the documents,
    the Ripple package manifest, every run, pin, tick and commit.
  - Agent A drafts `CurriculumBandFiller.swift` and `CurriculumBandFillerTests.swift` in a scratchpad copy.
  - Agent B drafts `PrismSymphonyCompiler.swift` and `PrismSymphonyCompilerTests.swift` in a scratchpad copy.
  - Agent C drafts `PrismSymphonyCurriculum.swift` (types, standard manifest, 10 authored recipes, encoding, digest,
    load) and `PrismSymphonyCurriculumTests.swift` in a scratchpad copy, against the compiler contract.
- **Fixtures:** recipes in code; the standard seed; a small test-only manifest for refusals and exhaustion. Every
  random draw comes from `SeededRandom` with a derived seed. No placeholder levels. Pins follow the "RECORD" rule.
- **Paths:** `Sim` is `Packages/VisualCore/Sources/VisualCoreSimulation`; `SimTests` is
  `Packages/VisualCore/Tests/VisualCoreSimulationTests`; `Core` is `Packages/ExperiencesRound03/PrismSymphony/Core`;
  `Tests` is `Packages/ExperiencesRound03/PrismSymphony/CoreTests`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI).

## Phase 1: Setup

- [X] T-R03G0303-001 Baseline: VisualCore, `docs/api` and the R03-G03-01/02 Prism files are unchanged since
  R03-G03-02's record (`git diff --exit-code --stat 26cb061d9` over `Packages/VisualCore/Sources`, `docs/api` and
  `Core`); record it as `--name baseline`. Re-read research §0. — Verified 2026-12-03: baseline exit 0: no change since the R03-G03-02 record (26cb061d9) in Packages/VisualCore/Sources, docs/api or PrismSymphony/Core; research §0 re-read

## Phase 2: Foundational — the shared band filler (US5, blocks the compiler)

- [X] T-R03G0303-002 [P] [US5] Write tests first in `SimTests/CurriculumBandFillerTests.swift` (agent A): seeds equal
  `SeedDerivation.derive(seed, index: band·perBand+position)` and `derive(levelSeed, index: k)` (a recording closure);
  the first success ends the attempts; rejections counted per level and summed per band; `exhausted` names the band,
  the global level index and that level's counts; accepted keys and fingerprints join `seen` and the closure sees them;
  output sorted by (order, fingerprint); `attempts` ≤ 0 exhausts at once; shape refusals `vc.curriculum.shape` for
  band < 0, perBand < 1, authored outside 0 … perBand; `authored == perBand` returns an empty fill. — Verified 2026-12-03: host-sim exit 0: CurriculumBandFillerTests 9 tests (seeds from global indices, first success, tally, exhausted level counts, seen, ordering, zero attempts, shape refusals, fully authored band); VisualCoreSimulationTests 490 pass
- [X] T-R03G0303-003 [US5] Write `Sim/CurriculumBandFiller.swift` (agent A) exactly per the contract and research D1,
  with `///` docs (range, cost, determinism). Evidence: `--name host-sim`. — Verified 2026-12-03: host-sim exit 0: CurriculumBandFiller.swift per contract and research D1, documented (check_documented_api PASS)
- [X] T-R03G0303-004 (lead) API baseline (`python3 scripts/check_public_api.py --update`, then `--name api`); the
  VisualCore README VisualCoreSimulation row and a section on the band filler; `check_documented_api.py` on `Sim`. — Verified 2026-12-03: api exit 0: baseline +15 lines, only the filler's declarations; VisualCore README row and section 'Curriculum band filling (R03-G03-03)'; check_documented_api PASS
- [X] T-R03G0303-005 (lead) [US5] Ripple Clockwork adoption: `RippleClockworkCompiler.compileDetailed` calls
  `CurriculumBandFiller.fill` with its candidate (order = move count) and maps `exhausted` to
  `ClockCurriculumError.exhausted`; public API, resource and pins unchanged; `check_package_manifest.py --experience
  r03-g02.ripple-clockwork --write`. Evidence: `--name host-ripple` (`--filter RippleClockworkCoreTests`, the
  per-band byte-equality and pinned digest tests pass unchanged). — Verified 2026-12-03: host-ripple exit 0: RippleClockworkCompiler.compileDetailed fills its generated levels through CurriculumBandFiller (order = moves); 156 Ripple tests pass, per-band byte equality and pinned digest e32f8454 unchanged; package manifest rewritten (PASS)
- [X] T-R03G0303-006 (lead) `Package.swift`: `PrismSymphonyCore` gains
  `resources: [.copy("Resources/PrismSymphonyCurriculum.json")]`. Until the first compile the file holds `{}` in the
  working tree only; this task is committed and ticked together with T-R03G0303-012, which replaces the file. — Verified 2026-12-03: Package.swift gives PrismSymphonyCore resources .copy(Resources/PrismSymphonyCurriculum.json); committed with the generated resource (T-012); host-core loads it via Bundle.module

## Phase 3: User Stories 1 and 3 — a complete catalog of unique, fair levels (P1) 🎯

- [X] T-R03G0303-007 [P] [US1] [US3] Write tests first in `Tests/PrismSymphonyCompilerTests.swift` (agent B):
  - **Construction.** For at least 6 fixed recipes, `level(from:id:budget:)` gives the recipe's prisms, voices,
    junctions and pairs exactly, and the target setting is judged solved.
  - **Generation.** For each of the 5 standard shapes, 40 seeded `generate` draws give recipes inside the shape
    (adjustable count and list lengths, fixed and shared counts, junctions, taught kinds only, fixed roots, pairs)
    whose target sounds every junction and whose fewest-turn start distance lies in the shape's turn range.
  - **Repair.** A fixed ambiguous recipe becomes unique after at most `maxRepairs` added pairs or roots, each within the
    shape's ranges; one that stays ambiguous is rejected `ambiguous`.
  - **Acceptance.** Fixed levels give each reason: `targetFails`, `trivial`, `unsolvable`, `ambiguous`, `outOfBand`,
    `overBudget`, `noContrast`, and an accepted one whose certificate re-checks to 1; on accepted levels with at most
    4,096 settings an in-test brute force with the public judge agrees.
  - **Geometry key and ideas.** The key is equal for two levels differing only in id and starts and different when a
    junction changes; `ideas(_:witness:)` follows the data model's idea-use rules. — Verified 2026-12-03: host-core exit 0: PrismSymphonyCompilerTests (7 constructed recipes and refusals, 5 shapes x 40 draws inside the shape, determinism, repair 4 to 1 solutions and shape limits, each rejection reason, certificate re-check and brute force, duplicates, geometry key, ideas, unfillable band); fingerprint expectation fixed by the lead to the ps-key level
- [X] T-R03G0303-008 [US1] [US3] Write `Core/PrismSymphonyCompiler.swift` (agent B) per the contract and research D2,
  D3: rejection keys exactly `noCandidate`, `invalidLevel`, `targetFails`, `trivial`, `unsolvable`, `undecided`,
  `uncertified`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`; generated levels
  through `CurriculumBandFiller.fill`; `compileBand` uses global level indices so `compile` equals its 5 bands; a
  geometry key repeated across bands throws `exhausted` with `["duplicate": 1]`. Evidence: `--name host-core`. — Verified 2026-12-03: host-core exit 0: PrismSymphonyCompiler.swift (constructive generation D2, repair D3, acceptance order, 13 rejection keys, CurriculumBandFiller for generated levels, per-band compile with global seeds, variety D8)

## Phase 4: User Stories 2, 4 and 5 — the same catalog everywhere, teaching order, refusals (P1, P2)

- [X] T-R03G0303-009 [P] [US2] [US4] [US5] Write tests first in `Tests/PrismSymphonyCurriculumTests.swift` (agent C),
  compiling each band of the standard manifest once per process (a shared static per band) and printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion):
  - **Catalog (SC-001, 003).** 100 entries, 20 per band in band order, ids `ps-001` … `ps-100`; every witness
    verifies with `PrismSymphonyReplay.verify` and turnCount ≤ budget; 0 duplicate fingerprints and geometry keys.
  - **Uniqueness (SC-002).** On all 100 loaded levels the solver's certificate re-checks to 1 with
    `PrismSymphonyReplay.verifyCertificate`; on bands 1–4 an in-test brute force with the public judge and
    `PuzzleValidator.certify` agree.
  - **Digest and resource (SC-004).** The digest equals a pinned constant ("RECORD" until two host runs agree,
    printing `PROBE curriculum-digest <value>`); per band (5 test cases) the fresh band's entries encode equal to the
    resource's; when `VC_WRITE_CURRICULUM` is set, the test writes the fresh full catalog instead of comparing; the
    stored rejection totals equal the sum of the fresh per-band counts; a changed seed changes a generated level and
    not the authored ones.
  - **Teaching (SC-005).** The first 2 entries of each band are the authored recipes in order with their idea and note
    ("note ≤ 80 characters"); no entry uses an idea before its introduction (data model).
  - **Progression (SC-006).** Generated turns non-decreasing within each band; band medians strictly rising.
  - **Variety (FR-011).** Every entry's palette and variety equal `LevelVarietyPlanner.plan` for the level seeds.
  - **Refusals (SC-007).** At least 6 with `r3-g03.curriculum`: shape ranges, failing authored recipes, an id that is
    not a slug, a note of 81 characters, a decoded schema 2, a tampered digest; one test manifest whose band has 1
    attempt fails with `.exhausted` naming the band and rejection counts. Seeds 0 and `UInt64.max` are accepted. — Verified 2026-12-03: host-core exit 0: PrismSymphonyCurriculumTests (catalog, certificate re-check on 100, brute force and certify on 80, per-band byte equality, digest pinned, rejection totals, seed change, teaching, progression, variety, 12 refusals, exhaustion, seed edges); suite 26.2 s
- [X] T-R03G0303-010 [US2] [US4] [US5] Write `Core/PrismSymphonyCurriculum.swift` (agent C): the types of the data
  model ("5 shapes, 10 recipes, slug id", "note ≤ 80 characters", "attempts 1 … 10,000; turns within 1 … 30; slack
  0 … 10"), `PrismCurriculumManifest.standard` (id `prism-symphony`, a fixed 64-bit seed, the band table of
  clarification 2, 10 authored recipes per clarification 3), JSON with sorted keys and LF, the digest of
  clarification 4, `decode` with schema and digest checks, `load()` from `Bundle.module`. — Verified 2026-12-03: host-core exit 0: PrismSymphonyCurriculum.swift (types, standard manifest with 10 authored recipes verified unique, sorted-key JSON, digest, decode, load from Bundle.module)

## Phase 5: Tuning, resource, pins

- [X] T-R03G0303-011 (lead) Run the full compile; where a band is exhausted or its medians do not rise, tune only the
  standard manifest's numbers or authored recipes (never the checks), recording each change in research.md §Tuning.
  Evidence: the rejection totals and `PROBE curriculum-compile-seconds`. — Verified 2026-12-03: first compile: no band exhausted, 336 rejections, medians rising, but band 5 took 49.6 s; band 5 tuned to lists of 5 and turns 6...12 (research Tuning): 275 rejections, medians 2.5/4.0/5.0/6.5/9.0, band 5 24.9 s
- [X] T-R03G0303-012 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the digest,
  and run `--name host-core-r2` (all pass, byte equality holds). — Verified 2026-12-03: resource 87,564 bytes written by VC_WRITE_CURRICULUM; digest d6850559... equal on the write run and a second host run, pinned; host-core exit 0 with the pin asserted and byte equality on all 5 bands

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0303-013 Run `--name core-27` and `--name core-26` (Prism core on iOS 27.2 and 26.5; the loaded digest
  equals the pin) and `--name sim-27` and `--name sim-26` (VisualCoreSimulationTests) (SC-004, 008). — Verified 2026-12-03: core-27 and core-26 exit 0 (Prism core 116 tests each; the loaded resource's digest equals the pin d6850559... on iOS 27.2 and 26.5); sim-27 and sim-26 exit 0 (VisualCoreSimulationTests 494 each)
- [X] T-R03G0303-014 (lead) Run the CI host commands locally: `--name ci-local -- swift test --package-path
  Packages/ExperiencesRound03` and `--name baseline-host -- swift test --package-path Packages/VisualCore`;
  `--name documented-api` over `Core` and `Sim`. — Verified 2026-12-03: ci-local exit 0 (whole ExperiencesRound03: 156, 116, 92, 122 tests, 0 failures); baseline-host exit 0 (whole VisualCore, 0 failures); documented-api exit 0 (Prism) and documented-api-r3 exit 0 (whole round-three package, after naming LevelListCell in the VisualCoreRendering README, a gap left by R03-G02-07)
- [X] T-R03G0303-015 Run the reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-03: reference-1 exit 0 (3 of 3 steps) and reference-2 exit 0 (4 of 4 steps): the seven-step ProjectM reference regression passes
- [X] T-R03G0303-016 Docs: `docs/automatedtesting.md` (the shared band filler, the Prism curriculum resource) and the
  README R03-G03 row; then `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-03: docs exit 0: docs/automatedtesting.md entry (shared band filler and stored JSON value, write-then-pin resource, manifest tuning for the class limit, zsh loop lesson) and Last-updated line; README R03-G03 row (R03-G03-03); validate_docs.py passes
- [X] T-R03G0303-017 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0 (run alone; ledger tree unchanged)
- [X] T-R03G0303-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-03: speckit-converge round 1 appended T-020 (done, host-core-r2 exit 0); round 2 converged, nothing appended; core-27-r2 exit 0 on the final tree (117 tests)

No `[device]` or `[owner]` task applies: the filler, compiler and catalog are pure logic and data.

## Dependencies and parallel work

001 → {002 → 003 (A); 007 → 008 (B); 009 → 010 (C)} in parallel against the contract → 004 → 005 → 006 → 011 → 012
→ 013 … 018. Agents never build or commit. The MVP is User Stories 1 and 3 (a compiled, checked catalog).

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0303-001, 009 | 008, 009, 010, 011 |
| FR-R03G0303-002, 010 | 009, 010, 012, 013 |
| FR-R03G0303-003, 004 | 007, 008, 011 |
| FR-R03G0303-005, 006, 007 | 007, 008, 009 |
| FR-R03G0303-008 | 007, 009, 010 |
| FR-R03G0303-011 | 009, 010 |
| FR-R03G0303-012 | 002, 003, 004, 005, 009, 014 |
| SC-R03G0303-001 … 007 | 007, 009 |
| SC-R03G0303-008 | 005, 013, 014, 015 |

## Phase 7: Implementation amendment

- [X] T-R03G0303-019 (lead) Lift the private level JSON value of `HarmonicHelixCurriculum.swift` and
  `RippleClockworkCurriculum.swift` (and agent C's third copy) into `Sim/StoredJSONValue.swift` with `null`, `///`
  docs, tests in `SimTests/StoredJSONValueTests.swift` and the API baseline; all three curricula use it; Helix's and
  Ripple's per-band byte-equality and pinned digests unchanged; their package manifests rewritten. Evidence:
  `--name host-sim-r2`, `--name host-adopt` (plan §Analysis amendments). — Verified 2026-12-03: host-sim-r2 exit 0 (494 tests incl. StoredJSONValueTests 4); host-adopt exit 0 (Ripple 156, Helix 122: per-band byte equality and pinned digests unchanged); API baseline +1 line; package manifests rewritten

## Phase 8: Convergence

- [X] T-R03G0303-020 In `Tests/PrismSymphonyCurriculumTests.swift`, prove the cross-band duplicate refusal of
  `PrismSymphonyCompiler.compile` with a cheap test manifest (five copies of the band-1 shape; authored recipe 2 a
  copy of recipe 0): `compile` throws `.exhausted(band: 1, level: 20, rejections: ["duplicate": 1])` per
  FR-R03G0303-007 and the contract's compile rule (partial) — Verified 2026-12-03: host-core-r2 exit 0: crossBandDuplicateRefusesTheCatalog (five band-1 shapes, authored recipe 2 = recipe 0) gets .exhausted(band: 1, level: 20, rejections: [duplicate: 1]); Prism core 117 tests in 25.8 s
