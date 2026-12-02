# Tasks: R03-F03 — Mathematical kernels and bounded numeric solvers (Round 3)

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/math-api.md](contracts/math-api.md), [quickstart.md](quickstart.md)

Evidence: `python3 scripts/migration_ledger.py run-check --gate R03-F03 --name <check> -- <command>`. Commit and push
after each task (no trailers). Tests come before the code they prove. Agents draft only their own two files in
isolated copies: agent A `HarmonicKernel.swift` and its tests, agent B `SegmentDistance.swift` and its tests, agent C
`ExactPolytope.swift` and its tests; the three never touch the same file. The lead owns the audit, the API baseline,
documents, every run and commit. Tests use fixed golden inputs (no random generation; where many inputs are needed a
documented integer formula enumerates them).

## Phase 1: Setup

- [X] T-R03F03-001 Baseline before changes: `--name baseline-host -- swift test --package-path Packages/VisualCore`; — Verified 2026-12-01: R03-F03.baseline-host exit=0
  research.md §0 re-verified.

## Phase 2: User Story 1 — A harmonic curve gives the same samples on every device (P1) 🎯

- [X] T-R03F03-002 [P] [US1] Tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/HarmonicKernelTests.swift` — Verified 2026-12-01: HarmonicKernelTests pass: 65,536 phases within 16 Q30 units, quarter turns exact, wrap, 10,000-point bound, refusals; golden 4,096-sample hash c32827a5… (equal to an independent exact emulation)
  (agent A, swift-testing): `sinCos` at all 65,536 phases within 2⁻²⁶ × 2³⁰ of `Double` sin/cos; exact values at 0,
  16,384, 32,768, 49,152; phase wrap (65,536 ≡ 0, negative phases); a 3-harmonic path's first 4 samples equal golden
  values and the 4,096-sample hash equals a committed constant; the error bound holds for 10,000 points of fixed inputs;
  refusals: count 0 and 9, amplitude 32,769, frequency 1,025, phase 65,536, negative tick.
- [X] T-R03F03-003 [US1] Write `Packages/VisualCore/Sources/VisualCoreMath/HarmonicKernel.swift` (agent A) per — Verified 2026-12-01: HarmonicKernel.swift (CORDIC in 2^62 angle units, Q60 datapath rounded to Q30; deviation from research D1 recorded in N1); R03-F03.host-math exit=0
  contracts/math-api.md and research D1/D2 ("`count` 1…8; `amplitude` −2¹⁵…2¹⁵; `frequency` 0…1,024; `phase` 0…N−1,
  N = 65,536; ticks 0…2³¹ − 1"); every public symbol with `///` naming its range, bound and cost; `--name host-math --
  swift test --package-path Packages/VisualCore --filter VisualCoreMathTests`.

## Phase 3: User Story 2 — A swept path can be tested against waypoints and forbidden volumes (P1)

- [X] T-R03F03-004 [P] [US2] Tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/SegmentDistanceTests.swift` — Verified 2026-12-01: SegmentDistanceTests pass: 8 closed-form cases both orders, nearly-parallel case, 2 uncertain cases, refusals
  (agent B): 8 closed-form cases (point on segment, point beyond each end, crossing segments, skew segments, parallel
  overlapping, parallel disjoint, both zero-length) within the bound; 2 cases constructed inside the error band give
  `uncertain`; refusals: non-finite coordinate, coordinate beyond 10⁶, negative radius.
- [X] T-R03F03-005 [US2] Write `Packages/VisualCore/Sources/VisualCoreMath/SegmentDistance.swift` (agent B) per the — Verified 2026-12-01: SegmentDistance.swift; R03-F03.host-math exit=0 (host-math-r2 not needed: both kernels landed in one run)
  contract and clarification 3 ("finite coordinates of magnitude ≤ 10⁶; radius finite ≥ 0"; bound
  `64 × 2⁻⁵³ × (S + L)²`); `--name host-math-r2`.

## Phase 4: User Story 3 — A convex crystal is clipped exactly (P1)

- [X] T-R03F03-006 [P] [US3] Tests first in `Packages/VisualCore/Tests/VisualCoreMathTests/ExactPolytopeTests.swift` — Verified 2026-12-01: ExactPolytopeTests 17 pass: tetrahedron 4/4, vertex-through cut 8/6, face-equal and no-op cuts equal, empty, edge-meeting cuts 10/7 then 11/8, brute-force oracle, refusals; golden 64-cut hash 4f221f44… (equal to an independent exact prototype)
  (agent C): a unit cube cut by x + y + z ≤ 1 gives 4 vertices and 4 faces; a cut through one vertex leaves 8 vertices
  and 6 faces (no zero-area face); a cut equal to a face changes nothing; an all-removing cut gives `isEmpty`; a no-op
  cut gives an equal polytope; two cuts meeting at an edge; a 64-cut sequence (planes from a documented integer formula)
  gives a committed hash; refusals: zero normal, |a| = 32,769, |d| = 2³⁰ + 1, the 65th cut, an empty box.
- [X] T-R03F03-007 [US3] Write `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope.swift` (agent C) per the — Verified 2026-12-01: ExactPolytope.swift (Int128 Cramer and side tests, gcd-reduced faces, CCW order); R03-F03.host-math-r3 exit=0 (231 math tests)
  contract and clarification 4 ("|a|, |b|, |c| ≤ 2¹⁵, |d| ≤ 2³⁰, at most 64 cuts, an axis-aligned integer box"; `Int128`
  determinants; canonical bytes per clarification 5); `--name host-math-r3`.

## Phase 5: Integration acceptance on three platforms (US1–US3)

- [X] T-R03F03-008 `--name math-27` and `--name math-26`: `scripts/xcodebuild_package.py --package Packages/VisualCore — Verified 2026-12-01: R03-F03.math-27 and R03-F03.math-26 exit=0: 231 math tests each with the same committed hashes as the host
  --scheme VisualCore-Package --destination sim-27.2|sim-26.5 --action test --only-testing VisualCoreMathTests`; the
  same committed hashes pass on the host and both simulators (SC-R03F03-001, 004).

## Phase 6: User Story 4 — Every kernel states its bounds and refuses bad input (P2)

- [X] T-R03F03-009 [US4] Review the three files' documentation against FR-R03F03-010 (range, bound or exactness, cost — Verified 2026-12-01: 0 undocumented of 4233 public declarations (+68); refusal tests 15 + 6 + 13 = 34; R03-F03.public-api and R03-F03.documented-api exit=0
  on every public symbol) and count the refusal cases (at least 12, SC-R03F03-005); `--name public-api --
  python3 scripts/check_public_api.py --update` then `check_public_api.py`, and `--name documented-api --
  python3 scripts/check_documented_api.py --sources Apps/VisualCore`.

## Phase 7: User Story 5 — The audit names what Round 3 reuses (P2)

- [X] T-R03F03-010 [US5] Write `docs/architecture/math-audit-round3.md` (lead): the four abstractions with their games, — Verified 2026-12-01: docs/architecture/math-audit-round3.md (4 abstractions, 3 kernels, hashes, per-platform results, host durations)
  the existing types reused, the three new kernels with their bounds, the committed hashes and the per-platform results
  (SC-R03F03-007), and the host durations of each suite and of the 4,096-sample path and 64-cut runs read from the
  `host-math` logs against the limits (SC-R03F03-008; no wall-clock assertion in the tests, which also run on slower CI
  runners).

## Phase 8: Regression, documentation and close

- [X] T-R03F03-011 `--name host-full -- swift test --package-path Packages/VisualCore`. — Verified 2026-12-01: R03-F03.host-full exit=0
- [X] T-R03F03-012 Reference regression chunk 1 (`--name reference-1`). — Verified 2026-12-01: R03-F03.reference-1 exit=0
- [X] T-R03F03-013 Reference regression chunk 2 (`--name reference-2`). — Verified 2026-12-01: R03-F03.reference-2 exit=0
- [X] T-R03F03-014 Script tests, run alone: `--name script-tests -- python3 scripts/test_scripts.py`. — Verified 2026-12-01: R03-F03.script-tests exit=0
- [X] T-R03F03-015 Docs: `docs/catalog/shared-feature-map.json` F03 note "As built by R03-F03" rendered with — Verified 2026-12-01: shared-feature-map F03 note rendered into Auto-Creator.md 13.5, docs/automatedtesting.md, README; R03-F03.docs exit=0
  `scripts/render_autocreator.py`, `docs/automatedtesting.md`, README; `--name docs -- python3
  scripts/validate_autocreator.py`.
- [ ] T-R03F03-016 Run `/speckit-converge` and `/speckit-implement` until nothing is appended; then seal and record.

No `[device]` or `[owner]` task: the kernels are pure CPU math, fully proven on the host and simulators.

## Dependencies and parallel work

001 → {002 → 003 (A), 004 → 005 (B), 006 → 007 (C)} → 008 → 009 → 010 → 011 … 016. Agents A, B and C run in parallel on
disjoint files. MVP: US1.

Coverage: FR-R03F03-001…004 → 002, 003; 005, 006 → 004, 005; 007…009 → 006, 007; 010 → 003, 005, 007, 009;
011 → 010; SC-R03F03-008 → 010; 012 → 011, 012, 013.

## Phase 9: Convergence

- [X] T-R03F03-017 Bring contracts/math-api.md in line with the built public API (the extra range constants and — Verified 2026-12-01: contract as-built section lists every extra baseline member; plan points to N1–N3 (validate_docs PASS)
  members now in the API baseline) and point plan.md and the contract to research N1–N3 for the CORDIC precision, the
  segment parallel threshold and the polytope hash header, per contracts/math-api.md and Clarifications Q3, Q5 (partial)
