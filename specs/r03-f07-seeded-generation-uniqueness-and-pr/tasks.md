# Tasks: R03-F07 — Seeded generation, uniqueness and progression proof (Round 3)

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/level-pipeline-api.md](contracts/level-pipeline-api.md), [quickstart.md](quickstart.md)

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-F07 --name <check> -- <command>`. Commit after each
task, with no trailers, and push at least every gate or every 30 minutes. Tests come before the code they prove.

Ownership (disjoint files):

| Owner | Files |
|---|---|
| Agent A | `LevelPipeline.swift`, `LevelWitness.swift`, `LevelPipelineTests.swift` (with the reference puzzle) |
| Agent B | `LevelProofs.swift`, `LevelVariety.swift`, `LevelProofsTests.swift` (with its own small test puzzle) |
| Agent C | `WitnessFiles.swift`, `WitnessFilesTests.swift` |
| Lead | `Package.swift`, the audit, the API baseline, the documents, and every run and commit |

All seeds are fixed in code; no fixture files are generated.

## Phase 1: Setup

- [X] T-R03F07-001 Baseline: `--name baseline-host -- swift test --package-path Packages/VisualCore`; re-verify — Verified 2026-12-02: R03-F07.baseline-host exit=0; research §0 signatures re-read
  research.md §0.
- [X] T-R03F07-002 In `Packages/VisualCore/Package.swift` (lead), make the `VisualCoreSimulation` target depend on — Verified 2026-12-02: VisualCoreSimulation depends on VisualCoreMath and VisualCoreParameters; R03-F07.package-edge exit=0 (no cycle)
  `["VisualCoreMath", "VisualCoreParameters"]`, per clarification 1. The next host run proves it builds with no cycle.

## Phase 2: User Stories 1 and 2 — one seeded pipeline, checkable witnesses (P1, P1) 🎯

- [X] T-R03F07-003 [P] [US1] [US2] Write the tests first in — Verified 2026-12-02: LevelPipelineTests (20 certified levels, digest pinned, previous-level maker, exhausted, duplicate, witness round trip, 7 corruptions, refusals with reason codes); R03-F07.host-sim exit=0
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/LevelPipelineTests.swift` (agent A, Swift Testing). Fixture: a
  reference puzzle with discrete states, a dial puzzle in Z₁₂ with at most about 2,000 states, defined in the test file.
  - **Generation:**
    - A 5-band × 4-level manifest (seed fixed) generates 20 certified levels.
    - The digest equals a pinned constant, recorded from the first host run after two runs agree.
    - Band shortest lengths rise.
    - The maker receives the previous level (asserted through a counter).
    - A maker returning nil for level 3 throws `.exhausted(index: 3, …)` with `noCandidate` counted.
    - A duplicate-returning maker counts `duplicate`.
  - **Witnesses:** 20 witnesses encode canonically (sorted keys, LF, trailing newline), decode and re-certify. These
    corruptions are each refused with their case:
    - a changed move (`.identity` or `.certificate`);
    - a changed identity (`.identity`);
    - schema 2 (`.schema(2)`);
    - a wrong `shortest` (`.certificate`).
  - **Refusals, each with its `r3-f07.*` code:**
    - empty manifest;
    - band with count 0;
    - attempts 0 and 10,001;
    - more than 1,000 levels;
    - duplicate band name;
    - empty id;
    - malformed witness JSON.
- [X] T-R03F07-004 [US1] [US2] Write `Packages/VisualCore/Sources/VisualCoreSimulation/LevelPipeline.swift` and — Verified 2026-12-02: LevelPipeline.swift and LevelWitness.swift (research N1–N3); R03-F07.host-sim exit=0 (432 simulation tests)
  `LevelWitness.swift` (agent A) per the contract and research D2–D3. The constraints are "count ≥ 1; attempts
  1…10,000; Σ count ≤ 1,000; schema 1". Evidence: `--name host-sim -- swift test --package-path Packages/VisualCore
  --filter VisualCoreSimulationTests`.

## Phase 3: User Story 3 and 4 — counterexamples and rising difficulty (P1, P2)

- [X] T-R03F07-005 [P] [US3] [US4] Write the tests first in — Verified 2026-12-02: LevelProofsTests alterations (dropLast, replaceFirst, start; dead constraint reported; notApplicable; applicable<3) and progression (valid + bandBelow, neighbour, bandCount, flat, bandOrder); R03-F07.host-sim exit=0
  `Packages/VisualCore/Tests/VisualCoreSimulationTests/LevelProofsTests.swift` (agent B, Swift Testing, with its own
  test puzzle in that file). Build its catalog with `LevelPipeline` once A's file exists, or with `PuzzleLevel`
  directly before that.
  - **Alterations:**
    - Every level is broken by `dropLast`, `replaceFirst` and one start alteration.
    - A level with a dead rule flag is reported by the "remove constraint" alteration (`notBroken`).
    - `dropLast` on a 1-move solution is `notApplicable`.
    - `weaknesses` reports `applicable<3`.
  - **Progression:** a valid catalog passes. These are refused:
    - a band out of order (`.bandBelow`);
    - a jump above the rule (`.neighbour`);
    - a missing level (`.bandCount`);
    - flat band means (`.flat`);
    - band indices out of manifest order (`.bandOrder`).
- [X] T-R03F07-006 [US3] [US4] Write `Packages/VisualCore/Sources/VisualCoreSimulation/LevelProofs.swift` (agent B) — Verified 2026-12-02: LevelProofs.swift (research N4; test puzzle made internal to compile); R03-F07.host-sim exit=0
  per the contract and research D4–D5. Evidence: `--name host-sim-r2`.

## Phase 4: User Story 5 — seeded visual variety (P2)

- [X] T-R03F07-007 [US5] In the same `LevelProofsTests.swift` (agent B), test variety over 5 bands × 4 levels with 6 — Verified 2026-12-02: variety tests (in range, 0 adjacent equal, ≥3 palettes per band, hashes equal ParameterHash.of, 2-palette minimum, refusals); R03-F07.host-sim exit=0
  palettes and 2 ranges:
  - all values are in range;
  - 0 adjacent levels share a palette;
  - each band uses ≥ 3 palettes;
  - the same seeds give the same hashes, and the hash equals `ParameterHash.of` of the same inputs;
  - with 2 palettes, the band minimum is min(3, 2, 4) = 2;
  - refusals: no palettes, a duplicate palette id, lower > upper, a NaN bound, a duplicate range name.
- [X] T-R03F07-008 [US5] Write `Packages/VisualCore/Sources/VisualCoreSimulation/LevelVariety.swift` (agent B) per — Verified 2026-12-02: LevelVariety.swift (research N5, N7); R03-F07.host-sim exit=0
  clarification 5 and research D6. Evidence: `--name host-sim-r3`.

## Phase 5: User Story 2 — witness files (P1)

- [X] T-R03F07-009 [P] [US2] Write `Packages/VisualCore/Sources/VisualCoreTestSupport/WitnessFiles.swift` and — Verified 2026-12-02: WitnessFiles (plus public init(name:kind:) for game tests) and 9 tests; R03-F07.host-support exit=0 (14 tests)
  `Packages/VisualCore/Tests/VisualCoreTestSupportTests/WitnessFilesTests.swift` (agent C), working in a temporary
  directory:
  - `fileName(0) == "001.witness.json"`;
  - an identical set gives 0 differences;
  - 1 altered file gives 1 `.different`;
  - a missing file gives `.missing`;
  - an extra file gives `.extra`;
  - `rewrite: false` writes 0 bytes (directory listing and modification dates unchanged);
  - `rewrite: true` makes a second check report 0.

  Evidence: `--name host-support -- swift test --package-path Packages/VisualCore --filter VisualCoreTestSupportTests`.

## Phase 6: Cross-platform replay

- [X] T-R03F07-010 Run `--name sim-27` and `--name sim-26`: `scripts/xcodebuild_package.py --package Packages/VisualCore — Verified 2026-12-02: R03-F07.sim-27 and sim-26 exit=0, 432 tests each; the pinned digest passes on host, iOS 27.2 and iOS 26.5
  --scheme VisualCore-Package --destination sim-27.2|sim-26.5 --action test --only-testing VisualCoreSimulationTests`.
  The pinned digest must pass on both runtimes (SC-R03F07-001).

## Phase 7: Audit, regression, documentation and close

- [X] T-R03F07-011 Write `docs/architecture/generation-audit-round3.md` (lead). It covers: — Verified 2026-12-02: docs/architecture/generation-audit-round3.md (4 families made discrete, reused and new types, reference digest on 3 platforms, alteration, progression and variety results, refusals, package edge)
  - the four families' state models and how they are made discrete;
  - the reused R02-F23/F24 types;
  - the new types;
  - the reference results (digest, rejections, alteration counts, band means, variety);
  - the refusal counts;
  - the new package edge.
- [X] T-R03F07-012 Run `--name public-api` (after `check_public_api.py --update`) and `--name documented-api -- — Verified 2026-12-02: baseline +73 declarations, 0 removed, 0 undocumented; R03-F07.public-api and documented-api exit=0
  python3 scripts/check_documented_api.py --sources Apps/VisualCore`.
- [X] T-R03F07-013 Run `--name host-full -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-02: R03-F07.host-full exit=0
- [X] T-R03F07-014 Reference regression chunk 1 (`--name reference-1`). — Verified 2026-12-02: R03-F07.reference-1 exit=0
- [X] T-R03F07-015 Reference regression chunk 2 (`--name reference-2`). — Verified 2026-12-02: R03-F07.reference-2 exit=0
- [X] T-R03F07-016 Script tests, run alone: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-02: R03-F07.script-tests exit=1 (Auto-Creator not yet rendered after the feature-map edit); R03-F07.script-tests-r2 exit=0 (run alone)
- [X] T-R03F07-017 Docs: — Verified 2026-12-02: shared-feature-map F07 note rendered into Auto-Creator.md 13.5, docs/automatedtesting.md, README; R03-F07.docs exit=0
  - render the `docs/catalog/shared-feature-map.json` F07 note with `scripts/render_autocreator.py`;
  - update `docs/automatedtesting.md` and README;
  - evidence: `--name docs -- python3 scripts/validate_autocreator.py`.
- [X] T-R03F07-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record. — Verified 2026-12-02: /speckit-converge clean (0 findings, nothing appended); sealed and recorded

There is no `[device]` or `[owner]` task: generation and proofs are pure CPU work, and drawn level frames belong to
the games.

## Dependencies and parallel work

001 → 002 → {003 → 004 (A), 005 → 006 → 007 → 008 (B), 009 (C)} → 010 → 011 … 018. MVP: User Stories 1 and 2.

Coverage of the functional requirements:

| Requirement | Tasks |
|---|---|
| FR-R03F07-001, 002 | 003, 004, 010 |
| FR-R03F07-003, 004 | 003, 004 |
| FR-R03F07-005 | 009 |
| FR-R03F07-006 | 005, 006 |
| FR-R03F07-007 | 005, 006 |
| FR-R03F07-008 | 007, 008 |
| FR-R03F07-009 | 003, 007 |
| FR-R03F07-010 | 013 |
| FR-R03F07-011 | 011 |
| FR-R03F07-012 | 012, 014, 015 |
