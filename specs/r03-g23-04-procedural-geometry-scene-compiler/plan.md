# Implementation Plan: R03-G23-04 — Aurora Geode: procedural geometry scene compiler

**Branch**: `main` (owner ruling 2026-11-11) | **Date**: 2026-12-26 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `specs/r03-g23-04-procedural-geometry-scene-compiler/spec.md` (specify and
clarify sessions of 2026-12-26; C1 … C9 and Q1 … Q5 binding) and the archived `/speckit-plan` prompt of R03-G23-04 with
its canonical overrides (Auto-Creator.md §19.4).

## Summary

One setting of an Aurora Geode level becomes one deterministic, closed, budgeted scene. A new target `AuroraGeodeScene`
compiles (level, setting, tier) into nine part kinds (ground, crystal, panes, lattice, target, source, fan, aurora,
verdict) with integer records, a records digest and a scene digest. A new target `AuroraGeodeExperience` draws it
through the shared `PartMeshDrawing` and writes five stills on iOS 27.2. Every facet, exit, spill, aurora and judgement
is read from one `AuroraGeodeCrystal.readout` (AuroraGeodeCrystal.swift:171); the geometry decides none of them. The
crystal is an exact solid made from the level's own half-planes. **No VisualCore file changes**, so there is no lift,
no API baseline edit and no reference regression.

The plan's independent model (`.autonomy/private/lead-scripts/g2304`, research §Model) reproduces 26 committed facts
before it predicts anything: the catalog digest `264830f1…`, the readouts `8c06f581…` and `c2156876…`, ten
fingerprints, nine judgement digests and the resource hash. Predictions: 800 curriculum scenes with row sums 1,538,637 /
1,043,701 / 982,845 / 630,197 vertices; 9 … 20 parts; no step-down; largest scene 12,563 vertices (ag-077 target, row
0); rules bound 18,981 / 13,057 / 12,317 / 8,089 vertices in 22 parts; records digest `d94f22a1…`; counts digest
`529bc741…`; 1,897 cache keys per row; 341 probe lines.

## Technical Context

**Language/Version**: Swift 6 (strict concurrency), Swift Testing; the Xcode toolchain of the 2026-12-26 runs.
**Primary Dependencies**: `AuroraGeodeCore` (R03-G23-01 … 03, read only), `VisualCoreScenes` (shared builders, cache,
validation, framing, `FamilyBudget`), `VisualCoreMath` (`Vec3`, `HalfSpace`, `ExactPolytope`, `StableHash`,
`OrbitCamera`), `VisualCoreSimulation` (`CurriculumText`, `ReasonCodedError`), `VisualCoreRendering` (iOS only:
`PartMeshDrawing`, `MeshRenderer`).
**Storage**: none at run time; five PNG stills and `SHA256SUMS` under `docs/apps/aurora-geode/stills/ios27` (new
folder; `ios26` at X-R03-G23).
**Testing**: host `swift test` of `Packages/ExperiencesRound03` with a filter per row; one iOS 27.2 simulator pass
through an export's `scripts/xcodebuild_package.py`; script tests in three parts.
**Target Platform**: iOS 26.5 and 27.x (the unified app). The scene target is pure Swift and builds on macOS; the
experience target is empty on macOS (`#if os(iOS)`).
**Project Type**: a game's scene and experience targets in `Packages/ExperiencesRound03`.
**Performance Goals**: SC-R03G2304-008: compile time of the largest curriculum scene (ag-077 target, tier 0), printed
by a release run and read against 50 ms, never asserted. Value: 17.0 ms (`compile-time`).
**Constraints**: every part closed; every scene within `FamilyBudget.round3(.crystalSolids, tier:)`; equal bits in one
build configuration on host and iOS 27.2 (debug); no clock, no randomness, no global state; no device run before
ImplementationLock-100; every run under 540 s.
**Scale/Scope**: 100 levels, 200 start and target settings per row, 411 witness settings, 311 edits, ten kernel
fixtures; 63 new public declarations (Scene 52, Experience 11), none in VisualCore.

## Constitution Check

*GATE: before research, and again after design. Principles of `.specify/memory/constitution.md` 2.21.0.*

| Principle | Before research | After design |
|---|---|---|
| I Proven renderer only | pass: the shared part drawing on GL ES → ANGLE → Metal | pass: no new GLSL, no second renderer |
| II App-neutral public API | pass: no VisualCore change planned | pass: rows `vc-unchanged-scene`, `vc-unchanged-experience` and `api-baseline` prove it |
| II-a Preserve the reference | pass: no shared file changes, so no regression is due | pass: same proof |
| III GPU lifecycle and thread ownership | pass: GPU copies belong to `PartMeshDrawing` | pass: `@MainActor` drawing, no GL in the scene target |
| IV Host-testable, test-first | pass: the compiler is a pure function | pass: pieces and rules bound are probed before the compiler is written |
| V Implementation before devices | pass: no device task | pass: device steps are listed and disabled |
| VI Evidence over assertion | pass: model first, Swift as evidence | pass: unknown values are marked "after <row>"; simulator results are never called device results |
| VII Native, accessible UI | pass: no UI here; shape and place carry meaning | pass with a hand-over: R1 (north badges behind lit curtains) |
| VIII Public Apple APIs, privacy | pass | pass: no network, tracking or purchase code |
| IX Bounded untrusted input | pass: refusals before any build | pass: at most 22 parts, 81 pins, 12 rods, 28 of 64 half-space cuts |
| X Licensing and provenance | pass: geometry from the level's numbers | pass: no asset |
| XI One app | pass: library targets only | pass: no app target, bundle id, scheme or listing |
| XII One purchase, no ads | pass: premium through the shared controller, untouched | pass |
| XIII Code-driven visuals | pass | pass: procedural meshes only |

No deviation, before or after design.

## Project Structure

### Documentation (this feature)

```text
specs/r03-g23-04-procedural-geometry-scene-compiler/
├── spec.md, checklists/requirements.md                  (specify, clarify)
├── plan.md, research.md, data-model.md, quickstart.md   (this step)
├── contracts/scene.md                                   (this step)
└── checklists/scene.md, tasks.md                        (/speckit-checklist, /speckit-tasks)
```

### Source Code (repository root): one writer per file

| File | Writer | New / edited | Lines (estimate) |
|---|---|---|---|
| `Packages/ExperiencesRound03/Package.swift` (products after `AuroraGeodeCore`, targets after `AuroraGeodeCoreTests`) | lead | edited, in three steps | +35 |
| `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeScene.swift` (kinds, roles, part, source, detail, error, snapshot, key) | agent A | new | 260 |
| `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCompiler.swift` (layout, part builders, records, compile, camera, seams) | agent A | new | 800 |
| `Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCache.swift` | agent A | new | 200 |
| `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeSceneFixtures.swift` (independent rules and layout, shared walks) | agent B | new | 1,100 |
| `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeSceneTests.swift` | agent B | new | 1,200 |
| `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeScenePinSetTests.swift` | agent B | new | 20 |
| `Packages/ExperiencesRound03/AuroraGeode/SceneTests/AuroraGeodeSceneProbeTests.swift` (phases 1 and 2) | agent C | new | 400 |
| `Packages/ExperiencesRound03/AuroraGeode/Experience/AuroraGeodeGeometryDrawing.swift` | agent D | new | 210 |
| `Packages/ExperiencesRound03/AuroraGeode/ExperienceTests/AuroraGeodeStillTests.swift` | agent C | new | 190 |
| `docs/apps/aurora-geode/stills/ios27/*.png`, `SHA256SUMS` | lead (copied from the export) | new | 5 PNG |
| `.github/workflows/ci.yml` | lead | edited only after `ci-mirror-a` > 432 s | +6 / −1 |
| `docs/automatedtesting.md` (scene suites, commands, lessons, date) | lead | edited | +25 |
| `README.md` (R03-G23 row, date) | lead | edited | ±2 |
| this feature's documents | lead | — | — |

Not touched: `AuroraGeode/Core`, `AuroraGeode/CoreTests`, everything under `Packages/VisualCore`,
`Packages/VisualCoreRendering`, `docs/api`, `External` and `Vendor`.

## Architecture and data flow

```text
AuroraGeodeLevel + AuroraGeodeSetting + tier
  └─ AuroraGeodeSceneCache.snapshot(setting:tier:)          (compile = the same path without a cache)
       ├─ refuse: tier → setting (sources, aim, point, shared, locked)                        (D5)
       ├─ FamilyBudget.round3(.crystalSolids, tier:)                                           (D6)
       ├─ AuroraGeodeCrystal.readout(level, setting), once for all parts and records           (D3)
       │    → facets, exits[i][b], aurora[k], judgement (physical)
       ├─ records: nine kinds in scene order                                                   (D4)
       ├─ per detail row, from the tier's own row down
       │    ground, crystal, panes, lattice, target  ← levelBuilds[row]
       │    source i, fan i, aurora k                ← MeshCache(256), packed exact key        (D7)
       │    verdict                                  ← built per snapshot
       │    SceneMeshBuild.closed → SceneRowPlan.firstFitting(budget)
       └─ AuroraGeodeSceneSnapshot (parts, poses, readout hash, judgement, counts, bounds, digests)
AuroraGeodeGeometryDrawing (iOS) ── PartMeshDrawing<AuroraGeodeScenePartKey> ── MeshRenderer (GL ES → ANGLE → Metal)
```

## Package dependency graph

```text
AuroraGeodeExperience ─┬─ AuroraGeodeScene ─┬─ AuroraGeodeCore ─┬─ VisualCoreMath
                       │                    │                   └─ VisualCoreSimulation
                       │                    ├─ VisualCoreScenes ─── VisualCoreMath, VisualCoreSimulation
                       │                    ├─ VisualCoreMath
                       │                    └─ VisualCoreSimulation
                       ├─ AuroraGeodeCore
                       ├─ VisualCoreRendering (iOS only)
                       ├─ VisualCoreScenes
                       └─ VisualCoreMath
AuroraGeodeSceneTests       → Scene, Core, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation
AuroraGeodeExperienceTests  → Experience, Scene, Core, VisualCoreRendering (iOS), VisualCoreScenes, VisualCoreMath,
                              VisualCoreTestSupport
```

No edge from a Core to a Scene, from a Scene to Rendering, or between games. The manifest blocks copy Phase Garden's
four (`Package.swift`, "R03-G21-04") with the names changed; no XcodeGen target link is needed, since no app target
uses the products before R03-G23-10.

## Decisions (ADR summary)

| # | Decision | Rejected | Source |
|---|---|---|---|
| 1 | Nine part kinds, one closed mesh per part | one mesh per scene (an edit would rebuild all); a part per rod (more draw calls) | C2 |
| 2 | One readout decides every fact of the parts (`readoutHash` and `judge` only give the two closing lines); the exit point only places a rod | a second exit comparison in the scene | C4, D3 |
| 3 | The slab is an exact solid from the level's half-planes, chamfered by 1/16 | an extruded outline (no bevel, corners by float) | C5, D2 |
| 4 | Packed exact cache key, no intern table | keys from hashed records (collisions); an intern table (state to reset) | D7 |
| 5 | Own steep camera in the game: shared framing, then yaw 0 and pitch 1.0 | a pitch parameter in `SphereFraming` for one caller | Q2, D8 |
| 6 | No helper is lifted; the shared badge is composed inline | a private `badgeMesh`, which three games already have | C9, D1, R5 |
| 7 | Mesh and scene digests pinned and compared in debug only | one pin for both configurations (the optimiser changes last bits) | D10 |
| 8 | CI: measure group a, move to a new group only after a measurement above 432 s | move first | Q4, D11 |

## Swift boundary and fail-closed paths

`snapshot` and `compile` are `throws(AuroraGeodeSceneError)`. Nothing is built before all checks pass; a refused call
leaves both build counters unchanged. A builder's error becomes `.mesh(part: "<kind> <index>", reason:)`; no row fits:
`.budget(tier:vertices:)`; no family budget: `.tier`. The Scene target has no `try!`, no force unwrap and no
`fatalError` (`no-copy` checks `try!`; the lead reads the diff for the other two). `MeshCache.mesh(for:build:)` is
`rethrows`, so it loses the error type: the cache uses a plain `catch`, passes an `AuroraGeodeSceneError` on unchanged
and turns anything else into `.mesh(part:reason:)`, as Phase Garden's cache does. There is no GLSL boundary: the drawing
uses the shared Lambert program. A failed program, buffer or draw sets `failureReason`, frees every GPU object and shows
only the clear colour.

## Context lifecycle and CPU / renderer isolation

The scene target holds values only (`Sendable` snapshots; the cache is a final class for one isolation domain and is not
`Sendable`). The drawing is `@MainActor`; renderers are made lazily on the render host's thread, belong to one context
generation, are freed in `teardown`, on a memory warning and on a context loss, and are rebuilt from the last snapshot.

## Numeric stability

Lattice points and exit points are multiples of ½ and exact in binary64. Rounding enters only through √½ of the
diagonal facets, the unit vectors of rods, and sine and cosine inside the shared builders. No comparison of floats
decides a fact. Tests compare positions within 1e-9; digests compare bits, in debug builds only (research D10).

## Fixtures

No fixture file is added. The ten kernel fixtures of R03-G23-01 are written again as literals in
`AuroraGeodeSceneFixtures`, and their fingerprints must equal AuroraGeodeLevelTests.swift:33–42. Named scenes: fx-small
start and `3.1/3,2.1/5` (records text equal to the spec), cx-spill start (`impossible`, verdict physical), locked start
(block mark, `locked 0` refusal), wide start (four sources, 21 parts), ag-077 and ag-098 targets (largest), ag-010
start (least), ag-002 target, ag-021 second edit and ag-001 start (the counterexamples), ag-082 start (the only stray).

Two populations are synthetic and enumerated in contracts/scene.md §7, so that Swift can build them again: the 2,541
settings of `refusalPopulation` (point P6) and the vertex budgets 9,000, 8,000, 5,000 and 4,900 of `stepDownSeam` on
ag-077's target (point P7).

## Pre-mortem: crystal solids visual complexity

*Imagined failure, one month later:* the scene gate is sealed, all counts agree, and R03-G23-05 stops because players
cannot tell a match from a stray on the north side. Every lit curtain there hides its own target badge, ag-081's rods
are one pixel wide, and a second light's ball sits on a rod's mark.

| Cause | Sign | What this plan does |
|---|---|---|
| A curtain 0.90 high hides 0.58 of bed behind it at pitch 1.0; the badge stands only 0.34 behind | model: 139 of 139 matched N badges hidden, 190 of 816 overall | R1: R03-G23-05 must draw curtains translucent; written into its hand-over; the still test checks outlines and one renderer per part, and is not asked to show these badges (spec §GL-still acceptance) |
| Eight facets, three lights, nine rods on a small screen | rods 1.0 … 1.4 px at 256 px; ag-081 … ag-100 first | parts, vertices and keys are printed (`still_scene`), widths stand in research D8; the lead looks at ag-061 and ag-081 before the commit |
| Rod marks cross other lights | model: 98 of 3,003 marks touch another light's mark, none is hidden inside one, 40 overlap a mark of another fan | the same mark also stands on the curtain; R03-G23-05 may slide marks |
| The stray diamond covers the curtain's own mark | about 54 % of the circle at pitch 1.0 | R1 covers it: the look gate decides the diamond's height or outline |
| The bounding sphere moves when a diamond appears | camera target 0.08 higher | R2: R03-G23-06 frames once per level |

Early warnings: the five stills of `stills-27`, read by eye before their commit; `host-scene`'s first time;
`ci-mirror-a` above 432 s.

## Simulator route

`<export>` stands for the relative path from the repository root to a `git archive HEAD` export kept outside
`~/Documents`. The real path is not written into a document.

1. Commit sources and tests first; the export is of HEAD.
2. Replace the old export by `git archive HEAD` (whole tree).
3. APFS-clone (`cp -c -R`) `External/projectm-ios/Build/ANGLEFrameworks` to the same relative place in the export.
4. Warm up with the export's `xcodebuild_package.py --action build-for-testing` (same package, scheme and destination):
   a shell step, so that the 540 s of `sim-27` hold no cold build. This is the first iOS compile of the drawing and the
   still tests, which are empty on macOS; nothing of this gate is pushed before it exits 0 (point P1).
5. `sim-27` with `TEST_RUNNER_VC_WRITE_STILLS` unset. Then export the variable in the shell only and run `stills-27`.
6. Copy the PNGs, write `SHA256SUMS`, run `stills-copy-equal-27`.
7. Each tick names the exported HEAD and the tree hashes of `ExperiencesRound03`, `VisualCore` and
   `VisualCoreRendering`.

Matrix: iOS 27.2 here; iOS 26.5 and the comparison of both runtimes at X-R03-G23. Devices: the same suites are ready
for D1 … D3, disabled until ImplementationLock-100 (`python3 scripts/migration_ledger.py guard-device`).

## CI (Q4)

Group a of `round03-host-tests` holds Aurora Geode (`.github/workflows/ci.yml:296`). `R03-G23-03.ci-mirror-a` took
352.6 s. The scene suites are expected to add 90 … 115 s, so 443 … 468 s, before Snowflake Foundry's and Geode
Locksmith's new curriculum suites. A move is likely.

- Up to 432 s: `ci.yml` stays. Above 432 s, or stopped at 540 s: the edit below, in its own commit, after
  `ci-mirror-h` and `ci-mirror-a-r2`. It is pushed with the scene and experience commits after the first iOS compile.
- `ci-mirror-a-r2` up to 432 s: done. Between 432 and 459 s: a warning recorded in the tick, since the sibling gates
  move at 459 s. Above 459 s: Snowflake Foundry joins Aurora Geode in the new group (`'AuroraGeode|SnowflakeFoundry'`),
  and both groups are measured again as `ci-mirror-h-r2` and `ci-mirror-a-r3` (point P4). Group a has gained tests of
  other games since the 352.6 s, so this can happen.
- The line numbers, the filter and the next free letter are read from `ci.yml` at the edit. If another gate took h, the
  next free letter is used, also in the row names. The lead alone edits `ci.yml`, one gate at a time.

The exact edit has two parts. First, in the filter line of group a, delete the text
`AuroraGeode|`; every other name stays. Second, add these four lines directly after the filter line of the last group
(g today):

```yaml
          # R03-G23-04 (2026-12-26): with Aurora Geode's scene suites the local group a mirror took <seconds> s
          # (`R03-G23-04.ci-mirror-a`, above the 432 s line); Aurora Geode moves to a new group h; clarify Q4.
          - group: h
            filter: 'AuroraGeode'
```

## Run-checks

Each row is `python3 scripts/migration_ledger.py run-check --gate R03-G23-04 --name <name> -- <argv>` from the
repository root; a row without `timeout` in its argv takes `--timeout 540` before the `--`, script tests `--timeout
900`. No shell inside an argv, relative paths only; the `\|` of the table is a plain `|`. Base `8470fde07`. Seconds are
estimates from the sibling gates' records on this Mac; the measured value replaces them at implement.

| # | Name | Argv | Expected result | Seconds |
|---|---|---|---|---|
| 1 | `baseline` | `git diff --exit-code --stat 8470fde07 -- Packages/ExperiencesRound03/AuroraGeode` | exit 0, no output | 1 |
| 2 | `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2304-ag-api-before.txt --update` | 208 declarations, 0 undocumented | 1 |
| 3 | `ag-core-unchanged` | `git diff --exit-code --stat 8470fde07 -- Packages/ExperiencesRound03/AuroraGeode/Core Packages/ExperiencesRound03/AuroraGeode/CoreTests` | exit 0, no output | 1 |
| 4 | `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneProbeTests` | phase 1: the 8 piece and rules-bound lines equal lines 1 … 8 of `probe.txt` | 25 |
| 5 | `build-scene` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 | 15 |
| 6 | `host-scene` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests --skip AuroraGeodeScenePinSetTests` | exit 0; prints five `PROBE scene-digest` lines | 130 |
| 7 | `host-scene-a2` | as `host-scene` | exit 0; the same five digests | 130 |
| 8 | `host-scene-r2` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeSceneTests` | exit 0 with the pins written in | 140 |
| 9 | `pin-set` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeScenePinSetTests` | exit 0: no "RECORD" is left | 11 |
| 10 | `probe-r2` | as `probe` | 341 lines equal to `probe.txt` (compared in a shell step) | 130 |
| 11 | `host-core` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter AuroraGeodeCoreTests` | exit 0: R03-G23-01 … 03 unchanged | 65 |
| 12 | `no-copy` | `git grep --no-index -L -F -e 'Double.pi' -e 'sin(' -e 'cos(' -e 'try!' -e 'firstExits' -e 'AuroraGeodeCrystal.exits(' -e 'func badge' -- Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeScene.swift Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCompiler.swift Packages/ExperiencesRound03/AuroraGeode/Scene/AuroraGeodeSceneCache.swift` | all three names are printed (exit 0 alone also holds for one) | 1 |
| 13 | `build-experience` | as `build-scene` | exit 0 (the experience is empty on macOS) | 12 |
| 14 | `vc-unchanged-scene` | `git diff --exit-code --stat <scene commit>^ <scene commit> -- Packages/VisualCore Packages/VisualCoreRendering docs/api` | exit 0, no output | 1 |
| 15 | `vc-unchanged-experience` | `git diff --exit-code --stat <experience commit>^ <experience commit> -- Packages/VisualCore Packages/VisualCoreRendering docs/api` | exit 0, no output | 1 |
| 16 | `api-baseline` | `python3 scripts/check_public_api.py` | exit 0 against the committed baseline (6,591 declarations at `8470fde07`) | 2 |
| 17 | `ci-mirror-a` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'BesselFountain\|GradientLocksmith\|ColorAlchemySpires\|HarmonicArchipelago\|PhotonOrchard\|AuroraGeode\|SnowflakeFoundry\|GeodeLocksmith'` (re-read from `ci.yml`) | exit 0 and at most 432 s, or the move | 445 … 540 |
| 18 | `sim-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeSceneTests AuroraGeodeExperienceTests --result-name r03g2304-sim-27` | exit 0; five digests equal to the pins; stills drawn with 9, 14, 16, 20 and 18 renderers, coverage printed, none written | 160 |
| 19 | `stills-27` | `python3 <export>/scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing AuroraGeodeExperienceTests/AuroraGeodeStillTests --result-name r03g2304-stills-27` | exit 0; five PNGs with the hashes that `sim-27` printed | 22 |
| 20 | `stills-copy-equal-27` | `python3 scripts/compare_stills.py --a docs/apps/aurora-geode/stills/ios27 --b <export>/docs/apps/aurora-geode/stills/ios27 --limit 0` | worst 0/255 over 5 stills | 2 |
| 21 | `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/AuroraGeode --baseline .build/r03g2304-ag-api.txt --update` | 271 declarations, 0 undocumented | 1 |
| 22 | `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | exit 0; no warning in an Aurora Geode file (exit 0 alone does not show that; the iOS-only drawing is not compiled on macOS and stays outside this row) | 120 |
| 23 | `compile-time` | `timeout 540 swift test -c release -Xswiftc -DVISUALCORE_AUTOMATION --package-path Packages/ExperiencesRound03 --no-parallel --filter 'AuroraGeodeSceneTests.(probeCompileTimeOfTheLargestLevel\|recordsDigestOfTheCurriculum)'` | exit 0 with 2 tests; the records digest `d94f22a1…` also holds in release (US4); `PROBE compile-ms <value>`, read against 50 | 200 |
| 24 | `ag-in-one-group` | `git grep --no-index -n -E -e "filter: '.*AuroraGeode" -- .github/workflows/ci.yml` | exactly one line is printed: group a, or h after the move | 1 |
| 25 | `manifest-none` | `git grep --no-index -L -F -e AuroraGeode -- docs/apps/bessel-fountain/package-manifest.json docs/apps/color-alchemy-spires/package-manifest.json docs/apps/gradient-locksmith/package-manifest.json docs/apps/harmonic-archipelago/package-manifest.json docs/apps/harmonic-helix/package-manifest.json docs/apps/phase-prism/package-manifest.json docs/apps/polar-waveglass/package-manifest.json docs/apps/prism-symphony/package-manifest.json docs/apps/ripple-clockwork/package-manifest.json` | all nine names are printed: no packaged manifest goes stale | 1 |
| 26 | `docs` | `python3 scripts/validate_docs.py` | exit 0 | 5 |
| 27 | `script-tests-a` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` | exit 0, run alone | 300 |
| 28 | `script-tests-b` | `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'` | exit 0, run alone | 300 |
| 29 | `script-tests-c` | `python3 scripts/test_scripts.py -k 'tool_tests_*'` | exit 0, run alone | 300 |
| 30 | `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | the state, stated with its open runs (may be deferred: owner, 2026-12-26) | 3 |
| 31 | `ag-core-unchanged-r2` | as `ag-core-unchanged` | exit 0, before the seal | 1 |
| 32 | `catalog` | `python3 scripts/build_catalog.py --check` | exit 0; last, after any `planning_index.py build` | 5 |
| F1 | `ci-mirror-h` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter 'AuroraGeode'` | only if row 17 is above 432 s: exit 0, at most 432 s | 200 |
| F2 | `ci-mirror-a-r2` | row 17 without `AuroraGeode\|` | only with F1: exit 0, at most 432 s, or §CI's rule above that | 330 … 430 |

Thirty-two rows and two conditional ones. `scripts/prepush_scan.py` runs before every push and is no row. A rerun after
a source edit takes a new suffix (`-r3`); `docs-r2` follows any later document edit. A rerun of row 18 or 19 gives its
`--result-name` the same suffix (`r03g2304-sim-27-r2`): the name fixes the path of the result bundle, and `xcodebuild`
refuses a path that exists.

**Base of rows 1, 3 and 31.** R03-G23-03 is still open and may touch `AuroraGeode/Core` or `CoreTests`. Before each of
these rows the lead reads `git log --format=%h 8470fde07..HEAD --` with the row's paths. A recorded commit of R03-G23-03
printed there replaces the base and is named in the tick; any other commit is traced first. If the resource or a digest
changed, the model runs again before anything else (point P3).

**Row 22 compiles this gate's files again.** The compiler reports a slow expression only for a file it compiles, and the
shared `.build-typecheck` is incremental and used by other gates. Before the row the lead runs `touch` on every Swift
file of this gate, and the row counts only when each touched file has an object file in that folder newer than the
`touch`; the log line naming a source is quoted when there is one. (Rulings of 2026-12-26: a folder of its own would
need a cold build of unknown length, and this toolchain's log does not always name the sources.)

**Exit 0 is not enough for a filtered row**, because a filter that matches nothing runs 0 tests and exits 0. The log
must show the number of tests: `probe` 1 in phase 1, `probe-r2` 3; `host-scene` and `host-scene-a2` 37 (34 scene tests
and the 3 probe tests, since the filter also matches the target's name); `host-scene-r2` 38; `pin-set` 1; `host-core`
176 in 15 suites, as in `R03-G23-03.host-core-r3`; `compile-time` 2; `sim-27` 38 and 3; `stills-27` 3. A test added at
implement changes these numbers here first.

Rows 14 and 15 see one commit each. A later code commit of this gate, for example from converge, takes the same row
again as `vc-unchanged-<n>`. No reference regression row exists:
if a VisualCore file had to change after all, the gate stops here and the plan is amended first. A mirror that times out
keeps its failed attestation; `seal` lists it.

## Order of work (waves)

1. **Base (lead).** Re-read HEAD and the ledger. R03-G23-03 must be recorded as pass before this gate is recorded.
   Rows 1 … 3. Contract compile: the declarations of contracts/scene.md with trivial bodies, plus a file that uses every
   test-side name of its §7, are built in the export before anyone drafts.
2. **Drafts (agents A, B, C in parallel).** A: the three scene files. B: fixtures, tests, pin set. C: probe, then the
   still tests, so that nobody tests their own code (point P2). They work from the contract and the model; no agent
   builds.
3. **Phase 1 (lead).** Manifest: the test target `AuroraGeodeSceneTests` alone with the probe file's phase 1. Row 4. A
   difference from the model stops the work.
4. **Scene (lead).** Manifest: product and target `AuroraGeodeScene`. Rows 5 … 7, pins written from two agreeing runs,
   rows 8 … 12. Commit "scene". Row 14.
5. **Experience (agent D: the drawing, once A, B or C has finished; lead).** Manifest: `AuroraGeodeExperience` and its
   tests. Row 13. Commit "experience". Row 15, row 16. Row 17 on this tree, then the move with F1 and F2 when it is due.
   No push yet.
6. **Simulator (lead).** Export, clone, warm-up. When the warm-up exits 0: pre-push scan and the first push (scene,
   experience, CI move). Rows 18 … 20. The lead looks at the five stills. Commit, scan, push.
7. **Measure (lead).** Rows 21 … 25.
8. **Documents (lead).** `docs/automatedtesting.md`, README row and date, hand-over to R03-G23-05 and R03-G23-06.
   Row 26, rows 27 … 29 one at a time, row 30.
9. **Close.** Converge until nothing is appended; row 31; `planning_index.py build`; row 32 last; seal; record.

At most three agents at once and one writer per file. No source edit while a row runs. No other host test while a
simulator run is active. An agent's report is never evidence.

## Rulings of the lead (2026-12-26)

All seven recommendations are accepted under the owner's standing delegation. R1 is written into the spec's scope as a
duty of R03-G23-05; R7's figures are corrected in the spec; R2 is handed to R03-G23-06.

- **R1: Lit curtains hide the badges behind them on the north side.** At pitch 1.0 the model finds 139 of 139 matched N
  badges and 190 of 816 matched badges in all more than half hidden, so in an opaque picture a match and a stray look
  alike there. *Recommendation:* keep C2 in this gate and make it a named duty of R03-G23-05 to draw the curtains
  translucent (light, not a wall), with a readability check on ag-061 and ag-081. *Alternative:* end the curtains at
  y 0.42 instead of 1.02 (0 of 816 hidden); it changes C2, the records stay, every aurora mesh digest and the picture
  change. Moving the badge out to 1.10 does not help (139 of 139 stay hidden).
- **R2: The camera follows the snapshot's sphere, whose top rises from 1.065 … 1.19 to 1.225 with a stray diamond.**
  *Recommendation:* keep `camera(_ snapshot:)` as Q2 says (the stills need nothing else) and let R03-G23-06 frame once
  per level.
- **R3: "Half-way" for a rod's mark.** The rod starts 0.28 off the source. *Recommendation:* the middle of the rod, not
  of source and exit, so the shortest rod (0.43) keeps its mark clear of the ball.
- **R4: The dark frame is a band of 4 segments, so its corners point along the axes.** *Recommendation:* accept, as
  Phase Garden's wilt frame: hollow and low against the solid, high stray diamond.
- **R5: A glyph badge helper has three private copies** (`TimeLockLabyrinth` `glyphBead`; `badgeMesh` in `PhaseGarden`
  and `PendulumTimeglass`). *Recommendation:* no fourth copy: Aurora Geode writes `BeadShape.badge(outline:depth:)` with
  `MeshOutline.glyphShape` where it builds beads, and the lift `BeadShape.glyph(_:circumradius:depth:)` goes to the next
  gate that changes VisualCore, which forwards all four.
- **R6: The move line is 432 s here (Q4), while sibling gates moved at 459 s.** *Recommendation:* keep 432 s; the
  expected value is above it either way.
- **R7: Figures of the spec to correct at checklist.** Shortest rod 0.43 instead of 0.42; lanes span ±0.41 for curtains
  and ±0.42 for badges; the VisualCore baseline had 6,591 declarations at `8470fde07` instead of 6,571.
  *Recommendation:* accept all three.

## Complexity Tracking

No constitution violation; nothing to justify.
