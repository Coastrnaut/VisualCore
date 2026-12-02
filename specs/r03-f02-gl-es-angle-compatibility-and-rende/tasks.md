# Tasks: R03-F02 — GL ES / ANGLE compatibility and renderer API audit (Round 3)

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/audit.md](contracts/audit.md), [quickstart.md](quickstart.md)

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-F02 --name <check> -- <command>`. Commit after each
task with its record (no trailers). Tests come before the code they prove. Agents draft only their own files in isolated
copies: agent A owns `Round3RendererAuditTests.swift`; agent B owns `scripts/check_renderer_pins.py`, its test and the
pin record. The lead owns the requirement table, the audit document, `scripts/test_scripts.py`, every run and commit.
The probes are deterministic: fixed geometry and clear colours, no time and no random input (seed not applicable; the
table check reads the fixed tracked JSON).

## Phase 1: Setup

- [X] T-R03F02-001 Baselines before changes: `--name baseline-rendering-27 -- python3 scripts/xcodebuild_package.py — Verified 2026-12-01: R03-F02.baseline-rendering-27 and R03-F02.baseline-public-api exit=0; research §0 pins re-read (ANGLE 29d1823, projectm d93edd1, Xcode 27.2 27B52)
  --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test`
  and `--name baseline-public-api -- python3 scripts/check_public_api.py`; research.md §0 re-verified.

## Phase 2: Foundational (the requirement table)

- [X] T-R03F02-002 Write `docs/architecture/renderer-requirements-round3.json` (schema 1) from the catalog (lead): for — Verified 2026-12-01: docs/architecture/renderer-requirements-round3.json: 22 entries (4 families; drawBuffers and halfFloatTarget for the 20 emissive games); cross-check in T-R03F02-003
  each of the four families, `depthTarget` 1, `additiveBlend` 1, `fragmentHighp` 23, `textureSize` 2048, and for the
  20 games whose design names emission, glow or bloom `halfFloatTarget` 1 and `drawBuffers` 2; `games` lists exactly the
  catalog ids of that family; "`minimum` whole ≥ 0"; no `fallback` (none needed yet). A one-off check that every Round 3
  id appears under its catalog family is part of T-R03F02-003.

## Phase 3: User Story 1 — Each Round 3 family knows its GPU features are offered (P1) 🎯

- [X] T-R03F02-003 [P] [US1] Tests first in — Verified 2026-12-01: decoder and 7 invalid-table cases (refused before any host), tracked table covers all 25 Round 3 ids; pure check tests pass
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round3RendererAuditTests.swift` (agent A): the table
  decoder refuses an unknown schema, family, feature, a negative minimum, a duplicate (family, feature) and a foreign
  game id (6 cases; SC-R03F02-006 needs at least 4) before any host exists; the tracked table decodes and lists all 25
  Round 3 ids under their catalog families; the check maps `textureSize`, `drawBuffers`, `fragmentHighp` from a
  `RenderCapabilities` value and gives `unanswered` for an absent value (pure cases, no GL).
- [X] T-R03F02-004 [US1] In the same file: a fresh `RenderHost` on the simulator, every table entry checked — Verified 2026-12-01: testEveryTableEntryIsAnsweredOnAFreshHost passes: 22 entries passed on each runtime, 0 failed or unanswered
  (probe-backed features from US3), each failure printed with family, feature, minimum and reported value; the test
  fails on any failed or unanswered entry (FR-R03F02-002, 003).
- [X] T-R03F02-005 [US1] Integration acceptance: `--name audit-27` and `--name audit-26` running — Verified 2026-12-01: R03-F02.audit-27 (3.4 s) and R03-F02.audit-26 (5.7 s) exit=0
  `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing VisualCoreRenderingTests/Round3RendererAuditTests`
  (SC-R03F02-001, 006); the elapsed time of each run-check (its record) is under 60 s for the test class.

## Phase 4: User Story 2 — The pinned toolchain is the one the audit verified (P1)

- [X] T-R03F02-006 [P] [US2] Tests first in `scripts/tests/test_check_renderer_pins.py` (agent B): with injected — Verified 2026-12-01: test_check_renderer_pins.py 16 tests pass (4 altered cases, malformed records, audit match and mismatch)
  readers, the recorded pins pass; each of 4 altered cases (ANGLE commit, ProjectM commit, Xcode version, a runtime
  build) fails with one `DIFF` line naming the item and both values; an unreadable or malformed record exits 2;
  `--audit` passes for a matching document and fails for a wrong pin and for a missing `PROBE` line.
- [X] T-R03F02-007 [US2] Write `scripts/check_renderer_pins.py` and `docs/architecture/renderer-pins-round3.json` (agent — Verified 2026-12-01: check_renderer_pins.py and renderer-pins-round3.json installed; TOOLS unchanged (it lists only tools other scripts import; GovernanceTests pass)
  B; schema 1, the values of research §0); the lead adds the tool to `scripts/test_scripts.py` TOOLS.
- [X] T-R03F02-008 [US2] Integration acceptance: `--name pins -- python3 scripts/check_renderer_pins.py --pins — Verified 2026-12-01: R03-F02.pins (0 differences) and R03-F02.pins-tests exit=0
  docs/architecture/renderer-pins-round3.json` and `--name pins-tests -- python3 -m unittest discover -s scripts/tests
  -p test_check_renderer_pins.py` (SC-R03F02-002).

## Phase 5: User Story 3 — Real GL frames prove the features draw (P1)

- [X] T-R03F02-009 [US3] In `Round3RendererAuditTests.swift` (agent A): the probes `depth`, `additive`, `halfFloat`, — Verified 2026-12-01: four probes on 64x64 targets (depth, additive, halfFloat, twoDrawBuffers), attachments and PROBE lines
  `twoDrawBuffers` on 64 × 64 targets per contracts/audit.md and plan "Numeric stability" (near colour at the centre;
  overlap ≥ 20/255 brighter than each input; half-float read > 1.5 for a written 2.0; both attachments hold their
  colours); each passed probe attaches its frame and prints `PROBE <family> <runtime> 64x64 <probe> sha256=<hex>`;
  targets released in `defer`; one retry on context loss.
- [X] T-R03F02-010 [US3] A forced-unavailable case (the half-float probe given a report without the half-float — Verified 2026-12-01: testHalfFloatWithoutTheExtensionIsUnavailableAndWritesNoFrame passes
  extension) reports unavailable and writes no frame (FR-R03F02-007, SC-R03F02-004).
- [X] T-R03F02-011 [US3] Integration acceptance: the `audit-27` and `audit-26` runs of T-R03F02-005 show 14 `PROBE` — Verified 2026-12-01: 14 PROBE lines in each of R03-F02.audit-27 and R03-F02.audit-26 logs
  lines on each runtime (SC-R03F02-003); rerun as `audit-27-r2`/`audit-26-r2` if the probes land after T-R03F02-005.

## Phase 6: User Story 4 — Every shader the round starts from compiles on both runtimes (P2)

- [X] T-R03F02-012 [US4] `--name rendering-27` and `--name rendering-26`: the full VisualCoreRendering package tests on — Verified 2026-12-01: R03-F02.rendering-27 and R03-F02.rendering-26 exit=0: 603 tests in 7 bundles each, 33 shader tests
  sim-27.2 and sim-26.5 (the shader compile tests included); the audit lists their counts (SC-R03F02-005).

## Phase 7: User Story 5 — API compatible, the audit is the single record (P2)

- [X] T-R03F02-013 [US5] Write `docs/architecture/renderer-audit-round3.md` (lead): pins, the table, per-runtime — Verified 2026-12-01: docs/architecture/renderer-audit-round3.md (verdict: no gap, 28 PROBE lines); R03-F02.audit-doc exit=0
  results, the `PROBE` lines copied from the logs, the shader test counts, the gap verdict and the link to feature 202
  (R02-F02) (FR-R03F02-010); `--name audit-doc -- python3 scripts/check_renderer_pins.py --pins
  docs/architecture/renderer-pins-round3.json --audit docs/architecture/renderer-audit-round3.md` (SC-R03F02-008).
- [X] T-R03F02-014 [US5] `--name public-api -- python3 scripts/check_public_api.py` (no baseline change expected) and — Verified 2026-12-01: R03-F02.public-api (baseline unchanged) and R03-F02.documented-api exit=0
  `--name documented-api -- python3 scripts/check_documented_api.py --sources Apps/VisualCore` (SC-R03F02-007).

## Phase 8: Regression, documentation and close

- [X] T-R03F02-015 Reference regression chunk 1 (`--name reference-1`). — Verified 2026-12-01: R03-F02.reference-1 exit=0
- [X] T-R03F02-016 Reference regression chunk 2 (`--name reference-2`). — Verified 2026-12-01: R03-F02.reference-2 exit=0
- [X] T-R03F02-017 Script tests, run alone: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-01: R03-F02.script-tests exit=0 (pin check tests collected)
- [X] T-R03F02-018 Docs: Auto-Creator.md section 13 Rnn-F02 row "As built by R03-F02", `docs/automatedtesting.md`, — Verified 2026-12-01: shared-feature-map.json note rendered into Auto-Creator.md section 13.5 (Rnn-F02 row), docs/automatedtesting.md, README; R03-F02.docs exit=0
  README; `--name docs -- python3 scripts/validate_autocreator.py`.
- [ ] T-R03F02-019 {device} After ImplementationLock-100: the requirement check and the probes on D1, D2 and D3, with
  their device values recorded in the device campaign (evidence ids DEV1/DEV2/DEV3 rows of the round).
- [ ] T-R03F02-020 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record.

## Dependencies and parallel work

001 → 002 → {003 (A), 006 (B)} → 004, 007 → 005, 008 → 009 → 010 → 011 → 012 → 013 → 014 … 018, 020. 019 stays open.
Agents A and B touch disjoint files. MVP: US1 + US2 + US3.

Coverage: FR-R03F02-001 → 002, 003; 002 → 003, 004; 003 → 004, 005; 004 → 006, 007, 008; 005 → 009, 011; 006 → 009;
007 → 010; 008 → 012; 009 → 003; 010 → 013; 011 → 002, 013; 012 → 014, 015, 016.

## Phase 9: Convergence

- [X] T-R03F02-021 Record in research.md how the probes handle a lost context as built (one retry in the same context — Verified 2026-12-01: research.md N1 (validate_docs PASS)
  when a read-back is empty; a context that stays lost fails the probe and the test, which is the fail-closed outcome)
  and why no wait for a new context generation is needed in a test, per spec Edge Cases (partial)
