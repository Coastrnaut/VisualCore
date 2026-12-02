# Tasks: R03-F06 — Family-specific scene batching and object picking (Round 3)

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/picking-batching-api.md](contracts/picking-batching-api.md), [quickstart.md](quickstart.md)

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-F06 --name <check> -- <command>`. Commit and push
after each task (no trailers). Tests come before the code they prove.

Ownership (disjoint files):

- **Agent A** drafts `ScenePicker.swift` and `ScenePickerTests.swift`.
- **Agent B** drafts `BatchPlanner.swift`, `BatchPlannerTests.swift` and `family-budgets-round3.json`.
- **Agent C** drafts `FamilyBatchFrameTests.swift` from the contract.
- **The lead** owns `Package.swift`, the audit, the API baseline, the documents, and every run and commit.

Fixtures are fixed scenes written in code; there is no random generation.

## Phase 1: Setup

- [X] T-R03F06-001 Baselines: run `--name baseline-host -- swift test --package-path Packages/VisualCore` and `--name — Verified 2026-12-01: R03-F06.baseline-host and baseline-rendering-27 exit=0; research §0 signatures re-read
  baseline-rendering-27 -- python3 scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme
  VisualCoreRendering-Package --destination sim-27.2 --action test`; re-verify research.md §0.
- [X] T-R03F06-002 Add `"VisualCoreDiagnostics"` to the `VisualCoreScenesTests` dependencies in — Verified 2026-12-01: VisualCoreScenesTests imports VisualCoreDiagnostics; R03-F06.host-scenes-r2 exit=0 compiles it
  `Packages/VisualCore/Package.swift` (test only; research D5). The lead owns this; the next host run proves it.

## Phase 2: User Story 1 and 2 — one picker, the object the player meant (P1, P1) 🎯

- [X] T-R03F06-003 [P] [US1] [US2] Write the tests first in — Verified 2026-12-01: ScenePickerTests 20 tests (8 kinds vs references, 64-ray grids per family, ties, inside start, fallback, nil, 12 refusals); R03-F06.host-scenes-r3 exit=0 (449 scenes tests)
  `Packages/VisualCore/Tests/VisualCoreScenesTests/ScenePickerTests.swift` (agent A, XCTest, fixed scenes):
  - **8 kinds against brute-force references:**
    - sphere and box against `Ray3`;
    - capsule and tube against a march along the ray with `SegmentDistance.squared(point:segment:)` and bisection to
      1e-9;
    - ribbon against every triangle of `Mesh.ribbon`;
    - polytope (R03-F03's 64-cut solid and the unit cube) against every triangle of `PolytopeMeshes.mesh`;
    - mesh against every triangle;
    - a 64-instance lattice against per-instance inverse transforms (correct instance index).

    Each passes with the same id and a distance within 1e-6 · max(1, d).
  - **Family scenes:** ≥ 64 fixed pick points per family (an 8 × 8 grid of screen points) over the four family scenes
    of clarification 5.
  - **Ties:** 8 equal-distance cases resolve to the lower id, then the lower instance.
  - **Inside start:** distance 0 and the reversed normal.
  - **Screen fallback:**
    - picked within 22 points when nothing is hit;
    - not used when a geometric hit exists;
    - nearest centre line wins;
    - a centre-line point behind the camera is skipped.
  - **Missed taps:** empty list and miss give `nil`.
  - **Refusals (≥ 8):** too many pickables (4,097), duplicate id, radius 0, width NaN, 1 sample, a mesh index out of
    range, 16,385 instances, a singular model, touch radius 21, viewport 0.
- [X] T-R03F06-004 [US1] [US2] Write `Packages/VisualCore/Sources/VisualCoreScenes/ScenePicker.swift` (agent A) per — Verified 2026-12-01: ScenePicker.swift (private Hit, research N1–N4; host-scenes exit=1 on RayHit3 init access); R03-F06.host-scenes-r3 exit=0
  the contract. It reuses `Ray3`, `ScreenProjection` and `Mesh.ribbon`, and documents range, tolerance and cost with
  `///`. Evidence: `--name host-scenes -- swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests`.

## Phase 3: User Story 3 and 4 — family budgets and correct batches (P1, P2)

- [X] T-R03F06-005 [P] [US3] [US4] Write the tests first in — Verified 2026-12-01: BatchPlannerTests 11 tests (table = JSON and share rule, 32,773 → 3 draws, translucent order, slab/cube, 4 scenes × 4 tiers, 4 refused, refusals); R03-F06.host-scenes-r2 exit=0
  `Packages/VisualCore/Tests/VisualCoreScenesTests/BatchPlannerTests.swift` (agent B):
  - **Budget table:** 16 entries, equal to `docs/architecture/family-budgets-round3.json`, read through `#filePath`.
    Tiers 1–3 equal ⌊tier-0 × `ParticleBudget.standard.share(tier:)`⌋ for instances and vertices, and draw calls are
    the same on every tier.
  - **Splitting:** 32,773 instances with cap 16,384 give 3 draws covering every instance once.
  - **Translucent order:** equals an independent sort by bounds-centre view z. A slab-and-cube fixture shows the
    translation order differs from the bounds order (counterexample 2).
  - **Opaque before translucent.**
  - **Budgets:** each family's representative scene plans within budget on tiers 0–3; one enlarged scene per family
    is refused with `overBudget`, naming the quantity.
  - **Refusals:** tier 4, maximum 0, empty mesh, no models, NaN model, cap 0, unknown budget.
- [X] T-R03F06-006 [US3] [US4] Write `Packages/VisualCore/Sources/VisualCoreScenes/BatchPlanner.swift` and — Verified 2026-12-01: BatchPlanner.swift and family-budgets-round3.json (16 entries); R03-F06.host-scenes-r2 exit=0
  `docs/architecture/family-budgets-round3.json` (agent B) per the contract and data-model.md. Tier-0 values are "Wave
  mathematics 4,096 / 48 / 262,144; Chromatic logic 2,048 / 64 / 196,608; Temporal puzzles 4,096 / 48 / 196,608;
  Crystal solids 8,192 / 32 / 262,144". Evidence: `--name host-scenes-r2`.

## Phase 4: User Story 4 — real GL frames of the family scenes (P2)

- [X] T-R03F06-007 [US4] Write — Verified 2026-12-01: FamilyBatchFrameTests: 4 family frames at tier 3 (coverage, near-over-far pixel, 0 leaked) and defaultCap == maxInstances; frames inspected from the result bundle
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/FamilyBatchFrameTests.swift` (agent C):
  - Draw the four family scenes of clarification 5 with `InstancedMeshRenderer`, following the plan from
    `BatchPlanner.plan` at tier 3, into a 128 × 128 RGBA8 target.
  - Assert per frame: at least 5% of pixels covered; the fixed near-over-far pixel shows the near colour; 0 leaked GPU
    objects.
  - Print `PROBE <family> <runtime> 128x128 sha256=<hex>` and attach the frame.
  - Assert `BatchPlanner.defaultCap == InstancedMeshRenderer.maxInstances`.
- [X] T-R03F06-008 Integration acceptance: run `--name frames-27` and `--name frames-26` with — Verified 2026-12-01: R03-F06.frames-27 and frames-26 exit=0, 5 tests each, 4 PROBE lines per runtime (hashes equal on both runtimes)
  `scripts/xcodebuild_package.py --package Packages/VisualCoreRendering --scheme VisualCoreRendering-Package
  --destination sim-27.2|sim-26.5 --action test --only-testing VisualCoreRenderingTests/FamilyBatchFrameTests`
  (SC-R03F06-007).

## Phase 5: User Story 5 — the audit (P2)

- [X] T-R03F06-009 [US5] Write `docs/architecture/batching-picking-audit-round3.md` (lead). It covers: — Verified 2026-12-02: docs/architecture/batching-picking-audit-round3.md (4 families, budget table, MRT decision, references, refusals, 8 PROBE lines, suite timings)
  - the four families, with the reused renderers and primitives and the new types;
  - the budget table;
  - the MRT decision;
  - the reference and refusal counts;
  - the 8 `PROBE` lines;
  - the host pick timing from the logs (not asserted).

## Phase 6: Regression, documentation and close

- [X] T-R03F06-010 Run `--name public-api` (after `check_public_api.py --update`) and `--name documented-api -- — Verified 2026-12-02: baseline +41 declarations, 0 removed, 0 undocumented; R03-F06.public-api and documented-api exit=0
  python3 scripts/check_documented_api.py --sources Apps/VisualCore`.
- [X] T-R03F06-011 Run `--name rendering-27` and `--name rendering-26`: the full VisualCoreRendering package tests. — Verified 2026-12-02: R03-F06.rendering-27 and rendering-26 exit=0 (full VisualCoreRendering package, both runtimes)
- [X] T-R03F06-012 Run `--name host-full -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-02: R03-F06.host-full exit=0
- [X] T-R03F06-013 Reference regression chunk 1 (`--name reference-1`). — Verified 2026-12-02: R03-F06.reference-1 exit=0
- [X] T-R03F06-014 Reference regression chunk 2 (`--name reference-2`). — Verified 2026-12-02: R03-F06.reference-2 exit=0
- [X] T-R03F06-015 Script tests, run alone: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-02: R03-F06.script-tests exit=0 (run alone)
- [X] T-R03F06-016 Docs: render the `docs/catalog/shared-feature-map.json` F06 note with `scripts/render_autocreator.py`; — Verified 2026-12-02: shared-feature-map F06 note rendered into Auto-Creator.md 13.5, docs/automatedtesting.md, README; R03-F06.docs exit=0
  update `docs/automatedtesting.md` and README; evidence `--name docs -- python3 scripts/validate_autocreator.py`.
- [ ] T-R03F06-017 {device} After ImplementationLock-100: frame time of each family's tier budgets on D1–D3, recorded
  in the device campaign (spec override).
- [X] T-R03F06-018 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record. — Verified 2026-12-02: /speckit-converge clean (0 findings, nothing appended); sealed and recorded

## Dependencies and parallel work

001 → 002 → {003 → 004 (A), 005 → 006 (B)} → 007 (C) → 008 → 009 → 010 … 016, 018. 017 stays open. MVP: US1 + US2.

Coverage of the functional requirements:

| Requirement | Tasks |
|---|---|
| FR-R03F06-001 … 004 | 003, 004 |
| FR-R03F06-005, 006 | 005, 006 |
| FR-R03F06-007 | 003, 005 |
| FR-R03F06-008 | 003, 004, 006 |
| FR-R03F06-009 | 007, 008 |
| FR-R03F06-010 | 009 |
| FR-R03F06-011 | 007, 011 |
| FR-R03F06-012 | 010, 013, 014 |
