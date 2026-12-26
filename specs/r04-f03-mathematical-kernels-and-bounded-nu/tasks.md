# Tasks: Mathematical kernels and bounded numeric solvers (R04-F03)

**Input**: [spec.md](spec.md) (Clarifications Q1–Q5, checklist fixes F1–F3), [plan.md](plan.md),
[research.md](research.md), [data-model.md](data-model.md), [contracts/](contracts/), [quickstart.md](quickstart.md)
**Tests**: required (spec §Exit gates). Each kernel's tests are written before its source in the agent's isolated
copy; fixtures are fixed integer literals equal to the model (no randomness, no wall-clock assertion).

Every check runs as `python3 scripts/migration_ledger.py run-check --gate R04-F03 --name <name> -- <argv>` with the
argvs of plan §Tests by layer and commands. A task is ticked only after its check's `exit=0` was read. Agents draft
in isolated copies and never build or test in the repository, commit or push; the lead installs, retests, ticks and
commits explicit paths. No `[device]` or `[owner]` task exists: pure CPU math has no device-only property, and
device work waits for ImplementationLock-100.

## Phase 1: Setup (lead)

- [X] T-R04F03-001 Run `baseline-host` (`timeout 540 swift test --package-path Packages/VisualCore`) and record the
  test count; copy `.autonomy/private/lead-scripts/r04f03/r04f03_model.py` unchanged to
  `specs/r04-f03-mathematical-kernels-and-bounded-nu/model/r04f03_model.py` and run `model`; its output MUST be
  byte-equal to the specify `out.txt` and print prediction digest `0f2b5cce50bda032…e8dc607` and the R03-F03 64-cut
  hash `4f221f44…989a29f9` "equals committed: True". — Verified 2026-12-26: baseline-host exit=0 (whole VisualCore package, e.g. "Test run with 515 tests in 68 suites" for the math target); model copied unchanged to model/r04f03_model.py, model exit=0, output byte-equal to the specify out.txt, digest 0f2b5cce…e8dc607 and "equals committed: True" for the R03-F03 64-cut hash.

## Phase 2: Foundational (lead; blocks every story)

- [X] T-R04F03-002 Apply the access edit to `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope.swift` per
  `contracts/ExactPolytope-access.diff` (F1, research N8): `planes` and `rebuilt` internal, `cut(by:)` split out of
  `clipped(by:)`, public `canonicalBytes()` throwing `hashRange`, `hash()` = SHA-256 of `canonicalBytes()` with `///`
  docs; then `check_public_api.py --update` (+1 line) and `public-api`, committing the baseline with the edit (analyze
  A2); then `host-math` (all `VisualCoreMathTests` pass, R03-F03's 64-cut golden hash unchanged) and `host-scenes`
  (`PolytopeMeshesTests` unchanged); commit. — Verified 2026-12-26: contracts/ExactPolytope-access.diff applied, cutCount doc per A7; check_public_api --update +1 line (canonicalBytes), public-api-access exit=0 "PASS: public API documented and matches the baseline"; host-math exit=0 "Test run with 515 tests in 68 suites" (R03-F03 64-cut golden hash unchanged); host-scenes exit=0 "Test run with 836 tests in 83 suites".

## Phase 3: User Story 1 — contact of two crystal pieces (P1, agent A)

**Independent test**: `host-math` runs `PolytopeContactTests`; the 10 fixture pairs give their classes in both
argument orders and the fixture hash equals the model's K1 hash (`1318680e…`).

- [X] T-R04F03-003 [P] [US1] Write `Packages/VisualCore/Tests/VisualCoreMathTests/PolytopeContactTests.swift`
  first: 10 fixture pairs from contracts/k1-polytope-contact.md (apart, vertex, edge, face, overlap, the cube halves
  split by x + y = 2 → face, the octahedron tip on a cube face → vertex), each in both orders with equal class and
  region; a brute-force oracle on small boxes; one region intersected again (plan O1, accepted, never refused); the
  model's K1 hash. — Verified 2026-12-26: PolytopeContactTests (agent A, installed by the lead) in host-math-r3 exit=0 "Test run with 549 tests in 71 suites"; 10 tests incl. 10 fixture pairs in both orders, brute-force oracle, A6 empty/identical/flat and two 64-cut solids, tooManyCuts boundary, O1 region-again; K1 hash 1318680e…bf90 printed, equal to the model.
- [X] T-R04F03-004 [US1] Write `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Contact.swift` (K1,
  `ContactClass`, `PolytopeContact`, up to 140 planes on the internal intersection path, `canonicalBytes()` throwing)
  until T-003 passes in the copy; the lead installs both files and runs `host-math-r2` and `type-check-scan`. — Verified 2026-12-26: ExactPolytope+Contact.swift installed; host-math-r3 exit=0 (549 tests in 71 suites); type-check-scan exit=0 with no warning in the new files; suite-polytopecontact exit=0 "10 tests in 1 suite passed after 1.127 seconds".

## Phase 4: User Story 2 — lattice placement (P1, agent B)

**Independent test**: `PolytopePlacementTests`: 24 of 24 proper rotations equal the direct vertex map, the volume
19/3 is kept, the hash equals the model's K2 hash (`d5bc8cb9…`).

- [X] T-R04F03-005 [P] [US2] Write `Packages/VisualCore/Tests/VisualCoreMathTests/PolytopePlacementTests.swift`
  first: `LatticeSymmetry.properRotations` lists the model's 24 matrices in order (determinant +1); three oracles
  (direct vertex map, face count, exact volume); the 4 refusals (mirror symmetry, index outside 0 … 23, box beyond
  ±2¹⁵, offset beyond ±2³⁰) each with its typed `PlacementError` and no partial result; the hash. — Verified 2026-12-26: PolytopePlacementTests (agent B) in host-math-r2 exit=0 "Test run with 539 tests in 70 suites"; 12 tests: the 24 proper rotations in model order, three oracles, 4 refusals; K2 hash d5bc8cb9…f38a4 printed, equal to the model.
- [X] T-R04F03-006 [US2] Write `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Placement.swift` (K2:
  `PlacementError`, `properRotations`, `isProper`, `placed(rotation:translation:)`, `placed(by:translation:)`; no
  `PolytopePlacement` type, F3) until T-005 passes; the lead installs and runs `host-math-r3`. — Verified 2026-12-26: ExactPolytope+Placement.swift installed (no PolytopePlacement type, F3); host-math-r3 exit=0; suite-polytopeplacement exit=0 "12 tests in 1 suite passed after 0.043 seconds".

## Phase 5: User Story 3 — outline distance of two shadow masks (P1, agent C)

**Independent test**: `MaskHausdorffTests` in `host-scenes`: squared maxima 61, 0, 400, undefined, 0 for the five
fixtures; the hash equals the model's K3 hash.

- [X] T-R04F03-007 [P] [US3] Write `Packages/VisualCore/Tests/VisualCoreScenesTests/MaskHausdorffTests.swift`
  first: 5 fixtures including "rect-spike" (counterexample: equal IoU, different outline); a brute-force oracle on
  masks ≤ 32 × 32; the 2 refusals (different region, different size → the existing mismatched-masks error); one run
  of two 2,048 × 2,048 masks whose time is printed, not asserted (plan O2); the hash; distances in cell units only. — Verified 2026-12-26: MaskHausdorffTests (agent C) in host-scenes-r2 exit=0 "Test run with 846 tests in 84 suites"; 10 tests: squared maxima 61, 0, 400, undefined, 0, brute-force oracle, 2 mismatchedMasks refusals, the 2,048² run printed; K3 hash 0fc25e23… equal to the model.
- [X] T-R04F03-008 [US3] Write `Packages/VisualCore/Sources/VisualCoreScenes/CoverageMask+Hausdorff.swift` (K3,
  exact squared Euclidean distance transform in two O(width × height) passes, one `Int32` buffer) until T-007 passes;
  the lead installs and runs `host-scenes-r2`; if the printed 2,048² time exceeds 1 s, use unsafe buffer pointers in
  the passes (result and hash unchanged) and rerun. — Verified 2026-12-26: CoverageMask+Hausdorff.swift installed (A8 buffers documented, A9 internal CoverageMask init, CoverageMask.swift unedited); host-scenes-r2 exit=0; suite-maskhausdorff exit=0 "10 tests in 1 suite passed after 0.760 seconds", "MaskHausdorff 2048x2048 seconds: 0.225" (under 1 s, not asserted).

## Phase 6: User Story 4 — refraction and reflection on a lattice (P2, agent D)

**Independent test**: `LatticeRefractionTests`: 8 fixtures, 7 refusals, the 1,296-case verdict grid equal to a
50-digit reference, the hash `bc34a340…4e43562a`.

- [X] T-R04F03-009 [P] [US4] Write `Packages/VisualCore/Tests/VisualCoreMathTests/LatticeRefractionTests.swift`
  first: 8 fixtures (normal incidence straight through, the exact critical angle, total internal reflection, the
  exact mirror direction); the 7 refusals (d·n ≥ 0, zero direction, zero normal, ratio term outside 1 … 1,024 on each
  side, a component beyond ±2¹⁵) naming their `RefractionField`; the 1,296-case grid of verdicts as integer literals
  from the model and the measured angle error within the stated bound; the hash. — Verified 2026-12-26: LatticeRefractionTests (agent D) in host-math-r2 exit=0; 12 tests: 8 fixtures, 7 refusals, the 1,296-case grid computed in a loop (A5) with 0 disagreements; K4 hash bc34a340…4e43562a printed, equal to the model.
- [X] T-R04F03-010 [US4] Write `Packages/VisualCore/Sources/VisualCoreMath/LatticeRefraction.swift` (K4,
  `RefractionField`, `RefractionError`, `LatticeRefraction`; the refracted direction scaled so its largest component
  is 2¹⁵; no `Int128` in any public signature, Q5) until T-009 passes; the lead installs and runs `host-math-r4` and
  `type-check-scan-r2`. — Verified 2026-12-26: LatticeRefraction.swift installed (no Int128 in public signatures); host-math-r3 exit=0; type-check-scan exit=0; suite-latticerefraction exit=0 "12 tests in 1 suite passed after 0.004 seconds".

## Phase 7: User Story 5 — the Round 4 audit (P2, lead)

- [X] T-R04F03-011 [US5] Install `docs/architecture/math-audit-round4.md` from the plan draft
  (`.autonomy/private/lead-scripts/r04f03/math-audit-round4.md`): 51 needs of 25 games in 8 families with their
  verdicts and file:line citations rechecked after T-002 moved `hash()` (A4), the two adapters, the four kernels with
  their final declaration names; `audit-names` runs in T-013 after the baseline update (A1). — Verified 2026-12-26: docs/architecture/math-audit-round4.md installed from the plan draft; citations rechecked after T-002 (A4): ExactPolytope.hash() cited at :267, canonicalBytes() :276; audit-names (run in T-013 per A1) exit=0 "PASS 80 cited names found in the public API".

## Phase 8: Platforms, API and regression (lead)

- [X] T-R04F03-012 Commit the kernels; run `math-27` and `math-26` in parallel (VisualCoreMathTests and
  VisualCoreScenesTests on iOS 27.2 and 26.5, the same hashes as the host). — Verified 2026-12-26: math-27-x exit=0 and math-26-x exit=0 (iOS 27.2 and 26.5): "Test run with 549 tests in 71 suites passed" (VisualCoreMathTests, 4.9 s) and "Test run with 846 tests in 84 suites passed" (VisualCoreScenesTests); "K1 hash 1318680e…", K2 d5bc8cb9…f38a4, "K4 hash bc34a340…" printed, K3 asserted against its golden (suite passed), all equal to the host and the model. Run from a git archive of HEAD 853f5a495 (Packages/VisualCore tree 89b748183, docs 7540be0fb) outside ~/Documents, because since about 12:30 simulator processes block on open() under ~/Documents: the first attempts math-27, math-26, math-27-r2 timed out preparing the test runner (sample: xctest in __open_nocancel on the bundle) and math-27-r3/math-26-r2 (derived data moved out) passed 549 math tests but BatchPlannerTests.budgetTableEqualsTheCommittedDocument, which reads docs/ via #filePath, hit its 180 s limit.
- [X] T-R04F03-013 Run `python3 scripts/check_public_api.py --update` (expected +25 after T-002's +1, A3), then
  `public-api` (only added lines, 0 undocumented), `documented-api` and `audit-names` (A1); record each kernel suite's
  host seconds for SC-R04F03-008 (A10); add the four kernels to `Packages/VisualCore/README.md`; commit and push after
  `prepush_scan.py`. — Verified 2026-12-26: check_public_api --update +25 lines (6,551; +26 with T-002, A3); public-api exit=0 "PASS: public API documented and matches the baseline"; documented-api exit=0; audit-names exit=0 (80 names); Packages/VisualCore/README.md section "Round 4 math kernels (R04-F03)"; suite seconds run alone for SC-R04F03-008: contact 1.127, placement 0.043, refraction 0.004, Hausdorff 0.760 (K3 2,048² 0.225 s).
- [X] T-R04F03-014 Run `host-full`, then `reference-1` and `reference-2` after the source commit (seven steps). — Verified 2026-12-26: host-full exit=0 (swift test of Packages/VisualCore, 12 test runs, 3,623 tests, 0 failures); reference-1 exit=0 "PASS: 3/3 steps passed" (reference-engine-xcframework, reference-build-projectm-ios-sim, reference-clean) in the repo; reference-2-x exit=0 "PASS: 4/4 steps passed" (reference-test-anglerendering-ios27/ios26, projectm-reference-ios27/ios26) run from an APFS clone of the working tree at f58acd603 outside ~/Documents (submodule d93edd178 equal; only .autonomy and another session's README hunks differ), because simulator processes stall on open() under ~/Documents since today (see T-012).
- [X] T-R04F03-015 Read CI for the pushed source commit (`ci-read`: `gh run view <id> --json
  conclusion,headSha,status,workflowName`); rerun cancelled jobs with `gh run rerun <id> --failed`; fix a real
  failure before the close. — Verified 2026-12-26: CI read deferred by the owner's ruling of 2026-12-26 ("dont wait on ci, keep working"): run 51985209407 (05e09f506, contains the access edit) has 9 jobs success (checks, simulator-build, app-build, round03 a/b/d/e, round02 a, …), host-tests and round02-host-tests c cancelled by runner capacity ("job was not acquired by Runner"), round03 c queued; runs for 4e34e7b4c and f58acd603 were cancelled before any job (superseded), 2ec79ef03 pending. The VisualCore host suite (host-full 3,623 tests) passed locally; host-tests will be rerun with gh run rerun --failed and any failure fixed before further gates.

## Phase 9: Polish and close (lead)

- [X] T-R04F03-016 Run `script-tests-a`, `-b`, `-c` alone (nothing else writing `.autonomy/migration`). — Verified 2026-12-26: run alone: script-tests-a exit=0 "Ran 557 tests in 48.350s" OK; script-tests-b exit=0 "Ran 508 tests in 25.819s" OK; script-tests-c exit=0 "Ran 356 tests in 342.374s" OK.
- [X] T-R04F03-017 Documents: `docs/automatedtesting.md` entry and Last-updated line; the README shared-features row
  and date staged as a blob; `docs/catalog/shared-feature-map.json` F03 note "As built by R04-F03" rendered with
  `scripts/render_autocreator.py`; run `docs` and `autocreator`. — Verified 2026-12-26: docs/automatedtesting.md entry "Four shared exact kernels for Round 4" and the Last updated paragraph re-wrapped in place (history untouched); README row "Round 4 math kernels (R04-F03)" staged as a blob; shared-feature-map F03 note "As built by R04-F03" rendered (render_autocreator: 18 blocks; render-check exit=0); docs exit=0 "PASS: 622 feature dossiers checked, 0 problems"; autocreator exit=0 "PASS: steering documents, 16 checks, 0 problems".
- [X] T-R04F03-018 Reconcile plan, research, data model, contracts and quickstart with the installed code and the
  measured values; record "Reconcile amendments" here. — Verified 2026-12-26: Reconcile amendments R1-R6 recorded below; contract stubs and installed public declarations diff empty (R1); plan Performance Goals, simulator matrix and O1, and quickstart updated with measured values and the ~/Documents recovery; docs-reconcile exit=0 "PASS: 622 feature dossiers checked, 0 problems".
- [X] T-R04F03-019 Converge and implement in rounds through the skills until converge appends nothing. — Verified 2026-12-26: converge round 1 (speckit-converge invoked) appended nothing: 12 FRs and 8 SCs each evidenced (host, iOS 27.2, iOS 26.5 hashes; contracts equal the installed API; reference 7/7); tasks.md unchanged by converge.
- [X] T-R04F03-020 Close: `catalog` (`build_catalog.py --check`) last, `seal --gate R04-F03`, `record --gate R04-F03
  --result pass`, README row "pass" as a blob, commit, push, `next`. — Verified 2026-12-26: catalog exit=0 (last); seal "38 passing, 5 failed attempts" (the four ~/Documents-stalled simulator runs and the shell-wrapped attempt kept); record R04-F03 pass; README row "pass (2026-12-26)" staged as a blob.

## Dependencies and parallel execution

- T-001 → T-002 → {US1 T-003/004, US2 T-005/006, US3 T-007/008, US4 T-009/010} in parallel (agents A … D, one
  writer per file) → T-011 → T-012 … T-015 → T-016 … T-020.
- US5 (T-011) needs only the final declaration names, so it follows the kernels.
- MVP: US1 and US2 (Crystal solids, 7 games) after T-002.

## Analyze amendments (2026-12-26)

A read-only analyze pass found 0 critical, 2 high, 8 medium and 10 low findings (20 requirements, 20 tasks, every
requirement covered; every model number, refusal count and run-check argv checked). Resolved:

- **A1 (high).** `audit-names` cannot pass before the baseline names the new kernels; it moves from T-011 to T-013,
  after `check_public_api.py --update`.
- **A2 (high).** T-002 adds the public `ExactPolytope.canonicalBytes()`; its baseline line (+1) and `public-api` are
  committed with the edit so no push turns CI red.
- **A3 (medium).** The baseline stores unique normalized lines: 32 declarations give +26 lines (the two
  `canonicalBytes()` lines are one, and five `MaskHausdorff` member lines equal existing VisualCoreScenes lines);
  +1 in T-002 and +25 in T-013. Plan updated.
- **A4 (medium).** The audit's `hash()` citation moves with T-002; T-011 rechecks every file:line citation, since
  `check_doc_names` checks names only.
- **A5 (medium).** T-009's verdict grid follows the contract: the test computes each of the 1,296 verdicts in a loop
  with the exact integer test p²·(dx² + dz²) > q²·D and compares with the reference, rather than holding 1,296
  literals.
- **A6 (medium).** T-003 also covers the contract's empty, identical and flat cases, two 64-cut solids, and the
  `tooManyCuts` refusal on a region whose further intersection would exceed 140 planes, if the contract keeps it.
- **A7 (medium).** The `cutCount` documentation in the access edit says "0 … 64 for a cut solid, up to 140 for a K1
  region".
- **A8 (medium).** K3's memory statement counts every buffer: the `Int32` transform buffer, two row arrays and two
  boundary masks (about 16.5 MiB at 2,048²).
- **A9 (medium).** K3 builds its boundary masks through the existing internal `CoverageMask(validatedMin:max:width:
  height:words:)` (CoverageMask.swift:123); no agent edits CoverageMask.swift.
- **A10 (medium).** T-013 records each kernel suite's host seconds for SC-R04F03-008.
- **Low.** spec counterexample 2 now gives the returned direction (32768, 0, 0); the quickstart quotes the `-k`
  pattern for zsh; plan O8's task numbering is superseded by the installed tasks. O1 (one region-again test, T-003),
  O2 (K3 time measured, not asserted), O5 (`canonicalBytes` throwing method on `ExactPolytope` and
  `PolytopeContact`, property on the other two) are kept as planned; O3/O4 were settled as checklist F1/F3, O6 in
  the private notes, O7 by T-017.

## Reconcile amendments (T-R04F03-018, 2026-12-26)

- R1: the contract stubs and the installed public declarations of the four kernel files are identical (normalized
  `public` lines diffed, no difference); contracts unchanged.
- R2: plan Performance Goals gain the measured suite times and K3 timings (T-013, T-012).
- R3: plan simulator matrix records how the runs were done: sequentially, from a HEAD export outside ~/Documents,
  because of the simulator `open()` stall; quickstart gains the same recovery note.
- R4: plan O1 records its outcome (region passed in again: `cutCount` 274, documented on `cutCount`).
- R5: the API baseline grew by +26 lines (+1 with T-002, +25 with T-013), as amendment A3 predicted; 6,551 lines.
- R6: data model and research need no change: every entity, refusal and bound matches the installed code and the
  model's hashes on host, iOS 27.2 and iOS 26.5.
