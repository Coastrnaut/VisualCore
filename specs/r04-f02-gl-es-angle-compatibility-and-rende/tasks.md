# Tasks: R04-F02 — GL ES / ANGLE compatibility and renderer API audit (Round 4)

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/audit.md](contracts/audit.md), [quickstart.md](quickstart.md)

## Ground rules

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R04-F02 --name <check> -- <command>`. Commit after
  each task with its record (no trailers).
- **Order:** tests come before the code they prove.
- **Agents** draft only their own files, in the scratchpad:
  - A owns `Round4RendererAuditTests.swift`;
  - B owns `scripts/renderer_requirements_round4.py` and its test;
  - C owns the `--probes-per-runtime` change in `scripts/check_renderer_pins.py` and its test.
- **The lead** owns the table, the pin record, the audit document, `scripts/test_scripts.py` and the docs, and does
  every run and commit.
- **Determinism:** probes use fixed geometry and clear colours, with no time and no random input. A seed does not
  apply; the generator reads the fixed catalog.
- **Held runs:** the simulator runs (audit-27/26, rendering-27/26) and reference-2 wait on the owner's Developer Tools
  step (docs/release/owner-devtools-blocked-2026-12-22.md); their tasks stay open until they ran.

## Phase 1: Setup

- [X] T-R04F02-001 Baseline before changes: `--name baseline-public-api -- python3 scripts/check_public_api.py`.
  Research §0 is re-read: the pins and the helper names of `Round3RendererAuditTests`. — Verified 2026-12-23: R04-F02.baseline-public-api exit=0; research §0 re-read (ANGLE 29d1823, projectm d93edd1, Xcode 27.3 27C47, Round 3 helper names)

## Phase 2: Foundational (the table)

- [X] T-R04F02-002 [P] Agent B writes the tests first, in `scripts/tests/test_renderer_requirements_round4.py`.
  Fixture: a five-game mini-catalog with Round 4 ids. The tests assert:
  - the rules produce the expected entries (base four per family; glow pair; stencil, instancing, depth texture);
  - a clarified id missing from the catalog exits 2;
  - an id whose design lacks the feature's word exits 2;
  - `--check` passes on an equal file and fails with a `DIFF` line on an altered minimum;
  - on the real catalog the output has 48 entries, and families and games equal the clarifications' lists. — Verified 2026-12-23: R04-F02.table-tests exit=0 (16 tests: mini-catalog rules, exit 2 cases, --check DIFF, real catalog 48 entries)
- [X] T-R04F02-003 Agent B writes `scripts/renderer_requirements_round4.py`, per contracts/audit.md and data-model.md:
  - "`minimum` whole ≥ 0";
  - no `fallback`;
  - families in catalog order of first appearance;
  - games sorted by id. — Verified 2026-12-23: --write gave 48 entries; R04-F02.table exit=0; tests are collected by scripts/test_scripts.py's _collect_tool_tests, so no TOOLS entry is needed (TOOLS lists governance tools only)

  Then the lead runs `--write`, adds the tool to `scripts/test_scripts.py` TOOLS, and runs
  `--name table -- python3 scripts/renderer_requirements_round4.py --check` and `--name table-tests -- python3 -m
  unittest discover -s scripts/tests -p test_renderer_requirements_round4.py`.

## Phase 3: User Story 1 — Each Round 4 family knows its GPU features are offered (P1) 🎯

- [X] T-R04F02-004 [P] [US1] Agent A writes the tests first, in
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round4RendererAuditTests.swift`, as pure cases with no
  GL host:
  - The decoder refuses each of these before any host exists (≥ 5 needed by SC-R04F02-006): an unknown schema, an
    unknown family, an unknown feature, a negative minimum, a duplicate (family, feature), a foreign or `r03-` game, a
    game under the wrong family, and a fallback on a passing entry.
  - The tracked table decodes with 48 entries and lists all 25 Round 4 ids under their catalog families.
  - The check maps `stencilBits`, `instancedDraw` and `depthTexture` from probe results: passed, failed(0), and
    unanswered when unavailable.
  - The Round 3 keys are mapped by reusing `Round3RendererAuditTests.check`. — Verified 2026-12-24: Round4RendererAuditTests pure cases (invalid tables refused before any host, tracked 48-entry table, three new keys, Round 3 key mapping) passed in audit-27 and audit-26 exit 0
- [X] T-R04F02-005 [US1] In the same file (agent A), on a fresh `RenderHost`:
  - every entry is checked;
  - each failure is printed with its family, feature, minimum and reported value;
  - the test fails on any failed or unanswered entry (FR-R04F02-002, 003). — Verified 2026-12-24: testEveryTableEntryIsAnsweredOnAFreshHost passed on iOS 27.2 and 26.5 (audit-27, audit-26 exit 0)
- [X] T-R04F02-006 [US1] Integration acceptance, held: `--name audit-27` and `--name audit-26`, each running
  `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing VisualCoreRenderingTests/Round4RendererAuditTests
  --only-testing VisualCoreRenderingTests/Round3RendererAuditTests`. Pass criteria:
  - 48 of 48 entries on each runtime;
  - Round 3 unchanged (SC-R04F02-001, 006, 007);
  - each run-check record under 60 s for the class. — Verified 2026-12-24: audit-27 exit 0 (18.2 s) and audit-26 exit 0 (23.5 s); 48 of 48 entries; 16 tests per runtime, Round3RendererAuditTests 7 passed unchanged

## Phase 4: User Story 2 — The pinned toolchain is still the one the audits verified (P1)

- [X] T-R04F02-007 [P] [US2] Agent C writes the tests first, in `scripts/tests/test_check_renderer_pins.py` (existing
  tests kept):
  - without the option, an audit with 14 lines per runtime passes as before;
  - `--probes-per-runtime 32` passes for 32 lines and fails for 31, naming the runtime and both counts;
  - `--probes-per-runtime 0` exits 2. — Verified 2026-12-23: R04-F02.pins-tests exit=0 (27 tests: 16 kept, 11 new for --probes-per-runtime and --expect-diff)
- [X] T-R04F02-008 [US2] Agent C adds `--probes-per-runtime N` (default 14) to `scripts/check_renderer_pins.py`, with
  its messages otherwise unchanged. The lead writes `docs/architecture/renderer-pins-round4.json` from research §0 and
  runs:
  - `--name pins -- python3 scripts/check_renderer_pins.py --pins docs/architecture/renderer-pins-round4.json`
    (0 differences);
  - `--name pins-round3 -- python3 scripts/check_renderer_pins.py --pins
    docs/architecture/renderer-pins-round3.json`, expected exit 1 with only the Xcode `DIFF`. This counterexample 3 is
    recorded with its exit code read, not ticked as a pass;
  - `--name pins-tests -- python3 -m unittest discover -s scripts/tests -p test_check_renderer_pins.py`
    (SC-R04F02-002). — Verified 2026-12-23: R04-F02.pins exit=0 (0 differences on Xcode 27.3 27C47); R04-F02.pins-round3 exit=0 (expected DIFF xcode.version and xcode.build only); pins-tests exit=0

## Phase 5: User Story 3 — Real GL frames prove the Round 4 features draw (P1)

- [X] T-R04F02-009 [US3] Agent A writes, in `Round4RendererAuditTests.swift`, the three raw-GL probes per
  contracts/audit.md and plan "Numeric stability":
  - `stencil` uses `GL_DEPTH24_STENCIL8`. The inside of the mask must be the draw colour and the outside the clear
    colour; `GL_FRAMEBUFFER_ATTACHMENT_STENCIL_SIZE` must be ≥ 8.
  - `instancing` draws 4 instances with divisor 1. The 4 quadrant centres must be the draw colour and the target
    centre the clear colour.
  - `depthTexture` uses `GL_DEPTH_COMPONENT24` with a second sampling pass. The centre's red byte must be 64 ± 2. — Verified 2026-12-24: stencil, instancing and depthTexture probes drew and logged PROBE lines on both runtimes (audit-27, audit-26 exit 0)

  Common rules:
  - GL objects are deleted in `defer`.
  - Every probe is wrapped in Round 3's `withRetry`.
  - The test runs the 32 probe parts by family (Round 3's four probes plus these three).
  - Each passed part attaches its frame and prints its `PROBE` line through Round 3's `frame`.
- [X] T-R04F02-010 [US3] A forced-unavailable case: the stencil probe gets a stub report of 0 stencil bits. It reports
  unavailable, writes no frame and prints no `PROBE` line (FR-R04F02-007, SC-R04F02-004). — Verified 2026-12-24: testAStencilReaderReportingZeroIsUnavailableAndWritesNoFrame passed on both runtimes
- [X] T-R04F02-011 [US3] Integration acceptance, held: the audit-27 and audit-26 logs show 32 `PROBE` lines each
  (SC-R04F02-003). — Verified 2026-12-24: 46 PROBE lines per runtime log = 32 Round 4 + 14 Round 3; the 32 copied into the audit; audit-doc-4 exit 0 with --probes-per-runtime 32

## Phase 6: User Story 4 — Every shader the round starts from compiles on both runtimes (P2)

- [X] T-R04F02-012 [US4] Held: `--name rendering-27` and `--name rendering-26` run the full VisualCoreRendering package
  tests, the shader compile tests included. The audit lists their counts (SC-R04F02-005). — Verified 2026-12-24: rendering-27 and rendering-26 exit 0 (7 bundles, 775 tests each, VisualCoreRenderingTests 315 with 33 shader tests)

## Phase 7: User Story 5 — API compatible, the audit is the single record (P2)

- [X] T-R04F02-013 [US5] The lead writes `docs/architecture/renderer-audit-round4.md` (FR-R04F02-010). It holds:
  - the pins and the table summary;
  - per-runtime results and the `PROBE` lines copied from the logs;
  - the shader test counts;
  - the Round 3 Xcode difference;
  - the framework findings with their fallbacks and the gap verdict;
  - links to R03-F02 and R02-F02. — Verified 2026-12-24: docs/architecture/renderer-audit-round4.md written from the logs; audit-doc-4 exit 0

  Then `--name audit-doc -- python3 scripts/check_renderer_pins.py --pins docs/architecture/renderer-pins-round4.json
  --audit docs/architecture/renderer-audit-round4.md --probes-per-runtime 32` (SC-R04F02-008). The document is held
  until the simulator logs exist.
- [X] T-R04F02-014 [US5] `--name public-api -- python3 scripts/check_public_api.py` must show no baseline change
  (SC-R04F02-007). — Verified 2026-12-23: R04-F02.public-api exit=0 (baseline unchanged)

## Phase 8: Regression, documentation and close

- [X] T-R04F02-015 Reference regression chunk 1 (`--name reference-1`). — Verified 2026-12-23: R04-F02.reference-1 exit=0
- [X] T-R04F02-016 Reference regression chunk 2 (`--name reference-2`), held by the owner's Developer Tools step. — Verified 2026-12-24: R04-F02.reference-2 exit 0 after the owner enabled Developer Tools
- [X] T-R04F02-017 Script tests, run alone: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-23: R04-F02.script-tests-a, -b, -c exit=0 (one combined run timed out at the 540 s limit and was split like R03-G25-01)
- [X] T-R04F02-018 Docs: an R04-F02 entry in `docs/automatedtesting.md` and README; then
  `--name docs -- python3 scripts/validate_autocreator.py`. — Verified 2026-12-23: docs/automatedtesting.md R04-F02 entry and README row; R04-F02.docs-2 exit=0
- [ ] T-R04F02-019 {device} After ImplementationLock-100: the requirement check and the probes on D1, D2 and D3. Their
  device values go into the device campaign (evidence ids: the DEV1/DEV2/DEV3 rows of the round).
- [X] T-R04F02-020 Run `/speckit-converge` and `/speckit-implement` until nothing is appended. Then run catalog, and
  seal and record the gate, or block it on the owner's Developer Tools step while simulator tasks stay open. — Verified 2026-12-24: converge found no gaps (nothing appended; T-019 stays a device task); catalog-2 exit 0 last

## Dependencies and parallel work

- **Order:** 001 → {002 (B), 004 (A), 007 (C)} → 003, 005, 008 → 009 → 010 → {006, 011, 012 held} → 013 →
  014 … 018 → 020. Task 019 stays open.
- **Parallel:** agents A, B and C touch disjoint files.
- **MVP:** US1, US2 and US3.

Coverage of the requirements:

| Requirement | Tasks |
|---|---|
| FR-R04F02-001 | 002, 003 |
| FR-R04F02-002 | 004, 005 |
| FR-R04F02-003 | 005, 006 |
| FR-R04F02-004 | 007, 008 |
| FR-R04F02-005 | 009, 011 |
| FR-R04F02-006 | 009 |
| FR-R04F02-007 | 010 |
| FR-R04F02-008 | 012 |
| FR-R04F02-009 | 004 |
| FR-R04F02-010 | 013 |
| FR-R04F02-011 | 013 |
| FR-R04F02-012 | 014, 015, 016 |

## Analyze amendments (2026-12-23)

These five amendments bind the tasks above.

- **A1 (T-009):** `Round3RendererAuditTests.frame` takes Round 3's four-case `Probe` enum. Round 4 therefore defines:
  - its own `Part` enum, with the 7 parts;
  - a `frame4(family:part:runtime:outcome:)` that builds the same attachment and `PROBE` line format from Round 3's
    `familyKey`, `sha256` and `size`.
- **A2 (T-004):** `Round3RendererAuditTests.check` is bound to Round 3's `Entry` and `Feature`. Round 4 has its own
  `check` with the same mapping for the six Round 3 keys plus the three new ones. It reuses `CheckResult` and
  `probeValue`.
- **A3 (plan):** `runProbes` and `probesNeeded` are bound to Round 3's table. Round 4 has its own runner. It reuses
  the four probe bodies (`depthProbe`, `additiveProbe`, `halfFloatProbe`, `twoDrawBuffersProbe`), `withRetry` and the
  `vertex`, `fragment` and `twoOutputs` shader sources.
- **A4 (T-008):** the Round 3 record exits 1 against this machine by design: the tool prints `DIFF xcode.version`
  and `DIFF xcode.build`. The run is recorded as a passing run-check through a small checker that the lead adds to
  `scripts/check_renderer_pins.py` as an option, `--expect-diff ITEM` (repeatable). With the option, the tool exits 0
  exactly when the differences are the named items. Agent C writes it with T-008, with tests: the named items give
  exit 0; one more or one fewer gives exit 1.

  The run is `--name pins-round3 -- python3 scripts/check_renderer_pins.py --pins
  docs/architecture/renderer-pins-round3.json --expect-diff xcode.version --expect-diff xcode.build`.
- **A5 (T-010):** the stencil probe takes an injectable stencil-size reader (the default reads
  `GL_FRAMEBUFFER_ATTACHMENT_STENCIL_SIZE`). A reader returning 0 makes the probe unavailable, with no frame and no
  `PROBE` line.
