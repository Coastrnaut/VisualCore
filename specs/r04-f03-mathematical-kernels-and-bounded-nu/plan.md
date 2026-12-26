# Implementation Plan: R04-F03 — Mathematical kernels and bounded numeric solvers (Round 4)

**Branch**: `r04-f03-mathematical-kernels-and-bounded-nu` (spec directory only; work on `main`) | **Date**: 2026-12-26 |
**Spec**: [spec.md](spec.md)

**Input**: `specs/r04-f03-mathematical-kernels-and-bounded-nu/spec.md` (five clarifications of 2026-12-26, binding).

**Note**: written by `/speckit-plan`; the canonical overrides of the invocation (ADR-0009, Auto-Creator.md §13, §19,
§21) apply.

## Summary

Extend VisualCore with the four kernels the Round 4 audit found genuinely missing and family-shared (disposition
"extend", Auto-Creator.md §13 row Rnn-F03). Each kernel is exact or has a stated bound and a replay hash:

- **K1 `PolytopeContact`:** the exact contact class and region of two `ExactPolytope` values.
- **K2 `ExactPolytope.placed(rotation:translation:)`:** exact placement by the 24 proper lattice rotations, with
  `LatticeSymmetry.properRotations`.
- **K3 `MaskHausdorff`:** the exact boundary distance of two `CoverageMask` values, by an O(width · height) distance
  transform.
- **K4 `LatticeRefraction`:** an exact Snell / total-internal-reflection verdict, the exact reflection and a
  2¹⁵-scaled lattice direction with an angle bound.

K1, K2 and K4 go in VisualCoreMath; K3 goes in VisualCoreScenes. Everything else Round 4 needs reuses named
declarations. That includes the volume adapter (clarification Q1) and the sun-direction adapter. The audit becomes
`docs/architecture/math-audit-round4.md`.

The independent model predicts every golden hash (prediction digest `0f2b5cce…e8dc607`). A plan-time scratch build
compiled the contract and reproduced the K1 and K2 hashes ([research.md](research.md) §0).

## Technical Context

**Language/Version**: Swift 6 (language mode 6, strict concurrency), swift-testing; Python 3 (stdlib) for the model.

**Primary Dependencies**:

- VisualCoreMath: `ExactPolytope`, `HalfSpace`, `RationalPoint`, `LatticeSymmetry`, `GridPoint`, `StableHash`.
- VisualCoreScenes: `CoverageMask`, `MaskComparison`, `ShadowError`.
- No new module, target, product or dependency.

**Storage**: none. Results are values; only their canonical bytes are hashed.

**Testing**:

- Host: `swift test --package-path Packages/VisualCore` filtered to `VisualCoreMathTests` and `VisualCoreScenesTests`.
- Simulators: the same targets on iOS 27.2 and iOS 26.5, scheme `VisualCore-Package`, through
  `scripts/xcodebuild_package.py`.

**Target Platform**: iOS 26+ (the app), macOS 15+ (the host). `Int128` and `UInt128` are available on both.

**Project Type**: shared library (Swift package modules of the single VisualCore app, ADR-0009).

**Performance Goals** (host, measured and recorded, not asserted, SC-R04F03-008):

- each kernel's suite < 2 s;
- K3 on two 2,048 × 2,048 masks < 1 s;
- K1 on two 64-cut solids: a few milliseconds;
- K4: O(1).

Measured 2026-12-26 (each suite alone, `--no-parallel --filter`): contact 1.127 s, placement 0.043 s,
refraction 0.004 s, Hausdorff 0.760 s; K3 on two 2,048² masks 0.225 s on the host and 0.28 … 0.30 s on the
simulators.

**Constraints**:

- Exact integer decisions; no platform trigonometric or transcendental function; one exact integer square root (K4).
- Pure `Sendable` values, no global mutable state, no UIKit, GPU or time source.
- No `Int128` in a new public signature.
- Fail closed: a typed error and no partial result.

**Scale/Scope**:

- 4 new source files, 4 new test files and 1 edited source file (`ExactPolytope.swift`, access and canonical bytes).
- 1 audit document and 1 model file.
- About +26 API baseline lines (32 declarations; 6 normalize to existing or shared entries; analyze A3).
- Coverage: 51 audited needs, 25 games, 8 families.

## Constitution Check

*GATE: passed before Phase 0; re-checked after Phase 1 design.*

| Principle | Check | Result |
|---|---|---|
| I Proven renderer only | No renderer change; the kernels draw nothing. | PASS |
| II App-neutral public API | General math names, `///` on every public declaration (range, exactness or bound, cost), API baseline updated. | PASS |
| II-a Preserve the reference | `External/projectm-ios` untouched; seven-step reference regression in two chunks. | PASS |
| III GPU lifecycle and threads | No GPU code; `Sendable` values, no shared state. | PASS |
| IV Host-testable, test-first | Pure; tests written before each kernel and run on the host first, then on both simulators. | PASS |
| V Implementation before devices | No device item; nothing installed on a device before ImplementationLock-100. | PASS |
| VI Evidence over assertion | Golden hashes predicted by an independent model, compared on 3 platforms; the plan's scratch checks are not evidence. | PASS |
| VII Native, accessible UI | No UI (accessibility not applicable, stated in the spec). | PASS |
| VIII Public APIs, privacy, truthful capabilities | Swift standard library and Foundation only; no simulator value presented as a device value. | PASS |
| IX Bounded untrusted input | Every input range is checked before arithmetic; typed errors name the field; no clamp, wrap or fallback. | PASS |
| X Licensing and provenance | Original code; the distance transform is a published algorithm, cited in the source header. | PASS |
| XI One app, stable identity | No target change. | PASS |
| XII One purchase, no advertising | Unaffected. | PASS |
| XIII Code-driven visuals | Not applicable (math); the render features own portrayal. | PASS |

Post-design re-check (after data-model.md and the contracts): unchanged, all PASS. No new ADR is needed. Nothing
replaces or forks the renderer, no module is added, and the dependency direction is unchanged.

## Architecture, call and data flow

```text
Round 4 game cores (CPU, deterministic; never the renderer)
  Crystal solids ──▶ ExactPolytope ──clipped(by:)──▶ ExactPolytope
                 ├──▶ K2 ExactPolytope.placed(rotation:translation:) ──▶ ExactPolytope (canonical)
                 │        uses LatticeSymmetry.properRotations ◀── LatticeSymmetry.symmetries(of:)
                 └──▶ K1 PolytopeContact(p, q) ──▶ ContactClass + region ExactPolytope
                          uses internal ExactPolytope.cut(by:) on all planes of q (≤ 140)
  Shadow construction ──▶ ShadowProjector ──▶ CoverageMask.fill ──▶ MaskComparison (IoU)
                                                          └──────▶ K3 MaskHausdorff(a, b) (boundary distance)
  Wave optics, Diamond Pulse, Prism Terrace, Prism Pathways
      ──▶ K4 LatticeRefraction(direction:normal:numerator:denominator:)
              ──▶ .refracted(Q: GridPoint, |Q|∞ = 2¹⁵) ──▶ HalfSpace.firstExits(from:along:planes:)
              ──▶ reflection R (exact)
  every result ──canonicalBytes──▶ StableHash.sha256Hex ──▶ replay hash / golden fixture hash
renderer (R04-F04 … F06, each game's presentation) reads snapshots only; it never decides contact, placement, match
or refraction (CPU and renderer isolation)
```

Package dependency graph (unchanged; no new edge):

```text
VisualCoreMath (stdlib, StableHash)  ◀── VisualCoreScenes (CoverageMask, MaskHausdorff) ◀── game packages
        ▲                                         │
        └──────────── VisualCoreSimulation ◀──────┘   (existing edges: Scenes → Math, Scenes → Simulation)
```

Context lifecycle: there is no GPU or EGL context. The kernels are synchronous pure functions, callable from any
thread or actor. The renderer isolation is structural: VisualCoreMath and VisualCoreScenes do not link
VisualCoreRendering.

## Project Structure

### Documentation (this feature)

```text
specs/r04-f03-mathematical-kernels-and-bounded-nu/
├── spec.md              # /speckit-specify + /speckit-clarify
├── plan.md              # this file (/speckit-plan)
├── research.md          # Phase 0: audit summary, decisions N1 … N11
├── data-model.md        # Phase 1: types, working memory, canonical bytes
├── quickstart.md        # Phase 1: evidence commands
├── contracts/           # Phase 1: one contract per kernel + Swift signature stubs + the ExactPolytope access diff
│   ├── k1-polytope-contact.md, k2-polytope-placement.md, k3-mask-hausdorff.md, k4-lattice-refraction.md
│   └── ExactPolytope+Contact.swift, ExactPolytope+Placement.swift, CoverageMask+Hausdorff.swift,
│       LatticeRefraction.swift, ExactPolytope-access.diff   (stubs: reference only, not compiled from here)
├── model/r04f03_model.py # the independent model (lead copies it from the specify work; stdlib only)
├── checklists/requirements.md
└── tasks.md             # Phase 2 (/speckit-tasks; not created here)
```

### Source Code (repository root)

Every file has one owner. Agents draft only their own two files, in isolated copies, and never commit; the lead owns
every shared file, every run and every commit.

| File | Change | Owner | Content |
|---|---|---|---|
| `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope.swift` | modify | lead | `planes` and `rebuilt` internal; `cut(by:)`; `canonicalBytes()` (N8) |
| `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Contact.swift` | new | agent A | ContactClass, PolytopeContact (K1) |
| `Packages/VisualCore/Tests/VisualCoreMathTests/PolytopeContactTests.swift` | new | agent A | tests: 10 fixtures, oracle, hash, edge cases |
| `Packages/VisualCore/Sources/VisualCoreMath/ExactPolytope+Placement.swift` | new | agent B | PlacementError, properRotations, isProper, placed(...) (K2) |
| `Packages/VisualCore/Tests/VisualCoreMathTests/PolytopePlacementTests.swift` | new | agent B | tests: 24 rotations, three oracles, hash, 4 refusals |
| `Packages/VisualCore/Sources/VisualCoreScenes/CoverageMask+Hausdorff.swift` | new | agent C | MaskHausdorff (K3) |
| `Packages/VisualCore/Tests/VisualCoreScenesTests/MaskHausdorffTests.swift` | new | agent C | tests: 5 fixtures, oracle, hash, 2 refusals, 2,048² run |
| `Packages/VisualCore/Sources/VisualCoreMath/LatticeRefraction.swift` | new | agent D | RefractionField, RefractionError, LatticeRefraction (K4) |
| `Packages/VisualCore/Tests/VisualCoreMathTests/LatticeRefractionTests.swift` | new | agent D | tests: 8 fixtures, 7 refusals, 1,296-case grid, hash |
| `specs/r04-f03-mathematical-kernels-and-bounded-nu/model/r04f03_model.py` | new | lead | copy of the specify model, unchanged |
| `docs/architecture/math-audit-round4.md` | new | lead | the audit (drafted at plan time) |
| `docs/api/visualcore-public-api.txt` | modify | lead | check_public_api.py --update (+26 lines, A3) |
| `Packages/VisualCore/README.md` | modify | lead | the four kernels (FR-R04F03-012) |
| `docs/catalog/shared-feature-map.json`, `Auto-Creator.md` (rendered) | modify | lead | F03 note "As built by R04-F03" |
| `docs/automatedtesting.md`, `README.md` | modify | lead | testing lessons; status row and date |

No change to `Package.swift`, XcodeGen projects (`project.yml`), app targets, `scripts/` or CI workflows. The new
tests join existing test targets: `VisualCoreMathTests` and `VisualCoreScenesTests` are already in the host run, the
simulator scheme and the CI package job. No CI filter edit is needed.

**Structure Decision**: extend the two existing pure modules in place (the Clarifications rule out a new module). K1
and K2 are extensions of `ExactPolytope` in their own files. They reach its internal members (N8) instead of growing
the 450-line file. K3 sits beside `CoverageMask` in VisualCoreScenes, because VisualCoreMath must not depend on
VisualCoreScenes. K4 stands alone in VisualCoreMath and uses `GridPoint` like `HalfSpace.firstExits`.

## Interfaces

Exact public signatures, internal helpers, refusal order and fixtures:
[k1-polytope-contact.md](contracts/k1-polytope-contact.md),
[k2-polytope-placement.md](contracts/k2-polytope-placement.md), [k3-mask-hausdorff.md](contracts/k3-mask-hausdorff.md),
[k4-lattice-refraction.md](contracts/k4-lattice-refraction.md).
The Swift stubs in `contracts/` carry the planned `///` documentation. A scratch copy of the package with the stubs and
the [access diff](contracts/ExactPolytope-access.diff) built with `swift build` (exit 0, 2026-12-26). There is no GLSL
boundary: the kernels have no shader twin, and the render features portray their results.

## Fail-closed paths

| Kernel | Refused input (typed error, checked before arithmetic) | Cannot occur by construction |
|---|---|---|
| K1 | none: every pair of valid solids fits (N2) | a class outside the five; a non-canonical region; an overflow (proof: every vertex in P's box) |
| K2 | index ∉ 0 … 23 → `rotationIndex(i)`; mirror → `improper`; box beyond ±2¹⁵ → `box`; offset beyond ±2³⁰ → `offset` | a vertex off the lattice; a placed solid that is not canonical |
| K3 | different region or size → `ShadowError.mismatchedMasks` | a negative distance; a value above 2 · 2,047²; a work buffer above width × height |
| K4 | component beyond ±2¹⁵ → `component(field)`; p or q ∉ 1 … 1,024 → `ratio(field)`; zero vector → `zero(field)`; d·n ≥ 0 → `notIncoming` | a refracted direction whose largest component is not exactly 2¹⁵; an intermediate beyond `Int128` |

`ExactPolytope.canonicalBytes()` keeps R03-F03's `hashRange` guard, which the limits make unreachable. No kernel
clamps, wraps or falls back to `Double`.

## Numeric stability and bounds

| Kernel | Arithmetic | Largest intermediate | Result |
|---|---|---|---|
| K1 | R03-F03 Cramer's rule and side tests in `Int128` | < 2¹¹¹ for any plane count (every vertex lies in P's box) | exact |
| K2 | signed permutations and integer translation; `Int128` points | box ±2¹⁵ and offsets ±2³⁰ checked first, then R03's bound < 2¹¹¹ | exact |
| K3 | integer distance transform | ≤ 2 · 2,047² = 8,380,418 (`Int32`); separator numerator < 2²⁶ | exact (cell units) |
| K4 | K = q²DN − p²(DN − s²); √(K·2⁴⁰) on `UInt128`; T, Q in `Int128` | K < 2⁸⁴, K·2⁴⁰ < 2¹²⁴, abs(T) < 2⁸⁰, abs(T·2¹⁵) < 2⁹⁵, abs(R) < 2⁴⁸ | exact verdict, critical angle and R; Q within 1/(2²¹·q·√(DN)) + √3·2⁻¹⁶ rad |

The adapter for volume stays `Double` (clarification Q1). The model found a relative error of 0 on 3 solids; that is
evidence, not a bound, and games keep a three-valued volume match.

## Memory budget

- **K1, K2:** O(V + P) values per call: at most 140 planes and the solid's vertices (R03's 64-cut fixture has 29).
- **K3:** one `Int32` buffer of width × height (16 MiB at the 2,048 limit, 256 KiB at 256 × 256) and two row arrays.
- **K4:** no allocation beyond the result.
- **Allocation:** nothing is cached between calls, and there is no global mutable state (`properRotations` is an
  immutable `let`).

## Tests by layer and commands

Evidence runs through `python3 scripts/migration_ledger.py run-check --gate R04-F03 --name <name> -- <argv>`. The names
and argv forms follow R03-F03 as executed. The `timeout 540` prefix on SwiftPM commands follows the bounded-wait rule,
as in R03-G21-03.

| Name | Argv | Proves |
|---|---|---|
| `baseline-host` | `timeout 540 swift test --package-path Packages/VisualCore` | the package passes before any change |
| `model` | `python3 specs/r04-f03-mathematical-kernels-and-bounded-nu/model/r04f03_model.py` | predictions and digest `0f2b5cce…`; the R03 layout cross-check |
| `host-math` (`-r2`, `-r3` as kernels land) | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreMathTests` | K1, K2, K4 and R03's 64-cut hash unchanged |
| `host-scenes` | `timeout 540 swift test --package-path Packages/VisualCore --filter VisualCoreScenesTests` | K3; `PolytopeMeshesTests` unchanged after the access edit |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/VisualCore --build-tests --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no slow-to-type-check expression in the new tests (CI rule) |
| `math-27` | `python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme VisualCore-Package --destination sim-27.2 --action test --result-name r04f03-math-27 --only-testing VisualCoreMathTests --only-testing VisualCoreScenesTests` | the same hashes on iOS 27.2 |
| `math-26` | the same with `--destination sim-26.5 --result-name r04f03-math-26` | the same hashes on iOS 26.5 |
| `public-api` | `python3 scripts/check_public_api.py` (after `--update`) | only added lines; 0 undocumented |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Apps/VisualCore` | the documented-API check passes |
| `audit-names` | `python3 scripts/check_doc_names.py docs/architecture/math-audit-round4.md` | every cited name exists (SC-R04F03-007) |
| `host-full` | `timeout 540 swift test --package-path Packages/VisualCore` | the whole package after the change |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | reference regression, chunk 1 |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | reference regression, chunk 2 |
| `script-tests-a`, `-b`, `-c` | `python3 scripts/test_scripts.py -k __main__.[A-L]*`, `-k __main__.[M-Z]*`, `-k tool_tests_*` | script tests, run alone |
| `docs` | `python3 scripts/validate_autocreator.py` | steering documents agree |
| `catalog` | `python3 scripts/build_catalog.py --check` | last before the record (catalog hash) |

- **Simulator matrix:** iOS 27.2 (`sim-27.2`) and iOS 26.5 (`sim-26.5`), in parallel. They are package tests, not
  app tests: no app build, no UI tests, no system accessibility audits (those wait for devices). No reference
  regression is needed beyond the two chunks.
- **As run (2026-12-26):** the two runtimes ran one after the other, each from a `git archive` of HEAD outside
  ~/Documents, because simulator processes stalled on `open()` under ~/Documents that day (the parallel attempts
  timed out preparing the test runner). The reference chunk 2 ran from an APFS clone for the same reason.
- **XcodeGen:** no target link changes (the tests join existing package test targets).
- **Device automation:** prepared but disabled. There is no device step and none is prepared; pure CPU math has no
  device-only property. The device campaign after ImplementationLock-100 exercises the kernels only through the
  games that use them.
- **Fixture format:** fixed integer literals in the test files, the same values as the model (contracts). There are
  no fixture files, no random generation and no wall-clock assertion. Plain loops and explicit types follow the CI
  type-check rule.

## Phases

1. **Setup (lead):**
   - `baseline-host`;
   - copy the model into `model/` and run `model`;
   - apply the `ExactPolytope.swift` access edit (N8);
   - `host-math` with R03's 64-cut hash unchanged;
   - commit.
2. **Kernels (agents A … D in parallel):** each agent writes its tests first, then its source, in an isolated copy
   that holds the lead's edit. The lead retests every result: `host-math`, `host-scenes` and `type-check-scan`.
3. **Platforms (lead):** `math-27` and `math-26` in parallel.
4. **API and documents (lead):**
   - `check_public_api.py --update`, then `public-api`;
   - `documented-api`;
   - the audit document and `audit-names`;
   - the VisualCore README, `docs/automatedtesting.md`, the shared-feature map rendered into Auto-Creator.md, and
     the repository README.
5. **Regression and close (lead):**
   - `host-full`, `reference-1`, `reference-2`, the script tests, `docs`, `catalog`;
   - converge and implement in rounds until nothing is appended;
   - seal and record.

## Pre-mortem (Round 4 families, visual complexity)

*Six months on, Round 4 shipped late; why?*

- **Crystal solids (7 games):** dense instanced lattices of bevelled pieces tempted a game to call K1 for every pair
  on every frame. With 30 pieces that is 435 exact intersections per frame, and the frame budget broke.
  - Prevention: K1's documentation states its cost, and the audit states that contact is decided per move, never per
    frame. A game prefilters pairs by integer box overlap.
  - The renderer animates the last decided state; it does not re-decide it.
- **Shadow construction (5 games):** soft-shadow portrayal at screen resolution pushed a game to build 2,048² masks for
  the K3 win test on every drag: a 16 MiB buffer and a full transform per drag event.
  - Prevention: the mask resolution is the game's rule resolution (typically 128² … 256²). K3 runs on commit, not per
    drag. Its cost and memory are documented.
- **Wave optics, Diamond Pulse, Prism Terrace, Prism Pathways (5 games):** caustics and dispersion were drawn as if
  they were the solved beam, so the beam on screen and the beam that wins disagreed.
  - Prevention: K4 plus `HalfSpace.firstExits` own the beam. Dispersion is a portrayal-only render feature (audit
    need 48).
  - Each game bounds its bounces and hashes the beam path.
- **Temporal puzzles and Chromatic logic (8 games):** ghost trails and colour streams multiplied draw calls. No math
  kernel is involved; the reuse verdicts and R04-F06's batching budget carry it.
- **What this feature cannot prevent:** a game's tolerance policy for the `Double` volume adapter, and visual aliasing
  of correct results. Both are owned by each game's spec and the render features.

## Rollback

Revert the commits. The four kernels are additive. The `ExactPolytope.swift` edit only widens access and splits
`hash()` into `canonicalBytes()` plus SHA-256; R03's golden hash guards it. Nothing else depends on the new symbols
until a Round 4 game adopts them.

## Open points for /speckit-tasks and /speckit-analyze

- **O1 — K1 regions as inputs.** A K1 region carries up to 140 planes. Passing it to K1 again is accepted and costs
  more; it is never refused (N2). Decide whether the K1 documentation is enough or a test should pin the cost.
  Proposal: document it and add one test of a region intersected again. Outcome: done; a region passed in again
  reaches `cutCount` 274, and the `cutCount` documentation says so.
- **O2 — K3 timing on the host.** `swift test` builds in debug mode, so two 2,048² transforms may approach the 1 s of
  SC-R04F03-008.
  - Proposal: measure in `host-scenes` and record the value.
  - If it exceeds 1 s, use `withUnsafeMutableBufferPointer` in the two passes. The result is unchanged and the hash
    guards it.
  - The test never asserts time.
- **O3 — The spec's "Proposed files"** omits the `ExactPolytope.swift` edit and the internal access change. Reconcile
  at analyze: add it to the spec's modified list, or record the deviation in research N8.
- **O4 — K2 naming.** The spec calls K2 `PolytopePlacement`. The contract has no type of that name: the API is
  `ExactPolytope.placed(rotation:translation:)` and `placed(by:translation:)`, plus `LatticeSymmetry.properRotations`.
  The audit and README name these members. Confirm at analyze.
- **O5 — `canonicalBytes` form.** It is a throwing method on `ExactPolytope` and `PolytopeContact` (the polytope
  bytes can throw `hashRange`). It is a property on `MaskHausdorff` and `LatticeRefraction`, which cannot fail.
  Analyze may prefer one form; the plan keeps the Swift convention (throwing work is a method).
- **O6 — Audit notes typo.** The private specify notes (§4) abbreviate the K4 hash as `bc34a340…daa07d004`. `out.txt`
  and the spec give `bc34a3407f87…4e43562a`. The audit document uses `out.txt`; the notes are not committed.
- **O7 — Shared-feature map and Auto-Creator.** The F03 note "As built by R04-F03" names the four kernels and the two
  adapters. It is rendered with `scripts/render_autocreator.py`, then `docs` and `catalog` run last (catalog-hash
  rule).
- **O8 — Task ids.** Proposal:
  - T-R04F03-001 baseline and model;
  - 002 access edit;
  - 003 … 010 tests then source for K1 … K4 (agents A … D);
  - 011 platforms;
  - 012 API;
  - 013 audit;
  - 014 … 019 regression and documents;
  - 020 converge.

## Complexity Tracking

None. No constitution violation.
