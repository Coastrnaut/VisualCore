# Tasks: R03-F04 — Procedural surface, ribbon and shape compiler improvements (Round 3)

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/geometry-api.md](contracts/geometry-api.md), [quickstart.md](quickstart.md)

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-F04 --name <check> -- <command>`. Commit and push
after each task (no trailers). Tests come before the code they prove. Agent A drafts `PolytopeMeshes.swift` and its
tests; agent B drafts `HarmonicCurves.swift` and its tests (disjoint files). The lead owns the audit, the API baseline,
documents, every run and commit. Tests use fixed inputs (no random generation); expected counts come from an exact
brute-force check written in the test or computed independently, and digests are recorded from the first host run only
after an independent cross-check where one exists.

## Phase 1: Setup

- [X] T-R03F04-001 Baseline: `--name baseline-host -- swift test --package-path Packages/VisualCore`; research.md §0 — Verified 2026-12-01: R03-F04.baseline-host exit=0
  re-verified.

## Phase 2: User Story 1 — A crystal solid becomes a valid faceted mesh (P1) 🎯

- [X] T-R03F04-002 [P] [US1] Tests first in `Packages/VisualCore/Tests/VisualCoreScenesTests/PolytopeMeshesTests.swift` — Verified 2026-12-01: PolytopeMeshesTests: cube 12/24, tetrahedron 4/12, 64-cut 54/90, validate() 0 problems, welded closedness, unit face normals, uvs in 0…1, empty mesh; digests committed
  (agent A): meshes of the unit cube (12 triangles, 24 vertices), the tetrahedron x+y+z ≤ 1 (4 triangles, 12 vertices)
  and R03-F03's 64-cut solid (Σ(k − 2) triangles) pass `validate()` with its default (faces duplicate their vertices, so
  the welded-topology check is separate: every edge, taken by its two end positions, is used by exactly two triangles in
  opposite directions, which proves the solid closed and outward-wound; no degenerate triangle, normals unit and equal
  to the face normal, uvs one per vertex, outward winding); the empty polytope gives an empty mesh; committed digest of
  the cube and of the 64-cut mesh.
- [X] T-R03F04-003 [US1] Write `Packages/VisualCore/Sources/VisualCoreScenes/PolytopeMeshes.swift` `mesh(_:)` (agent A) — Verified 2026-12-01: PolytopeMeshes.mesh (uvs normalised to 0…1, research N2); R03-F04.host-scenes exit=0 (418 tests)
  per contracts/geometry-api.md and clarifications 1–2; `///` with range, exactness, cost; `--name host-scenes -- swift
  test --package-path Packages/VisualCore --filter VisualCoreScenesTests`.

## Phase 3: User Story 2 — A bevelled prism is built exactly (P1)

- [X] T-R03F04-004 [P] [US2] Tests first (agent A, same test file): chamfering the box [0, 4]³ by depth 1 gives 18 faces — Verified 2026-12-01: chamfered box [0,4]³ depth 1: 18 faces, 32 vertices equal to an in-test Int128 brute force; refusals depth 0/−1/32,769 (.depth), depth 2 and 4 (.faceRemoved), depth 5 (.emptied), 53+12 cuts (.cutLimit)
  and 32 vertices (checked against a brute-force count over all plane triples inside the test) and its mesh validates;
  refusals: depth 0, depth −1, depth 32,769, a depth that removes a face (box [0, 4]³, depth 4), a polytope whose cuts
  plus edges exceed 64 (`cutLimit`); committed digest of the chamfered mesh.
- [X] T-R03F04-005 [US2] Implement `chamfered(_:depth:)` and `PolytopeMeshError` (agent A) per research D3 ("depth Int — Verified 2026-12-01: chamfered and PolytopeMeshError; R03-F04.host-scenes exit=0 (host-scenes-r2 not needed: one run)
  1…32,768; existing cuts + edges ≤ 64"); `--name host-scenes-r2`.

## Phase 4: User Story 3 — A solid's edges become glowing tubes (P2)

- [X] T-R03F04-006 [P] [US3] Tests first (agent A): the cube gives 12 tubes in one mesh with 12 × sides × 2 triangles — Verified 2026-12-01: cube edge tubes: 12 distinct edges, 168 vertices, 144 triangles; refusals radius 0/−1/NaN/∞, sides 2/33; budget refusal; digest committed
  for `sides` 6 (no caps, no duplicate edge); radius 0, radius NaN, sides 2 and sides 33 are refused; a tiny
  `MeshBudget` makes the request throw `MeshError.budget`; committed digest.
- [X] T-R03F04-007 [US3] Implement `edgeTubes(_:radius:sides:budget:)` (agent A) per research D4 ("radius finite > 0, — Verified 2026-12-01: edgeTubes; R03-F04.host-scenes exit=0 (host-scenes-r3 not needed)
  sides 3…32"); `--name host-scenes-r3`.

## Phase 5: User Story 4 — A harmonic curve becomes a ribbon (P2)

- [X] T-R03F04-008 [P] [US4] Tests first in `Packages/VisualCore/Tests/VisualCoreScenesTests/HarmonicCurvesTests.swift` — Verified 2026-12-01: HarmonicCurvesTests 5 pass: 256 positions exactly v/2^30*2.0, ribbon (Mesh.ribbon, width 4, repeat = curve length) validates, digest 210582b6…, refusals
  (agent B): R03-F03's fixed `HarmonicPath` (the same harmonics as `HarmonicKernelTests`) sampled at ticks 0..<256
  converts with scale 2.0 so that a sample of Q30 value v has world coordinate v / 2³⁰ × 2.0 exactly; the
  `CurveMeshes.ribbon` built from it validates and its digest equals a committed constant; refusals: scale 0, scale −1,
  scale NaN, one sample only.
- [X] T-R03F04-009 [US4] Write `Packages/VisualCore/Sources/VisualCoreScenes/HarmonicCurves.swift` (agent B) per — Verified 2026-12-01: HarmonicCurves.swift; R03-F04.host-scenes-r4 exit=0 (406 scenes tests)
  research D5 ("[HarmonicSample] (≥ 2), scale finite > 0"); `--name host-scenes-r4`.

## Phase 6: Integration acceptance on three platforms

- [X] T-R03F04-010 `--name scenes-27` and `--name scenes-26`: `scripts/xcodebuild_package.py --package — Verified 2026-12-01: R03-F04.scenes-27 and R03-F04.scenes-26 exit=0: 418 tests each, the 5 committed digests pass on 3 platforms
  Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2|sim-26.5 --action test --only-testing
  VisualCoreScenesTests`; the four committed digests pass on all three platforms (SC-R03F04-004, 006).

## Phase 7: User Story 5 — The audit names reuse for every family (P2)

- [X] T-R03F04-011 [US5] Write `docs/architecture/geometry-audit-round3.md` (lead): the four families, the existing — Verified 2026-12-01: docs/architecture/geometry-audit-round3.md (4 families, 4 new functions, digests, refusals, durations)
  compilers reused (with names), the four new functions, digests, refusal counts and per-platform results
  (SC-R03F04-008), and the host durations from the logs (SC-R03F04 limits; no wall-clock asserts).

## Phase 8: Regression, documentation and close

- [X] T-R03F04-012 `--name public-api -- python3 scripts/check_public_api.py` after `--update`, and `--name — Verified 2026-12-01: baseline +7 declarations, 0 undocumented; R03-F04.public-api and R03-F04.documented-api exit=0
  documented-api -- python3 scripts/check_documented_api.py --sources Apps/VisualCore` (SC-R03F04-007).
- [X] T-R03F04-013 `--name host-full -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-01: R03-F04.host-full exit=0
- [X] T-R03F04-014 Reference regression chunk 1 (`--name reference-1`). — Verified 2026-12-01: R03-F04.reference-1 exit=0
- [X] T-R03F04-015 Reference regression chunk 2 (`--name reference-2`). — Verified 2026-12-01: R03-F04.reference-2 exit=0
- [X] T-R03F04-016 Script tests, run alone: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-01: R03-F04.script-tests exit=0
- [X] T-R03F04-017 Docs: `docs/catalog/shared-feature-map.json` F04 note rendered with `scripts/render_autocreator.py`, — Verified 2026-12-01: shared-feature-map F04 note rendered into Auto-Creator.md 13.5, docs/automatedtesting.md, README; R03-F04.docs exit=0
  `docs/automatedtesting.md`, README; `--name docs -- python3 scripts/validate_autocreator.py`.
- [ ] T-R03F04-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record.

No `[device]` or `[owner]` task: the functions are pure CPU geometry; drawn frames of these meshes belong to the games.

## Dependencies and parallel work

001 → {002 → 003 → 004 → 005 → 006 → 007 (A), 008 → 009 (B)} → 010 → 011 → 012 … 018. MVP: US1.

Coverage: FR-R03F04-001, 002 → 002, 003; 003, 004 → 004, 005; 005, 006 → 006, 007; 007 → 008, 009; 008 → 003, 005,
007, 009, 012; 009 → 003, 009; 010 → 002, 004, 006, 008, 010; 011 → 011; 012 → 014, 015.
