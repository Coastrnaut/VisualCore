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

- [ ] T-R04F03-001 Run `baseline-host` (`timeout 540 swift test --package-path Packages/VisualCore`) and record the
  test count; copy `.autonomy/private/lead-scripts/r04f03/r04f03_model.py` unchanged to
  `specs/r04-f03-mathematical-kernels-and-bounded-nu/model/r04f03_model.py` and run `model`; its output MUST be
  byte-equal to the specify `out.txt` and print prediction digest `0f2b5cce50bda032…e8dc607` and the R03-F03 64-cut
  hash `4f221f44…989a29f9` "equals committed: True".

## Phase 2: Foundational (lead; blocks every story)

- [ ] T-R04F03-002 Apply the access edit to `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope.swift` per
  `contracts/ExactPolytope-access.diff` (F1, research N8): `planes` and `rebuilt` internal, `cut(by:)` split out of
  `clipped(by:)`, public `canonicalBytes()` throwing `hashRange`, `hash()` = SHA-256 of `canonicalBytes()` with `///`
  docs; then `host-math` (all `VisualCoreMathTests` pass, R03-F03's 64-cut golden hash unchanged) and `host-scenes`
  (`PolytopeMeshesTests` unchanged); commit.

## Phase 3: User Story 1 — contact of two crystal pieces (P1, agent A)

**Independent test**: `host-math` runs `PolytopeContactTests`; the 10 fixture pairs give their classes in both
argument orders and the fixture hash equals the model's K1 hash (`1318680e…`).

- [ ] T-R04F03-003 [P] [US1] Write `Packages/VisualCore/Tests/VisualCoreMathTests/PolytopeContactTests.swift`
  first: 10 fixture pairs from contracts/k1-polytope-contact.md (apart, vertex, edge, face, overlap, the cube halves
  split by x + y = 2 → face, the octahedron tip on a cube face → vertex), each in both orders with equal class and
  region; a brute-force oracle on small boxes; one region intersected again (plan O1, accepted, never refused); the
  model's K1 hash.
- [ ] T-R04F03-004 [US1] Write `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Contact.swift` (K1,
  `ContactClass`, `PolytopeContact`, up to 140 planes on the internal intersection path, `canonicalBytes()` throwing)
  until T-003 passes in the copy; the lead installs both files and runs `host-math-r2` and `type-check-scan`.

## Phase 4: User Story 2 — lattice placement (P1, agent B)

**Independent test**: `PolytopePlacementTests`: 24 of 24 proper rotations equal the direct vertex map, the volume
19/3 is kept, the hash equals the model's K2 hash (`d5bc8cb9…`).

- [ ] T-R04F03-005 [P] [US2] Write `Packages/VisualCore/Tests/VisualCoreMathTests/PolytopePlacementTests.swift`
  first: `LatticeSymmetry.properRotations` lists the model's 24 matrices in order (determinant +1); three oracles
  (direct vertex map, face count, exact volume); the 4 refusals (mirror symmetry, index outside 0 … 23, box beyond
  ±2¹⁵, offset beyond ±2³⁰) each with its typed `PlacementError` and no partial result; the hash.
- [ ] T-R04F03-006 [US2] Write `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Placement.swift` (K2:
  `PlacementError`, `properRotations`, `isProper`, `placed(rotation:translation:)`, `placed(by:translation:)`; no
  `PolytopePlacement` type, F3) until T-005 passes; the lead installs and runs `host-math-r3`.

## Phase 5: User Story 3 — outline distance of two shadow masks (P1, agent C)

**Independent test**: `MaskHausdorffTests` in `host-scenes`: squared maxima 61, 0, 400, undefined, 0 for the five
fixtures; the hash equals the model's K3 hash.

- [ ] T-R04F03-007 [P] [US3] Write `Packages/VisualCore/Tests/VisualCoreScenesTests/MaskHausdorffTests.swift`
  first: 5 fixtures including "rect-spike" (counterexample: equal IoU, different outline); a brute-force oracle on
  masks ≤ 32 × 32; the 2 refusals (different region, different size → the existing mismatched-masks error); one run
  of two 2,048 × 2,048 masks whose time is printed, not asserted (plan O2); the hash; distances in cell units only.
- [ ] T-R04F03-008 [US3] Write `Packages/VisualCore/Sources/VisualCoreScenes/CoverageMask+Hausdorff.swift` (K3,
  exact squared Euclidean distance transform in two O(width × height) passes, one `Int32` buffer) until T-007 passes;
  the lead installs and runs `host-scenes-r2`; if the printed 2,048² time exceeds 1 s, use unsafe buffer pointers in
  the passes (result and hash unchanged) and rerun.

## Phase 6: User Story 4 — refraction and reflection on a lattice (P2, agent D)

**Independent test**: `LatticeRefractionTests`: 8 fixtures, 7 refusals, the 1,296-case verdict grid equal to a
50-digit reference, the hash `bc34a340…4e43562a`.

- [ ] T-R04F03-009 [P] [US4] Write `Packages/VisualCore/Tests/VisualCoreMathTests/LatticeRefractionTests.swift`
  first: 8 fixtures (normal incidence straight through, the exact critical angle, total internal reflection, the
  exact mirror direction); the 7 refusals (d·n ≥ 0, zero direction, zero normal, ratio term outside 1 … 1,024 on each
  side, a component beyond ±2¹⁵) naming their `RefractionField`; the 1,296-case grid of verdicts as integer literals
  from the model and the measured angle error within the stated bound; the hash.
- [ ] T-R04F03-010 [US4] Write `Packages/VisualCore/Sources/VisualCoreMath/LatticeRefraction.swift` (K4,
  `RefractionField`, `RefractionError`, `LatticeRefraction`; the refracted direction scaled so its largest component
  is 2¹⁵; no `Int128` in any public signature, Q5) until T-009 passes; the lead installs and runs `host-math-r4` and
  `type-check-scan-r2`.

## Phase 7: User Story 5 — the Round 4 audit (P2, lead)

- [ ] T-R04F03-011 [US5] Install `docs/architecture/math-audit-round4.md` from the plan draft
  (`.autonomy/private/lead-scripts/r04f03/math-audit-round4.md`): 51 needs of 25 games in 8 families with their
  verdicts and file:line citations, the two adapters, the four kernels with their final declaration names; run
  `audit-names` (every cited name exists).

## Phase 8: Platforms, API and regression (lead)

- [ ] T-R04F03-012 Commit the kernels; run `math-27` and `math-26` in parallel (VisualCoreMathTests and
  VisualCoreScenesTests on iOS 27.2 and 26.5, the same hashes as the host).
- [ ] T-R04F03-013 Run `python3 scripts/check_public_api.py --update` (expected +32 lines), then `public-api` (only
  added lines, 0 undocumented) and `documented-api`; add the four kernels to `Packages/VisualCore/README.md`; commit
  and push after `prepush_scan.py`.
- [ ] T-R04F03-014 Run `host-full`, then `reference-1` and `reference-2` after the source commit (seven steps).
- [ ] T-R04F03-015 Read CI for the pushed source commit (`ci-read`: `gh run view <id> --json
  conclusion,headSha,status,workflowName`); rerun cancelled jobs with `gh run rerun <id> --failed`; fix a real
  failure before the close.

## Phase 9: Polish and close (lead)

- [ ] T-R04F03-016 Run `script-tests-a`, `-b`, `-c` alone (nothing else writing `.autonomy/migration`).
- [ ] T-R04F03-017 Documents: `docs/automatedtesting.md` entry and Last-updated line; the README shared-features row
  and date staged as a blob; `docs/catalog/shared-feature-map.json` F03 note "As built by R04-F03" rendered with
  `scripts/render_autocreator.py`; run `docs` and `autocreator`.
- [ ] T-R04F03-018 Reconcile plan, research, data model, contracts and quickstart with the installed code and the
  measured values; record "Reconcile amendments" here.
- [ ] T-R04F03-019 Converge and implement in rounds through the skills until converge appends nothing.
- [ ] T-R04F03-020 Close: `catalog` (`build_catalog.py --check`) last, `seal --gate R04-F03`, `record --gate R04-F03
  --result pass`, README row "pass" as a blob, commit, push, `next`.

## Dependencies and parallel execution

- T-001 → T-002 → {US1 T-003/004, US2 T-005/006, US3 T-007/008, US4 T-009/010} in parallel (agents A … D, one
  writer per file) → T-011 → T-012 … T-015 → T-016 … T-020.
- US5 (T-011) needs only the final declaration names, so it follows the kernels.
- MVP: US1 and US2 (Crystal solids, 7 games) after T-002.
