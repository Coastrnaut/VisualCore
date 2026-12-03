# Tasks: R03-G01-03 — Harmonic Helix: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G01-03 --name <check> -- <command>`.
- **Commits:** commit after each task, with no trailers. Push at least once per gate, or every 30 minutes.
- **Order:** write the tests before the code they prove.
- **Ownership (no overlaps):**
  - The lead owns `HarmonicHelixSolver.swift` (internal `solveDetailed`), `Package.swift`, the generated resource,
    tuning of `HelixCurriculumManifest.standard`'s numbers after the first compile, CI, the documents, every run and
    every commit.
  - Agent A drafts `HarmonicHelixCompiler.swift` and `HarmonicHelixCompilerTests.swift`.
  - Agent B drafts `HarmonicHelixCurriculum.swift` (types, manifest, 10 authored recipes, encoding, digest, load) and
    `HarmonicHelixCurriculumTests.swift`, against the compiler contract.
- **Fixtures:** recipes in code; the standard seed; a small test-only manifest for refusals and exhaustion. Every
  random draw comes from `SeededRandom` with a derived seed.
- **Paths:** `Core` is `Packages/ExperiencesRound03/HarmonicHelix/Core`; `Tests` is
  `Packages/ExperiencesRound03/HarmonicHelix/CoreTests`.

## Phase 1: Setup

- [X] T-R03G0103-001 Baseline: VisualCore is unchanged since R03-G01-02; ExperiencesRound03 is at R03-G01-02's — Verified 2026-12-03: VisualCore untouched; ExperiencesRound03 at R03-G01-02 record (host-core-r4, core-27/26 exit 0); research §0 re-read
  recorded commit (host-core-r4, core-27/26 exit 0). No baseline rerun on an unchanged commit. Re-read research §0.

## Phase 2: Foundational

- [X] T-R03G0103-002 (lead) In `Core/HarmonicHelixSolver.swift`, extend the private per-spiral search to count the — Verified 2026-12-03: solveDetailed with per-spiral ties from the same enumeration; solve delegates; R03-G01-03.host-core exit=0 (52 tests unchanged)
  solving settings at the best distance (`ties`) and add internal `static func solveDetailed(_:start:budget:) throws(
  HarmonicHelixSolverError) -> (HelixSolveResult, [Int])`; `solve` returns its first part. Expected: the R03-G01-02
  tests pass unchanged (`--name host-core`); agent A's tests assert ties equal an in-test brute force.
- [X] T-R03G0103-003 (lead) `Package.swift`: `HarmonicHelixCore` gains — Verified 2026-12-03: resources .copy of the curriculum JSON; host-core-r5 exit 0 loads it via Bundle.module
  `resources: [.copy("Resources/HarmonicHelixCurriculum.json")]`. The file starts empty and is replaced by the first
  compile (T-R03G0103-009) before any task that depends on it is ticked.

## Phase 3: User Stories 1 and 3 — a complete catalog of unique, fair levels (P1) 🎯

- [X] T-R03G0103-004 [P] [US1] [US3] Write tests first in `Tests/HarmonicHelixCompilerTests.swift` (agent A): — Verified 2026-12-03: HarmonicHelixCompilerTests pass in host-core-r5 (exit 0, 77 tests)
  - **Construction.** For at least 6 fixed recipes, `level(from:id:budget:)` places each ring at the rounded mean of
    the target's sample over the 6 hold ticks, with radius = ceil(max distance) + margin; every volume keeps radius +
    64 clearance from the target at every tick; the target setting solves (`judge`).
  - **Generation.** For each of the 5 standard shapes, 50 seeded `generate` draws give recipes inside the shape
    (spirals, dials, steps with per-spiral product ≤ 256, rings, volumes, spin, harmonics, 32 samples).
  - **Acceptance.** Fixed levels give each reason: `trivial`, `unsolvable`, `targetFails` (a volume over the target),
    `ambiguous` (a symmetric level), `outOfBand`, and an accepted one; on every accepted level with ≤ 65,536 settings
    an in-test brute force confirms minimal moves and a single minimal solving setting; `solveDetailed`'s ties equal
    the brute force.
  - **Geometry key.** Equal for two levels differing only in id and starts; different when one ring moves.
- [X] T-R03G0103-005 [US1] [US3] Write `Core/HarmonicHelixCompiler.swift` (agent A) per the contract and research D2, — Verified 2026-12-03: HarmonicHelixCompiler.swift; host-core-r5 exit 0; frequencies tuned to {512, 768, 1,024} (research D3)
  D3: "per spiral, the product of its dials' steps is at most 256"; ring margin and clearance as stated; rejection
  keys exactly `noCandidate`, `invalidLevel`, `trivial`, `unsolvable`, `undecided`, `targetFails`, `ambiguous`,
  `outOfBand`, `overBudget`, `noContrast`, `unverified`, `duplicate`. Evidence: `--name host-core-r2`.

## Phase 4: User Stories 2, 4 and 5 — the same catalog everywhere, teaching order, refusals (P1, P2)

- [X] T-R03G0103-006 [P] [US2] [US4] [US5] Write tests first in `Tests/HarmonicHelixCurriculumTests.swift` (agent — Verified 2026-12-03: HarmonicHelixCurriculumTests pass in host-core-r5; per-spiral brute force on all, full on <= 4,096 settings (SC-002)
  B), compiling the standard manifest once per process (a shared static) and printing
  `PROBE curriculum-compile-seconds <s>` (no wall-clock assertion):
  - **Catalog (SC-001, 003).** 100 entries, 20 per band in band order, ids `hh-001` … `hh-100`; every witness verifies
    with `HarmonicHelixReplay.verify` and moves ≤ budget; 0 duplicate fingerprints and geometry keys.
  - **Uniqueness (SC-002).** Brute force on every level with ≤ 65,536 settings; `solveDetailed` ties all 1 on the rest;
    `PuzzleValidator.certify` with the level's own `HarmonicHelixPuzzle` gives `valid` (shortest == moves) on every
    level with ≤ 4,096 settings (clarification 2).
  - **Digest and resource (SC-004).** The digest equals a pinned constant ("RECORD" until two host runs agree, printing
    `PROBE curriculum-digest <value>`); `encoded()` of the fresh compile equals the bytes of `HelixCurriculum.load()`'s
    resource; when `VC_WRITE_CURRICULUM` is set, the test writes the fresh bytes there instead of comparing; a
    changed seed changes the generated levels and not the authored ones (a 2-band test manifest).
  - **Teaching (SC-005).** The first 2 entries of each band are the authored recipes in order with their idea and note
    (note ≤ 80 characters); no entry uses a feature before its introduction (spec FR-008 definitions).
  - **Progression (SC-006).** Generated moves non-decreasing within each band; band medians strictly rising.
  - **Refusals (SC-007).** At least 6 with `r3-g01.curriculum`: 4 shapes, 9 authored recipes, an id that is not a
    slug, a note of 81 characters, a decoded schema 2, a tampered digest; and one test manifest whose band has 1
    attempt fails with `.exhausted` naming the band and rejection counts.
- [X] T-R03G0103-007 [US2] [US4] [US5] Write `Core/HarmonicHelixCurriculum.swift` (agent B): the types of the data model — Verified 2026-12-03: HarmonicHelixCurriculum.swift; host-core-r5 exit 0 (load 0.16 s)
  ("note ≤ 80 chars", "5 shapes, 10 recipes, slug id"), `HelixCurriculumManifest.standard` (id `harmonic-helix`, seed
  `0x48484C5843555252`, the band table, 10 authored recipes per clarification 3), JSON encoding with sorted keys and
  LF, the digest of FR-010, `decode` with schema and digest checks, `load()` from `Bundle.module`. Evidence:
  `--name host-core-r3`.

## Phase 5: Tuning, resource, pins

- [X] T-R03G0103-008 (lead) Run the full compile; where a band is exhausted or its medians do not rise, tune only — Verified 2026-12-03: full compile 11.6-13.8 s, no band exhausted, medians 3.5/8.0/11.5/15.5/20.5 (host-core-r3/r4 PROBE; research tuning record)
  the standard manifest's numbers or authored recipes (never the checks), recording each change in research.md
  §Tuning. Evidence: the rejection totals and `PROBE curriculum-compile-seconds`.
- [X] T-R03G0103-009 (lead) Generate the resource with `VC_WRITE_CURRICULUM`, run the host tests twice, pin the digest, — Verified 2026-12-03: resource 162,102 bytes from VC_WRITE_CURRICULUM; digest de1d4917… equal in r2-r4, pinned; host-core-r5 exit 0 with byte equality
  and run `--name host-core-r4` (all pass, byte equality holds).

## Phase 6: Platforms, CI, regression and close

- [X] T-R03G0103-010 Run `--name core-27` and `--name core-26` (the simulator command of the quickstart); the loaded — Verified 2026-12-03: core-27 and core-26 exit 0, 77 tests each, digest de1d4917… equal to the host, load 0.12-0.13 s
  resource's digest equals the pin on both (SC-004, 008).
- [X] T-R03G0103-011 Run the CI command locally: `--name ci-local -- swift test --package-path — Verified 2026-12-03: ci-local exit 0, 77 tests in 61.7 s
  Packages/ExperiencesRound03`.
- [X] T-R03G0103-012 VisualCore is unchanged. Run the reference regression in two chunks: `--name reference-1` and — Verified 2026-12-03: reference-1 and reference-2 exit 0; VisualCore unchanged
  `--name reference-2`.
- [X] T-R03G0103-013 Docs: `docs/automatedtesting.md` (the curriculum resource and its regeneration switch) and the — Verified 2026-12-03: README R03-G01 row and automatedtesting bullet (stored curriculum resource, VC_WRITE_CURRICULUM); docs exit 0
  README R03-G01 row. Run `render_autocreator.py`, then `--name docs`.
- [X] T-R03G0103-014 Run the script tests on their own: `--name script-tests`. — Verified 2026-12-03: script-tests exit 0, run alone
- [X] T-R03G0103-015 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then seal and record. — Verified 2026-12-03: converge found nothing to append on the first run; sealed and recorded

No `[device]` or `[owner]` task applies: the compiler and catalog are pure logic and data.

## Dependencies and parallel work

001 → 002 → 003 → {004 → 005 (A); 006 → 007 (B, against the contract)} → 008 → 009 → 010 … 015.
The MVP is User Stories 1 and 3 (a compiled, checked catalog).

Coverage:

| Requirements | Tasks |
|---|---|
| FR-R03G0103-001, 009 | 006, 007, 008 |
| FR-R03G0103-002, 010 | 006, 007, 009, 010 |
| FR-R03G0103-003, 004 | 004, 005, 008 |
| FR-R03G0103-005, 006, 007 | 002, 004, 005, 006 |
| FR-R03G0103-008 | 006, 007 |
| FR-R03G0103-011 | 006, 007 |
| FR-R03G0103-012 | 002, 006, 007, 011, 012 |
| SC-R03G0103-001 … 007 | 004, 006 |
| SC-R03G0103-008 | 006, 010, 011, 012 |
