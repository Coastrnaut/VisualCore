# Tasks: R03-G02-03 — Ripple Clockwork: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G02-03 --name <check> -- <command>`.
- **Commits:** commit after each task with explicit paths and no trailers. Push at least once per gate, or every 30
  minutes.
- **Order:** write the tests before the code they prove.
- **Ownership (no overlaps):**
  - The lead owns `RippleClockworkSolver.swift` (internal `solveDetailed`), `Package.swift`, the generated resource,
    tuning of `ClockCurriculumManifest.standard`'s numbers after the first compile, CI, the documents, every run, pin,
    tick and commit.
  - Agent A drafts `RippleClockworkCompiler.swift` and `RippleClockworkCompilerTests.swift` in a scratchpad copy.
  - Agent B drafts `RippleClockworkCurriculum.swift` (types, manifest, 10 authored recipes, encoding, digest, load) and
    `RippleClockworkCurriculumTests.swift` in a scratchpad copy, against the compiler contract.
- **Fixtures:** recipes in code; the standard seed; a small test-only manifest for refusals and exhaustion. Every
  random draw comes from `SeededRandom` with a derived seed. No placeholder levels.
- **Paths:** `Core` is `Packages/ExperiencesRound03/RippleClockwork/Core`; `Tests` is
  `Packages/ExperiencesRound03/RippleClockwork/CoreTests`.
- **Test time:** each test class under 30 s on the host (measured, not asserted on CI); a judge with volumes costs
  about 27 ms in a debug build (research D3), so no test judges more than about 1,000 settings in all.

## Phase 1: Setup

- [X] T-R03G0203-001 Baseline: VisualCore and the R03-G02-01/02 files are unchanged since R03-G02-02's record (`git
  diff --stat 9af379de2` over `Packages/VisualCore/Sources`, `docs/api` and `Core` is empty); record it as
  `--name baseline`. No baseline rerun on an unchanged commit. Re-read research §0. — Verified 2026-12-03: baseline exit 0: no change since the R03-G02-02 record (9af379de2) in Packages/VisualCore/Sources, docs/api or RippleClockwork/Core; research §0 re-read

## Phase 2: Foundational

- [X] T-R03G0203-002 (lead) In `Core/RippleClockworkSolver.swift`, count during the existing search the solving
  settings whose cost equals the best cost (reset when a cheaper solving setting is found) and add internal
  `static func solveDetailed(_:start:budget:) throws(ClockSolverError) -> (ClockSolveResult, Int)`; `solve` returns
  its first part. Expected: the R03-G02-02 tests pass unchanged (`--name host-core`); agent A's tests assert the count
  equals an in-test brute force. — Verified 2026-12-03: host-core exit 0: solveDetailed counts solving settings at the minimal cost in the same search; solve delegates; the R03-G02-02 tests pass unchanged
- [X] T-R03G0203-003 (lead) `Package.swift`: `RippleClockworkCore` gains
  `resources: [.copy("Resources/RippleClockworkCurriculum.json")]`. Until the first compile the file holds `{}` in the
  working tree only (so the package builds; `load()` refuses it with `.resource` or `.schema`); this task is committed
  and ticked together with T-R03G0203-009, which replaces the file. — Verified 2026-12-03: Package.swift gives RippleClockworkCore resources .copy(Resources/RippleClockworkCurriculum.json); committed with the generated resource (T-009); host-core-r2 and -r3 load it via Bundle.module

## Phase 3: User Stories 1 and 3 — a complete catalog of unique, fair levels (P1) 🎯

- [X] T-R03G0203-004 [P] [US1] [US3] Write tests first in `Tests/RippleClockworkCompilerTests.swift` (agent A):
  - **Construction.** For at least 6 fixed recipes, `level(from:id:budget:)` places each node at the rounded mean of
    the target's 5 hold-tick positions with radius = ceil(max distance) + margin; node ticks increase with windows
    disjoint; every volume is built from its spec (research D2); the target setting solves (`judge`) when no volume
    grazes it.
  - **Generation.** For each of the 5 standard shapes, 40 seeded `generate` draws give recipes inside the shape
    (gears, dials and steps, selectors and ratio choices, nodes, volumes, setting count ≤ 2,048) whose start cost lies
    in the shape's move range.
  - **Acceptance.** Fixed levels give each reason: `trivial`, `unsolvable`, `targetFails` (a volume over the target),
    `ambiguous` (two settings at the minimal cost), `outOfBand`, `overBudget`, and an accepted one; on accepted levels
    with ≤ 256 settings an in-test brute force with the public judge confirms minimal moves and a single minimal
    solving setting, and `solveDetailed`'s count equals the brute force.
  - **Geometry key and ideas.** The key is equal for two levels differing only in id and starts and different when a
    node moves; `ideas(_:)` follows the data model's feature-use rules. — Verified 2026-12-03: host-core-r2 exit 0: RippleClockworkCompilerTests (construction of 7 recipes, 16 refusals, 5 shapes x 40 draws, acceptance reasons incl. ambiguous and overBudget, brute force on accepted small levels equals solveDetailed, geometry key, ideas)
- [X] T-R03G0203-005 [US1] [US3] Write `Core/RippleClockworkCompiler.swift` (agent A) per the contract and research
  D2, D3: setting count ≤ 2,048; rejection keys exactly `noCandidate`, `invalidLevel`, `targetFails`, `trivial`,
  `unsolvable`, `undecided`, `ambiguous`, `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`;
  `compileBand` uses global level indices for seeds so `compile` equals its 5 bands. Evidence: `--name host-core-r2`. — Verified 2026-12-03: host-core-r2 exit 0: RippleClockworkCompiler.swift (exact construction, seeded generation, acceptance order, per-band compile with global seeds, variety)

## Phase 4: User Stories 2, 4 and 5 — the same catalog everywhere, teaching order, refusals (P1, P2)

- [X] T-R03G0203-006 [P] [US2] [US4] [US5] Write tests first in `Tests/RippleClockworkCurriculumTests.swift` (agent B),
  compiling each band of the standard manifest once per process (a shared static per band) and printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion):
  - **Catalog (SC-001, 003).** 100 entries, 20 per band in band order, ids `rc-001` … `rc-100`; every witness verifies
    with `RippleClockworkReplay.verify` and moves ≤ budget; 0 duplicate fingerprints and geometry keys.
  - **Uniqueness (SC-002).** `solveDetailed`'s minimal count is 1 on all 100 loaded levels; on the 24 levels of spec
    clarification 2 an in-test brute force with the public judge and `PuzzleValidator.certify` with
    `RippleClockworkPuzzle` (`valid`, shortest == moves) agree.
  - **Digest and resource (SC-004).** The digest equals a pinned constant ("RECORD" until two host runs agree,
    printing `PROBE curriculum-digest <value>`); per band (5 test cases), the fresh band's entries encode equal to the
    resource's; when `VC_WRITE_CURRICULUM` is set, the test writes the fresh full catalog there instead of comparing;
    a changed seed changes the first generated recipe of a band and not the authored ones.
  - **Teaching (SC-005).** The first 2 entries of each band are the authored recipes in order with their idea and note
    ("note ≤ 80 chars"); no entry uses a feature before its introduction (data model).
  - **Progression (SC-006).** Generated moves non-decreasing within each band; band medians strictly rising.
  - **Variety (FR-011).** Every entry's palette is one of research D5's 5 palettes and its `glow`, `hueShift` and
    `rippleScale` values lie in the D5 ranges; the variety equals `LevelVarietyPlanner.plan` for the level seeds.
  - **Refusals (SC-007).** At least 6 with `r3-g02.curriculum`: 4 shapes, 9 authored recipes, an id that is not a
    slug, a note of 81 characters, a decoded schema 2, a tampered digest; and one test manifest whose band has 1
    attempt fails with `.exhausted` naming the band and rejection counts. Seeds 0 and `UInt64.max` are accepted by the
    manifest (spec §Edge Cases). — Verified 2026-12-03: host-core-r2 and host-core-r3 exit 0: RippleClockworkCurriculumTests 17 tests (catalog, minimal count on 100, brute force and certify on 24, per-band byte equality, digest pinned, teaching, progression, variety, 9 refusals, exhaustion, seed edges); suite alone 26.7 s
- [X] T-R03G0203-007 [US2] [US4] [US5] Write `Core/RippleClockworkCurriculum.swift` (agent B): the types of the data
  model ("5 shapes, 10 recipes, slug id", "note ≤ 80 chars"), `ClockCurriculumManifest.standard` (id
  `ripple-clockwork`, a fixed 64-bit seed, the band table of clarification 4, 10 authored recipes per clarification
  3), JSON encoding with sorted keys and LF, the digest of clarification 5, `decode` with schema and digest checks,
  `load()` from `Bundle.module`. Evidence: `--name host-core-r3`. — Verified 2026-12-03: host-core-r3 exit 0: RippleClockworkCurriculum.swift (types, standard manifest with 10 authored recipes, sorted-key JSON, digest, decode, load from Bundle.module)

## Phase 5: Tuning, resource, pins

- [X] T-R03G0203-008 (lead) Run the full compile; where a band is exhausted or its medians do not rise, tune only the
  standard manifest's numbers or authored recipes (never the checks), recording each change in research.md §Tuning.
  Evidence: the rejection totals and `PROBE curriculum-compile-seconds`. — Verified 2026-12-03: first full compile: no band exhausted, 133 rejections, medians 4.0/5.5/6.5/7.0/9.0 strictly rising; no tuning needed (research.md tuning record)
- [X] T-R03G0203-009 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the
  digest, and run `--name host-core-r4` (all pass, byte equality holds). — Verified 2026-12-03: resource 103,417 bytes written by VC_WRITE_CURRICULUM; digest e32f8454... equal on the write run and host-core-r2, pinned; host-core-r3 exit 0 with the pin asserted and byte equality

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0203-010 Run `--name core-27` and `--name core-26` (the simulator command of the quickstart); the loaded
  resource's digest equals the pin on both (SC-004, 008). — Verified 2026-12-03: core-27 and core-26 exit 0 (102 tests each); loaded resource digest e32f8454... equal to the pin on iOS 27.2 and 26.5
- [X] T-R03G0203-011 (lead) Confirm the `round03-host-tests` CI job runs the whole package (no filter) and run its
  command locally: `--name ci-local -- swift test --package-path Packages/ExperiencesRound03`. — Verified 2026-12-03: round03-host-tests runs swift test on the whole package (no filter), unchanged; ci-local exit 0 (Ripple Clockwork 102 tests and every other round-three suite pass)
- [X] T-R03G0203-012 VisualCore is unchanged: `--name visualcore-unchanged` (`git diff --exit-code --stat` since the
  gate's first commit over `Packages/VisualCore/Sources`, `Packages/VisualCore/Package.swift` and `docs/api`). Run the
  reference regression in two chunks: `--name reference-1` and `--name reference-2`. — Verified 2026-12-03: visualcore-unchanged exit 0 (git diff since 004637006~1 empty for Packages/VisualCore/Sources, Package.swift and docs/api); reference-1 and reference-2 exit 0
- [X] T-R03G0203-013 Docs: `docs/automatedtesting.md` (the Ripple Clockwork curriculum resource and its per-band
  byte-equality test) and the README R03-G02 row; the Harmonic Helix package manifest is not touched. Then
  `--name docs -- python3 scripts/validate_docs.py`. — Verified 2026-12-03: docs exit 0: docs/automatedtesting.md (per-band curriculum byte check, judge cost lesson) and README R03-G02 row (R03-G02-03) updated; validate_docs.py passes
- [X] T-R03G0203-014 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0 (run alone, 1,028 tests)
- [X] T-R03G0203-015 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-03: speckit-converge run 1 appended T-016 (done, host-core-r4 exit 0); run 2 converged, nothing appended

No `[device]` or `[owner]` task applies: the compiler and catalog are pure logic and data.

## Dependencies and parallel work

001 → 002 → 003 → {004 → 005 (A); 006 → 007 (B, against the contract)} → 008 → 009 → 010 … 015.
Agents A and B run in parallel on disjoint files; neither builds or commits. The MVP is User Stories 1 and 3 (a
compiled, checked catalog).

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0203-001, 009 | 006, 007, 008 |
| FR-R03G0203-002, 010 | 006, 007, 009, 010 |
| FR-R03G0203-003, 004 | 004, 005, 008 |
| FR-R03G0203-005, 006, 007 | 002, 004, 005, 006 |
| FR-R03G0203-008 | 004, 006, 007 |
| FR-R03G0203-011 | 006 (variety), 007 |
| FR-R03G0203-012 | 002, 006, 007, 011, 012 |
| SC-R03G0203-001 … 007 | 004, 006 |
| SC-R03G0203-008 | 006, 010, 011, 012 |

## Phase 7: Convergence

- [X] T-R03G0203-016 In `Tests/RippleClockworkCurriculumTests.swift`, compare the stored resource's `rejections` totals
  with the sum of the per-band fresh rejection counts (`RippleClockworkCompiler.compileDetailed(_:band:)`, shared with
  the per-band compiles, no extra compile) per FR-R03G0203-010 and clarification 1 (partial) — Verified 2026-12-03: host-core-r4 exit 0: rejectionTotalsEqualFreshCompile compares the stored rejection totals with the sum of the five shared per-band compiles (compileDetailed); suite 18 tests in 26.3 s
