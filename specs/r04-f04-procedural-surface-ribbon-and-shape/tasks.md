# Tasks: R04-F04 — Procedural surface, ribbon and shape compiler improvements (Round 4)

**Input**: [spec.md](spec.md) (clarifications Q1 … Q5, amendments A1 … A10), [plan.md](plan.md) (50 run-checks),
[research.md](research.md), [data-model.md](data-model.md), [contracts/](contracts/) L1 … L4,
[quickstart.md](quickstart.md), [checklists/geometry.md](checklists/geometry.md) (fixes F1 … F27 are in the documents)

**Format**: `- [ ] T-R04F04-NNN [P?] [USn?] (owner) description`. `[P]` runs in parallel (different files, no open
dependency); `[USn]` names the user story of spec.md; the owner is the lead or one agent A … D.

**Tests**: required (spec §Exit gates). Each lift's tests are written before its source, against the contract.
Agents do not build, so **no failing (red) run is recorded**; the order is the hand-over order of the files.

**No device and no owner tasks.** The builders are CPU geometry. Frame time, memory and thermals of drawn meshes belong
to the device campaign after ImplementationLock-100. No argv here names a physical destination, and no simulator
figure is a device figure.

## Conventions

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R04-F04 --name <name> [--timeout <s>] --
  <argv>`. "Row n" is a row of plan.md §Evidence; each task writes its argv out.
  - Argument lists only: no shell wrapper, pipe or inline script. Relative paths only.
  - An argv that starts with `timeout 540` needs no option. Every other check takes `--timeout 540` before the `--`,
    except the three script-test runs (`--timeout 900`).
  - A rerun takes the next free `-rN` (`-x-rN` for an export run). The `|` in a quoted `--filter` is alternation.
  - `<base>` is the last commit before the first source edit (T-001), `<pins>` the commit of T-004, `<first>` and
    `<last>` the pin lines read at T-001. The lead writes them into the argv.
- **Ticks:** a box is ticked only after `exit=0` was read in the run-check record. The tick ("— Verified <date>: …")
  names the date, the checks and every count as the log prints it. An agent's report is never evidence.
- **Executed test count.** A filter that matches nothing runs 0 tests and exits 0. So every `swift test` and simulator
  tick quotes the line "Test run with N tests in M suites", with N above 0. For a filter on one new suite, N equals the
  number of `@Test` functions in that file and M is 1. Every new test file holds one `@Suite struct` named as the file.
  The two XCTest classes of row 50 print "Executed N tests, with 0 failures" instead.
- **Models:** they print their digests and do not assert them, so the tick quotes the digest lines (rows 2 and 3).
- **`<export>` and `<clone>`** are the relative paths of plan §Simulator route: a `git archive HEAD` export and an APFS
  clone, both outside ~/Documents, because simulator processes stall on `open()` there since 2026-12-26. `<scratch>` is
  the lead's scratch folder. Both folders carry this gate's own names; another gate's export or clone is never
  replaced. Real paths stand only in the attested argv and hold no UUID-shaped part.
- **Paths:** `VCS` is `Packages/VisualCore/Sources/VisualCoreScenes`, `VCST` is
  `Packages/VisualCore/Tests/VisualCoreScenesTests`, `SPEC` is `specs/r04-f04-procedural-surface-ribbon-and-shape`.
  Argvs are written in full.
- **Fixtures:** literals in the test files, equal to the contracts. Nothing is random, so no seed is needed.
- **Refusal texts:** the contracts fix the error case, the order of the checks and, for L2, the words "is not an edge
  of the polytope" and "is repeated". Other messages name the field; the tests match those by case only.

### Ownership (one writer per file)

| Owner | Files | Tasks |
|---|---|---|
| Lead | `VCST/MeshCapsulePinTests.swift`; `VCST/GeometryBuildTimeTests.swift`; `VCS/CurveSampler.swift`; `VCS/MeshPlacement.swift`; `VCS/PolytopeMeshes.swift`; `docs/api/visualcore-public-api.txt`; `docs/architecture/geometry-audit-round4.md`; `docs/architecture/geometry-audit-round4/ios27/`; `SPEC/` with `model/audit_round4_geometry.py`; `Packages/VisualCore/README.md`; `docs/automatedtesting.md`; `docs/catalog/shared-feature-map.json`; `Auto-Creator.md` (rendered); `README.md` | T-001 … T-006, T-009, T-012, T-015, T-018 … T-023, T-025 … T-038 |
| Agent A | `VCS/MeshPlacement+Frame.swift`, `VCST/MeshFrameTests.swift` | T-007, T-008 |
| Agent B | `VCS/PolytopeMeshes+Edges.swift`, `VCST/PolytopeEdgesTests.swift` | T-010, T-011 |
| Agent C | `VCS/CurveMeshes+Ticks.swift`, `VCST/TickRibbonTests.swift` | T-013, T-014 |
| Agent D | `VCS/MeshShapes+Loft.swift`, `VCST/MeshLoftTests.swift`, `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round4GeometryStillsTests.swift` | T-016, T-017, T-024 |

- Agents draft in scratch copies, hand each file over separately, and never build, run tests, commit or push. They may
  run the models with `python3 -I`. After the install the file is the lead's.
- `Package.swift`, `project.yml`, `.github/workflows/ci.yml`, `scripts/` and the app targets do not change. If one of
  them must change after all, the lead edits it.
- The compiled prototype is not authoritative; the contracts are. `ProbeLegacy.swift` is never installed. The
  prototype's loft lacks refusal 5 of contract L4, which is mandatory in the installed source.

### Lift windows (one gate at a time)

One gate at a time has uncommitted changes under `Packages/VisualCore` or in `docs/api/`. Before each window the lead:

1. checks that `pgrep -fl 'xcodebuild|swift-build|swift-test|swift-frontend'` prints nothing;
2. checks that `git status --short -- Packages docs/api ':!Packages/Experiences*'` prints nothing. Before a run that
   compiles the games (rows 5, 19, 28 and 49) `git status --short Packages` may list this gate's own files only;
3. re-reads the base: `git log --oneline -5 -- Packages/VisualCore docs/api`, the file to be edited at HEAD, and the
   declaration count of `check_public_api.py`. If another gate landed, its declarations and tests are added to the
   expected counts below, and the tick says so. Every count here is relative: N + 11, never an absolute number.

Nothing is edited while a run compiles the working tree. The commit closes the window. W7 opens right after W6, because
the W6 commit is pushed only together with the W7 commit.

| Window | Tasks | Holds |
|---|---|---|
| W1 | T-004 | capsule pins, on unchanged sources |
| W2 | T-005 | `CurveSampler.swift` |
| W3 … W6 | T-009, T-012, T-015, T-018 | one lift each, with its baseline lines |
| W7 | T-019 … T-022, T-032, T-033, T-023 | both forwards, build-time tests, evidence, whole package and reference regression |
| W8 | T-025 | the stills suite (VisualCoreRendering) |

| Other open gate | What it adds | Rule here |
|---|---|---|
| R03-G21-04 | `Mesh.beads`, `BeadShape` and `SpokeLayout.point`: landed in `f622e65c3`, part of the base. Its T-011, Pendulum Timeglass's forward to them, is open | W7 never opens between that edit of Pendulum Timeglass and its commit |
| R03-G20-04 | nothing new in VisualCore; it adopts `Mesh.beads` | none |
| R03-G17-05 or R03-G18-05 | `SphereFraming.farToNear` (VisualCoreScenes, new file) and `LitPartDrawing.translucentClasses` (VisualCoreRendering) | new file here; its tests raise the scenes count; W8 also waits for it |
| R03-G24-03 or R03-G25-03 | `HexSymmetry` (VisualCoreMath) | no file in common but baseline and README |
| R03-G17-05 | `LitShading.levelled` (VisualCoreShaderSource) and its rendering tests | same; W8 also waits for it |
| R03-G19-05 | `TickBlend` (VisualCoreParameters); Pendulum Timeglass look | same; row 23's file is re-read |
| R03-G16-06 | `ScenePickCache` (VisualCoreScenes): landed in `cd247bff2` | part of the base |

While this gate is open, no other gate edits `MeshPlacement.swift`, `PolytopeMeshes.swift` or `CurveSampler.swift`.

### Commits and rules for every file

- Explicit paths, no trailers, one commit per window or task as named. Each push follows
  `python3 scripts/prepush_scan.py`. The API baseline is regenerated on the tree being committed, never merged by hand.
- Swift 6 strict concurrency; `///` on every declaration with range, exactness and cost; plain `catch` around typed
  throws; plain loops and explicit types in tests; no clock (but the printed build times), random source, absolute
  path, e-mail- or UUID-shaped literal; GL code in `#if os(iOS)`; no GLSL file.

## Phase 1: Setup (lead)

- [X] T-R04F04-001 (lead) Baseline of the unchanged tree. Do the window checks; record `<base>`, the tree hash of
  `Packages/VisualCore` and the declaration count of the API baseline (the N of "N + 11"; 6,560 at analyze) in this
  task's tick. Read the gate table above again. For rows 20, 21 and 23 … 27 read the lines of the five entries of
  `static let pinnedDigests` in each test file and write them into the tick as `<first>` and `<last>`.
  - Requirements: FR-R04F04-011. Depends on: nothing.
  - Expected: exit 0 and "Test run with N tests in M suites"; N was 858 in 87 suites at analyze and is
    re-read here.
  - Check: `baseline-scenes` (row 1): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreScenesTests`. — Verified 2026-12-26: baseline-scenes exit 0, 858 tests in 87 suites. `<base>` is
    afd10abe9, Packages/VisualCore tree f85f2e6f, N = 6,560. Pin lines `<first>` … `<last>` of the SceneTests files:
    Color Vaults 202 … 206, Harmonic Archipelago 58 … 62, Pendulum Timeglass 369 … 373, Phase Prism 58 … 62, Polar
    Waveglass 74 … 78, Ripple Clockwork 50 … 54, Standing Wave Garden 72 … 76.
- [X] T-R04F04-002 (lead) Run both models and compare their printed lines with spec and contracts.
  - Requirements: FR-R04F04-011; SC-R04F04-001 … -004. Depends on: nothing.
  - Expected, row 2: last line "prediction digest
    06aa1fcd928365298f73ddac9242d5f4663eb79007c6e43053b96841c35a7702".
  - Expected, row 3: the L3 digest `7c6b2ccadecbb55022ffa97a25ac23c9fe4d235851191350fb71fcf078c503d6` and the last line
    "ribbon check digest 3b73b78df1122ca629cc168180d5c5c984a2292a181f1bd8634e7747f98f1671".
  - Check: `model` (row 2): `python3 specs/r04-f04-procedural-surface-ribbon-and-shape/model/r04f04_model.py`.
  - Check: `ribbon-check` (row 3): `python3
    specs/r04-f04-procedural-surface-ribbon-and-shape/model/r04f04_ribbon_check.py`. — Verified 2026-12-26: model and
    ribbon-check exit 0; digests 06aa1fcd…, 7c6b2cca… and 3b73b78d… as expected.
- [X] T-R04F04-003 (lead) The Round 3 scene pins before any change.
  - Requirements: FR-R04F04-011; SC-R04F04-006. Depends on: T-001.
  - Expected: 14 tests, one per pinned game. The tick lists the 14 games, among them the 7 capsule callers (Color
    Vaults, Harmonic Archipelago, Pendulum Timeglass, Phase Prism, Polar Waveglass, Ripple Clockwork, Standing Wave
    Garden). If the run nears 540 s, it is split by game and the parts together name every game (ruling O5).
    The longest single `digestsArePinned` recorded so far took 100 s, and the 14 run in parallel.
  - Check: `scene-pins-before` (row 5): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    digestsArePinned`. — Verified 2026-12-26: scene-pins-before exit 0, 14 tests, one per game in 14 bundles: Bessel
    Fountain, Color Alchemy Spires, Color Vaults, Gradient Locksmith, Harmonic Archipelago, Harmonic Helix, Pendulum
    Timeglass, Phase Prism, Photon Orchard, Polar Waveglass, Prism Symphony, Ripple Clockwork, Standing Wave Garden,
    Wavefront Weaver; the longest took 7.7 s.

## Phase 2: Foundational (lead; blocks every story)

- [X] T-R04F04-004 (lead) W1: write `VCST/MeshCapsulePinTests.swift`, a suite `MeshCapsulePinTests` with 3 tests, one
  per helper axis of `Mesh.orthonormalFrame`. No source has changed yet. Each test asserts the counts and the digest: —
  Verified 2026-12-26: capsule-pins exit 0, 3 tests in 1 suite passed on the unchanged source; this commit is `<pins>`.

  | Capsule | Axis | Vertices / indices | Digest |
  |---|---|---|---|
  | (−1, 0.5, 2) → (3, −1, 0), radius 0.4, 8 segments | y | 274 / 1,536 | `b3d87d11ab426d651f75db51c2da23a36016b463d968ccdfbd0a3135c7a38c71` |
  | (0, −0.22, 0) → (0, 0.22, 0), radius 0.025, 4 segments | x | 74 / 384 | `ad2af17c86c6ef497d799bd6a3706210dc4a806af54bd300d9763bc3deaae3d3` |
  | (−1, 0.5, 0) → (1, −0.25, 0), radius 0.04, 6 segments | z | 158 / 864 | `f3c9ada17bad4eb73aae3c6ca10059253269cb35f6e3450df7bcc675f4b4da23` |

  - Requirements: FR-R04F04-011. Depends on: T-001, T-002, T-003.
  - Expected: 3 tests in 1 suite pass on the unchanged source. Then commit this file alone and push; that commit is
    `<pins>`. The file is not edited afterwards (row 22 proves it).
  - Check: `capsule-pins` (row 4): `timeout 540 swift test --package-path Packages/VisualCore --filter
    MeshCapsulePinTests`.
- [X] T-R04F04-005 (lead) W2: `VCS/CurveSampler.swift`. Move the drop rule of `CurveSamples.init` out unchanged, into
  three internal functions that the init then calls (contract L3 §Behaviour):
  - `mergeTolerance(_:)` "1e-9 × (1 + extent)"; `coincide(_:_:tolerance:)` "per component, ≤"; `runs(_:)` "index runs,
    in order".
  - A run starts at its kept position and takes every following position that coincides with that kept position, not
    with the previous one. The init keeps `positions[run.lowerBound]` of each run. The non-finite guard stays first; the
    closed record's drop of a last position equal to the first stays.
  - Requirements: FR-R04F04-006, -011. Depends on: T-004.
  - Expected: the count of row 1 plus 3; the ribbon pin `210582b6…` and the edge-tube pin `c29ca9b9…` unedited; no
    public declaration changes (`python3 scripts/check_public_api.py` exits 0). Commit; push.
  - Check: `runs-helper` (row 6): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreScenesTests`. — Verified 2026-12-26: runs-helper exit 0, 861 tests in 88 suites (858 + 3), the ribbon and
    edge-tube pins unedited; check_public_api exits 0 with 6,560 declarations.
- [X] T-R04F04-006 (lead) Agent briefs. Each of A … D gets a scratch copy that holds T-005, its contract, data-model.md,
  the research sections its contract names, its files, and the frozen signatures of the four contracts.
  - Requirements: FR-R04F04-010. Depends on: T-005.
  - Expected: the signatures in the brief equal the contracts; a change goes into the contract first. No run-check. —
    Verified 2026-12-26: the agent got the frozen contract signatures and the behaviour of T-005 in its brief; the
    signatures installed in CurveSampler.swift equal l3-tick-ribbon.md lines 13 to 15.

## Phase 3: US1 — Place a mesh along any direction (P1, agent A)

**Goal**: `Mesh.framed` and `Mesh.aligned`, one checked front over one internal loop.

**Independent test**: `suite-frame`: four digests, three closed placed cubes, every refusal typed.

- [X] T-R04F04-007 [P] [US1] (agent A) `VCST/MeshFrameTests.swift`, written first, suite `MeshFrameTests`, on
  `Mesh.cube()`:
  - the four digests: — Verified 2026-12-26: 12 tests, proven by T-009.

    | Call | Digest |
    |---|---|
    | `aligned(along: (1, 2, 2), at: (1, 2, 3))` | `01cc5914d4da7a117b73cf4eefd2cbbfee698a291b04bc5aba99beac8d956ceb` |
    | `framed(origin: (−1, 0.5, 4), x: (0, 0, 1), y: (1, 0, 0), z: (0, 1, 0), scale: 2.5)` | `540cb35372e5e457e30f15609d26c676a566533a0cf8c283efb3529c9b83bf31` |
    | `aligned(along: (0, 0, 3), at: (0, 0, 0), scale: 0.75)` | `0b2fc5ff9ce8bc355519c937f207703b0d25d4ec850ca38d84b9dedf63325c79` |
    | identity frame, scale 1 (also `==` the cube) | `b480169715d578c85a67d1817629ad16c2448101954d4f3e606fc2a32899e682` |

  - the three placed cubes pass `validate(requireClosed: true)`; texture coordinates and indices equal the input;
  - at least 6 refusals, each `.invalidInput`: origin, axis, scale 0 and NaN, axis length (1 + 1e-6), skew, the mirror
    (1, 0, 0), (0, 1, 0), (0, 0, −1), and a zero direction;
  - the tolerance: the identity frame with x scaled by 1 + 1e-10 is accepted, by 1 + 1e-8 refused; with x = (1, 1e-10,
    0) accepted, with x = (1, 1e-8, 0) refused;
  - the range: (1, 2, 2) times 1e-150 and 1e150 is accepted, times 1e-160 and 1e155 refused (research G2);
  - the frame of `Mesh.orthonormalFrame` for fixed directions that reach each helper axis, each tie and a component of
    1e-12; the empty mesh stays empty;
  - the tiny capsule of contract L1 §Tests: `Mesh.capsule` from (0, 0, 0) to (1, 2, 2) · 1e-160, radius 0.25, 4
    segments, returns 65 vertices and 336 indices, all finite (research G3, G17). It passes before and after T-019 and
    fails if the capsule ever calls the checked `framed`.
  - Requirements: FR-R04F04-001, -002, -011; SC-R04F04-001, -005. Depends on: T-006. Proof: T-009.
- [X] T-R04F04-008 [US1] (agent A) `VCS/MeshPlacement+Frame.swift`, exactly as contract L1.
  - `mapped(origin:x:y:z:scale:)`, internal, no checks, two separate loops, in this evaluation order:
    `origin + x * (scale * p.x) + y * (scale * p.y) + z * (scale * p.z)` and `x * n.x + y * n.y + z * n.z`.
  - `framed` refuses "in this order, no mesh": "a non-finite `origin`"; "a non-finite axis"; "a `scale` that is not
    finite and positive"; "|a · a − 1| > 1e-9 for an axis a"; "|a · b| > 1e-9 for a pair of axes"; "(x × y) · z ≤ 0".
    `frameTolerance` is internal, 1e-9.
  - `aligned` "first refuses a zero or non-finite `direction`", then uses d = `direction.normalized` and the frame
    (e1, d, e2) of `Mesh.orthonormalFrame(d)`.
  - The `///` comments name the range 1e-150 … 1e150, the cost O(vertices), that no budget is taken, and that an
    overflowing position is not scanned but reported by `Mesh.validate`.
  - Requirements: FR-R04F04-001, -002, -010. Depends on: T-007. Proof: T-009. — Verified 2026-12-26: read against
    contract L1; proven by T-009.
- [X] T-R04F04-009 [US1] (lead) W3: install both files, read them against contract L1, run the suite, regenerate the
  baseline with row 15, read its diff, commit (sources, tests, baseline, run-check records), push.
  - Requirements: FR-R04F04-001, -002, -010; SC-R04F04-001, -005, -006. Depends on: T-007, T-008.
  - Expected: N equals the file's `@Test` count, 1 suite, and the seconds are quoted (under 2 s, not asserted); 2 added
    baseline lines (`framed`, `aligned`), none removed, "undocumented: 0".
  - Check: `suite-frame` (row 7): `timeout 540 swift test --package-path Packages/VisualCore --no-parallel --filter
    MeshFrameTests`.
  - Check: `api-update` (row 15): `python3 scripts/check_public_api.py --update`. — Verified 2026-12-26: suite-frame
    exit 0, 12 tests in 1 suite; api-update +2 / −0 lines (`framed`, `aligned`), 0 undocumented.

**Checkpoint**: US1 works alone; no existing file has changed for it.

## Phase 4: US2 — Chosen edges and contact regions glow (P1, agent B)

**Goal**: `PolytopeMeshes.points`, `edges`, `PolytopeEdge` and the subset form of `edgeTubes`.

**Independent test**: `suite-edges`: six hashes, the all-edges digest `c29ca9b9…`, every refusal typed.

- [X] T-R04F04-010 [P] [US2] (agent B) `VCST/PolytopeEdgesTests.swift`, written first, suite `PolytopeEdgesTests`:
  - the points and edges hashes, in the byte layouts of data-model.md §Hashed layouts, and the counts: — Verified
    2026-12-26: 16 tests, proven by T-012.

    | Polytope | Points / edges | Points hash | Edges hash |
    |---|---|---|---|
    | wedge: box [0, 4]³ cut by 2x + y + z ≤ 7 | 8 / 12 | `a610f7006bd9e0ea6e0ba09864995e240695cd6c632856bd79f3b7bffd072c0a` | `5f018764c677c148007206bd575e92bc2f73f6d4a51a1ec396bd715b3938ab3b` |
    | octahedron: box [−2, 2]³ cut by ±x ± y ± z ≤ 2 | 6 / 12 | `23d666d7175c18621e3aed6d0502721803645fd83985038f1ad0a6f41dc6a484` | `e7eab410fd6ea12828ca0f1996ad4230cbf2248ad2c7c3d2a652232c34848f74` |
    | unit cube [0, 1]³ | 8 / 12 | `6b43e5e3e3d0639b1867c34a4805e2ac7d8ef1463c1db4bb9eec9eb331c795aa` | `2ae3a5ffea1f091d7263d1d17649f5c96ebe5cb3565e8c8e8a7986a5a98751b6` |

  - points equal the positions `mesh(_:)` uses, bit for bit; every edge lies on two common faces;
  - all edges of the unit cube with radius 0.05 and 6 sides give
    `c29ca9b9745098e35638635a152a3e856c99de977215a94ab2bd9f45c6854d00` and equal the existing function's mesh;
  - a one-edge subset; a subset in reversed order gives the tubes in that order; (4, 2) and (2, 4) are the same edge;
  - at least 3 refusals: not an edge, out of range (99), repeated; also a = b, bad radius, sides 2 and 33, the budget
    one vertex short (`.budget`), and the sliver box [0, 1]³ cut by 30001x ≤ 30000 and −30000x ≤ −29999, which the
    existing function refuses too;
  - the empty subset gives the empty mesh; the empty, point, segment and flat polytopes (points only; a flat square has
    4 edges); the region of the octahedron and its copy at (2, 2, 0) has the points (0, 2, 0) and (2, 0, 0).
  - Requirements: FR-R04F04-003, -004, -005, -011; SC-R04F04-002, -005. Depends on: T-006. Proof: T-012.
- [X] T-R04F04-011 [US2] (agent B) `VCS/PolytopeMeshes+Edges.swift`, exactly as contract L2.
  - `PolytopeEdge`: `first: Int`, `second: Int`; "`first` ≤ `second` by the initialiser; membership in a polytope is
    checked by the function that uses it". The initialiser "orders the two; checks nothing else".
  - `points` is `polytope.vertices.map(converted)`; `edges` maps the internal `uniqueEdges(_:)`. Neither is copied.
  - `edgeTubes(_:edges:…)` refuses, in this order: "`radius` not finite and positive"; "`sides` outside 3 … 32"; per
    edge in the given order "is not an edge of the polytope" or "is repeated"; "E · 2 · (sides + 1) vertices or
    E · 6 · sides indices above the budget: `.budget`, before any tube is built"; and, while the tubes are built,
    `CurveSamples`' `.invalidInput` for end points that coincide within 1e-9 × (1 + extent) per component.
  - No edges gives the empty mesh before `Mesh.merged` is called, because `merged` refuses an empty list.
  - Requirements: FR-R04F04-003, -004, -005, -010. Depends on: T-010. Proof: T-012. — Verified 2026-12-26: read against
    contract L2; proven by T-012.
- [X] T-R04F04-012 [US2] (lead) W4: install, read against contract L2, run the suite, regenerate the baseline with
  row 46, read its diff, commit, push.
  - Requirements: FR-R04F04-003, -004, -005, -010; SC-R04F04-002, -005, -006. Depends on: T-009 (window), T-010, T-011.
  - Expected: N equals the file's `@Test` count, 1 suite, seconds quoted; 7 added baseline lines (`PolytopeEdge`, its
    initialiser and two properties, `points`, `edges`, `edgeTubes`), none removed, "undocumented: 0".
  - Check: `suite-edges` (row 8): `timeout 540 swift test --package-path Packages/VisualCore --no-parallel --filter
    PolytopeEdgesTests`.
  - Check: `api-update-r2` (row 46): `python3 scripts/check_public_api.py --update`. — Verified 2026-12-26: suite-edges
    exit 0, 16 tests in 1 suite; api-update-r2 +7 / −0 lines, 0 undocumented.

**Checkpoint**: contact regions and edge subsets draw; the existing `edgeTubes` is still unedited.

## Phase 5: US3 — A trail tells past from future by tick (P2, agent C)

**Goal**: `Mesh.tickRibbon`, a ribbon whose texture v is the tick.

**Independent test**: `suite-ticks`: runs, v values, four digests, every refusal typed.

- [X] T-R04F04-013 [P] [US3] (agent C) `VCST/TickRibbonTests.swift`, written first, suite `TickRibbonTests`. Positions
  by tick: (0, 0, 0), (1, 0, 0), (1, 0, 0), (1, 0, 0), (2, 1, 0), (3, 1, 0), (3, 1, 0), (4, 2, 1).
  - runs (0), (1–3), (4), (5–6), (7); v 0, 3/7, 4/7, 6/7, 1; 10 vertices; 24 indices; `validate()` reports no problem;
  - the four digests: — Verified 2026-12-26: 10 tests, proven by T-015.

    | Case | Digest |
    |---|---|
    | texture stream | `3e02dbbab275269d4270c99d5944be3f40caf613ba8af904f3e391053e4a98b4` |
    | full mesh, width 0.25, default normal | `7c6b2ccadecbb55022ffa97a25ac23c9fe4d235851191350fb71fcf078c503d6` |
    | full mesh, width 0.25, initial normal (0, 0, 1) | `8012d4b8354621289d95beb66acc121f9ca320172b872df49be362f3c83c1646` |
    | full mesh, widths 0.1, 0.2 … 0.8 by tick, initial normal (0, 0, 1) | `4464907078296204b0982f981dbd4f86bda8dc6c3b40960c34bb66c68290d31d` |

  - positions, normals and indices equal `Mesh.ribbon` over the distinct positions, bit for bit;
  - a rest at the start (v of the first pair is its last resting tick ÷ (T − 1)) and at the end (v = 1); a slow drift of
    steps below the tolerance ends its run when the drift from the kept position passes it;
  - at least 4 refusals: T = 1, never moving, width count, a non-finite position; also a zero width inside a rest and
    the budget one vertex short (`.budget`).
  - Requirements: FR-R04F04-006, -007, -011; SC-R04F04-003, -005. Depends on: T-006. Proof: T-015.
- [X] T-R04F04-014 [US3] (agent C) `VCS/CurveMeshes+Ticks.swift`, exactly as contract L3, on `CurveSamples.runs` of
  T-005; the rule is shared, not copied.
  - Refusals: "T < 2: `.invalidInput`"; "a non-finite position, or fewer than 2 distinct positions"; "a `.perSample`
    count other than T"; "a `.perSample` value that is not finite and positive at **any** tick, also one inside a rest
    that no vertex uses"; then what `Mesh.ribbon` refuses, with `.budget` above 2 · runs or 6 · (runs − 1).
  - Texture v of vertices 2k and 2k + 1 is `Double(run.upperBound) / Double(T - 1)`; u stays 0 and 1.
  - The `///` comment says the ribbon is open and one-sided and that a trail that never moved is refused.
  - Requirements: FR-R04F04-006, -007, -010. Depends on: T-005, T-013. Proof: T-015. — Verified 2026-12-26: read against
    contract L3; proven by T-015.
- [X] T-R04F04-015 [US3] (lead) W5: install, read against contract L3, run the suite, regenerate the baseline with
  row 47, read its diff, commit, push.
  - Requirements: FR-R04F04-006, -007, -010; SC-R04F04-003, -005, -006. Depends on: T-012 (window), T-013, T-014.
  - Expected: N equals the file's `@Test` count, 1 suite, seconds quoted; 1 added baseline line (`tickRibbon`), none
    removed, "undocumented: 0".
  - Check: `suite-ticks` (row 9): `timeout 540 swift test --package-path Packages/VisualCore --no-parallel --filter
    TickRibbonTests`.
  - Check: `api-update-r3` (row 47): `python3 scripts/check_public_api.py --update`. — Verified 2026-12-26: suite-ticks
    exit 0, 10 tests in 1 suite; api-update-r3 +1 / −0 line, 0 undocumented.

## Phase 6: US4 — A light shaft joins the lamp side to the shadow (P2, agent D)

**Goal**: `Mesh.loft`, the flat side wall between two loops.

**Independent test**: `suite-loft`: two digests, outward normals, every refusal typed.

- [X] T-R04F04-016 [P] [US4] (agent D) `VCST/MeshLoftTests.swift`, written first, suite `MeshLoftTests`:
  - the two digests, counts and `validate()`: — Verified 2026-12-26: 8 tests, proven by T-018.

    | Loops | Vertices / indices | Digest |
    |---|---|---|
    | closed frustum: lower (−1, 0, −1), (−1, 0, 1), (1, 0, 1), (1, 0, −1); upper the same at half size, y = 2 | 16 / 24 | `45f82917113932ddeb9a9f77270e77265f8383361cf86d6985899733966a9158` |
    | open band: lower (0, 0, 0), (1, 0, 0), (2, 0, 0.5); upper the same at y = 1 | 8 / 12 | `8d17dcb9fa8973d657574504b5a580e4b4a35f189eb67328bfc3f650b55de7b2` |

  - all 4 frustum normals point away from the y axis; u is 0 at the first vertex and exactly 1 at the last quad's end; v
    is 0 and 1; an open loft of 2 points gives one quad;
  - at least 5 refusals: different counts, 1 point open, 2 points closed, a non-finite point, the apex at the upper
    loop; also the apex at the lower loop, a repeated neighbour in either loop, and the budget one vertex short;
  - the length overflow: lower (0, 0, 0), (1e160, 0, 0), (2e160, 0, 0), upper the same at y = 1e-7. The short side keeps
    both area products finite, so only refusal 5 can catch it. With y = 1 refusal 6 would hide a missing refusal 5.
  - Requirements: FR-R04F04-008, -009, -011; SC-R04F04-004, -005. Depends on: T-006. Proof: T-018.
- [X] T-R04F04-017 [US4] (agent D) `VCS/MeshShapes+Loft.swift`, exactly as contract L4.
  - Refusals, in this order: "different counts"; "n < 2, or n < 3 when `closed`"; "a non-finite point"; "4 · q vertices
    or 6 · q indices above the budget: `.budget`"; "a lower loop whose length lengths[q] is not finite"; "a quad in
    which either triangle has no area: |(b − a) × (d − a)| or |(c − a) × (d − a)| is 0 or not finite: `.invalidInput`
    naming the quad".
  - Vertex order a, b, c, d; normal `(b - a).cross(d - a).normalized`; triangles (a, b, c), (a, c, d); u₁ exactly 1 for
    the last quad.
  - The `///` comment states the facing rule, that there are no caps, which normal a quad that is not flat carries, and
    that `Mesh.validate` is stricter than refusal 6.
  - Requirements: FR-R04F04-008, -009, -010. Depends on: T-016. Proof: T-018. — Verified 2026-12-26: read against
    contract L4, refusal 5 included; proven by T-018.
- [X] T-R04F04-018 [US4] (lead) W6: install, read against contract L4 (refusal 5 in particular: without it the
  overflow test of T-016 fails), run the suite, regenerate the baseline with row 48, read its diff, commit. The push
  waits for T-023, so that both forwards, the whole package and the reference regression are proven first. If another
  gate has to push before that, this commit goes with it; the tick says so.
  - Requirements: FR-R04F04-008, -009, -010; SC-R04F04-004, -005, -006. Depends on: T-015 (window), T-016, T-017.
  - Expected, row 10: N equals the file's `@Test` count, 1 suite, seconds quoted.
  - Expected, row 48: 1 added baseline line (`loft`), none removed, "undocumented: 0". Then
    `git diff <base> -- docs/api/visualcore-public-api.txt` shows this gate's 11 added lines (2 + 7 + 1 + 1) and no
    removed line, so the count is N + 11. Lines of another gate that landed meanwhile are named apart.
  - Check: `suite-loft` (row 10): `timeout 540 swift test --package-path Packages/VisualCore --no-parallel --filter
    MeshLoftTests`.
  - Check: `api-update-r4` (row 48): `python3 scripts/check_public_api.py --update`. — Verified 2026-12-26: suite-loft
    exit 0, 8 tests in 1 suite; api-update-r4 +1 / −0 line, 0 undocumented; in all +11 lines, 6,560 → 6,571.

**Checkpoint**: all four lifts are additive and committed; no existing builder calls them yet.

## Phase 7: Forwards and pins (lead, window W7)

- [X] T-R04F04-019 [US1] (lead) `VCS/MeshPlacement.swift`: the closing loop of `Mesh.capsule` becomes
  `mesh.mapped(origin: midpoint, x: frame.e1, y: direction, z: frame.e2, scale: 1)`.
  - It calls the internal unchecked loop, never `framed`. Its own checks, its profile and its short-segment sphere stay.
  - Before the edit: window checks, and `git log -3 -- Packages/ExperiencesRound03/PendulumTimeglass` shows whether the
    bead forward landed; if its edit is uncommitted, this window waits.
  - Requirements: FR-R04F04-011. Depends on: T-018.
  - Expected: 3 tests in 1 suite pass with the pin file unedited.
  - Check: `capsule-pins-r2` (row 11): `timeout 540 swift test --package-path Packages/VisualCore --filter
    MeshCapsulePinTests`. — Verified 2026-12-26: `capsule-pins-r2` exit 0, 3 tests in 1 suite, pin file unedited.
- [X] T-R04F04-020 [US2] (lead) `VCS/PolytopeMeshes.swift`: the body of `edgeTubes(_:radius:sides:budget:)` becomes
  `try edgeTubes(polytope, edges: edges(polytope), radius: radius, sides: sides, budget: budget)`; its `///` comment
  stays true. Add `VCST/GeometryBuildTimeTests.swift` (suite `GeometryBuildTimeTests`).
  - The build-time tests print one line per lift with size and milliseconds: L1 on 66,049 vertices, L2 on all edges of
    the chamfered octahedron with 32 sides (3,168 vertices), L3 on 65,536 ticks, L4 on 16,384 points. They assert the
    counts only, never a time.
  - Requirements: FR-R04F04-005, -011; SC-R04F04-002. Depends on: T-019.
  - Expected: N equals the count of row 6 plus the `@Test` counts of the four lift suites and of the build-time suite;
    the pins `b4801697…`, `c29ca9b9…` and `210582b6…` pass unedited.
  - Check: `host-scenes` (row 12): `timeout 540 swift test --package-path Packages/VisualCore --filter
    VisualCoreScenesTests`. — Verified 2026-12-26: `host-scenes` exit 0, 911 tests in 93 suites in 43.1 s (861 of row 6
    + 12 + 16 + 10 + 8 lift tests + 4 build-time tests), polytope pins unedited.
- [X] T-R04F04-021 (lead) Compile-time and build-time evidence.
  - Requirements: spec §Nonfunctional guardrails. Depends on: T-020.
  - Expected, row 13: exit 0, and the log is read: no warning names a file of this gate.
  - Expected, row 14: N equals the file's `@Test` count and the printed milliseconds of L1 … L4 are quoted. Without the
    count line the row proves nothing.
  - Check: `type-check-scan` (row 13): `timeout 540 swift build --package-path Packages/VisualCore --build-tests
    --scratch-path .build/typecheck-vc -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100`.
  - Check: `compile-time` (row 14): `timeout 540 swift test -c release -Xswiftc -enable-testing -Xswiftc
    -DVISUALCORE_AUTOMATION --package-path Packages/VisualCore --filter GeometryBuildTimeTests`. — Verified 2026-12-26:
    `type-check-scan` exit 0, no warning names a file of this gate; `compile-time` exit 0, 4 tests, release build times
    L1 0.364 ms, L2 0.353 ms, L3 5.968 ms, L4 1.117 ms.
- [X] T-R04F04-022 (lead) The pins of the callers after the forwards, and the proof that no pin line was edited.
  - Requirements: FR-R04F04-006, -011; SC-R04F04-006. Depends on: T-020.
  - Row 49 runs first. Ripple Clockwork and Harmonic Helix build their picking tubes with `PickShape.curve`, which calls
    `CurveSamples`; no scene digest covers picking. Expected: 24 tests in 2 suites (13 + 11 at analyze), both pinned
    interaction digests unchanged.
  - Expected, row 19: the same games as T-003, by name (14, plus any that landed since). Row 28: N above 0 in 2 suites.
  - Expected, rows 20, 21 and 23 … 27: "lines … equal `<base>`", five digests each. Row 22: no output, exit 0.
  - The script compares the same line numbers in both versions. If another gate moved the block of a file, that gate's
    commit replaces `<base>` in that row, `<first>` and `<last>` are read again, and the tick says so.
  - Check: `curve-picking` (row 49): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    'RippleClockworkInteractionTests|HarmonicHelixInteractionTests'`.
  - Check: `scene-pins` (row 19): `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
    digestsArePinned`.
  - Check: `pins-color-vaults` (row 20): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/ColorVaults/SceneTests/ColorVaultsSceneTests.swift <first> <last>`.
  - Check: `pins-harmonic-archipelago` (row 21): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/HarmonicArchipelago/SceneTests/HarmonicArchipelagoSceneTests.swift <first> <last>`.
  - Check: `pins-core` (row 22): `git diff --exit-code <pins> --
    Packages/VisualCore/Tests/VisualCoreScenesTests/MeshCapsulePinTests.swift
    Packages/VisualCore/Tests/VisualCoreScenesTests/MeshCompatibilityTests.swift
    Packages/VisualCore/Tests/VisualCoreScenesTests/PolytopeMeshesTests.swift
    Packages/VisualCore/Tests/VisualCoreScenesTests/HarmonicCurvesTests.swift`.
  - Check: `pins-pendulum-levels` (row 23): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PendulumTimeglass/SceneTests/PendulumTimeglassSceneTests.swift <first> <last>`.
  - Check: `pins-phase-prism` (row 24): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PhasePrism/SceneTests/PhasePrismSceneTests.swift <first> <last>`.
  - Check: `pins-polar-waveglass` (row 25): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/PolarWaveglass/SceneTests/PolarWaveglassSceneTests.swift <first> <last>`.
  - Check: `pins-ripple-clockwork` (row 26): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/RippleClockwork/SceneTests/RippleClockworkSceneTests.swift <first> <last>`.
  - Check: `pins-standing-wave-garden` (row 27): `python3 scripts/compare_line_range.py <base>
    Packages/ExperiencesRound03/StandingWaveGarden/SceneTests/StandingWaveGardenSceneTests.swift <first> <last>`.
  - Check: `aurora-loom` (row 28): `timeout 540 swift test --package-path Packages/ExperiencesRound02 --filter
    'AuroraLoomSceneGeometryTests|AuroraLoomRegressionGoldenTests'`. — Verified 2026-12-26: `curve-picking` 13 + 11
    tests, both interaction digests unchanged; `scene-pins` 15 games (14 and Phase Garden); seven pin blocks equal
    afd10abe9; `pins-core` no diff; `aurora-loom` 22 tests in 2 suites.
- [X] T-R04F04-032 (lead) The whole VisualCore package, the content of the CI job `host-tests` for this package. It runs
  in W7, right after the forwards and before the pushes of T-018 and T-023 (moved here from Phase 9 by analyze; the
  number is kept).
  - Requirements: FR-R04F04-011; SC-R04F04-006; spec §Exit gates. Depends on: T-022.
  - Expected: exit 0; every "Test run with …" line has 0 failures, and the total is quoted (3,623 tests at R04-F03).
  - Check: `host-full` (row 35): `timeout 540 swift test --package-path Packages/VisualCore`. — Verified 2026-12-26:
    `host-full` exit 0, 3,688 tests over 12 bundle lines, 0 failures (counted again from the log).
- [X] T-R04F04-033 (lead) The seven-step ProjectM reference regression in two chunks, in W7 on the same tree as T-032.
  `<clone>` is a fresh APFS clone of the working tree, made after chunk 1 so that it holds the built frameworks and both
  forwards.
  - Requirements: FR-R04F04-011; SC-R04F04-006. Depends on: T-032.
  - Expected: "PASS: 3/3 steps passed", then "PASS: 4/4 steps passed"; `External/projectm-ios` stays unchanged. The tick
    records the tree hash of `Packages/VisualCore` in the T-023 commit. Later commits of this gate change no VisualCore
    source; if one does, T-032 and T-033 run again.
  - Check: `reference-1` (row 36): `python3 scripts/release_check.py --only reference-engine-xcframework
    reference-build-projectm-ios-sim reference-clean`.
  - Check: `reference-2-x` (row 37): `python3 <clone>/scripts/release_check.py --only
    reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
    projectm-reference-ios26`. — Verified 2026-12-26: (tree of `Packages/VisualCore`: 719f73e24) `reference-1` 3/3 and
    `reference-2-x-r2` 4/4 steps passed on a
    clone of the tree with both forwards. The first `reference-2-x` (exit 1) had been given a clone without
    `Harnesses/`: its two rendering steps passed, the two harness steps found no project; the rerun is the same clone
    with the folder added.
- [X] T-R04F04-023 (lead) API proof, then the commit that closes W7 (both forwards and the build-time tests); push it
  together with the commit of T-018.
  - Requirements: FR-R04F04-010; SC-R04F04-006. Depends on: T-021, T-022, T-032, T-033.
  - Expected: rows 16 and 17 exit 0 with "undocumented: 0"; row 17's declaration count is quoted; the forwards changed
    no baseline line.
  - Check: `api` (row 16): `python3 scripts/check_public_api.py`.
  - Check: `documented-decls` (row 17): `python3 scripts/check_public_api.py --packages Packages/VisualCore --baseline
    .build/r04f04-vc-api.txt --update`. — Verified 2026-12-26: `api` 6,571 declarations and `documented-decls` 4,934,
    undocumented 0 in both; no baseline line changed. Committed with this tick.

## Phase 8: US5 — Stills, simulators and the audit (P2)

**Goal**: one audit of 58 needs, and a picture of each lift from the real renderer.

**Independent test**: `audit-probe` finds 58 needs and 54 of 54 declarations; `stills-27-x` passes five stills.

- [X] T-R04F04-024 [P] [US5] (agent D)
  `Packages/VisualCoreRendering/Tests/VisualCoreRenderingTests/Round4GeometryStillsTests.swift`, suite
  `Round4GeometryStillsTests` (`#if os(iOS)`, serialized, main actor), per plan §Stills:
  - five 64 × 64 stills through `RenderHost.renderOffscreen(width: 64, height: 64, time: 0)` with `PartMeshDrawing`:
    `framed-cube`, `wedge-edges` (2-4, 2-5, 4-6, 5-7, 6-7, radius 0.12, 8 sides), `tick-ribbon` (width 0.5, initial
    normal (0, 0, 1)), `frustum-loft`, `crystal-joint` (octahedron chamfered at depth 1; capsule radius 0.15, 6
    segments, (0, 2, 0) to (2, 0, 0));
  - camera: `OrbitCamera` at the centre of the parts' common bounds, distance 3.0 × the bounds radius, yaw −0.6, pitch
    0.35, 60° vertical field of view; black background; one opaque colour per part with one channel at 1;
  - checks: more than 0 and fewer than all pixels lit (any channel above 10); the lit pixels' centre within 4 pixels of
    the projected bounds centre; against `ProjectedCoverage.mask` of the front-facing triangles only, drawn ≥ 0.95 and
    stray ≤ 0.02; after `destroy()`, `gpuParts == 0` and `leaked == 0`; no golden pixels;
  - output: `PROBE still <id> covered <n> offset <px> drawn <r> stray <r> sha256=<hex>`; PNGs `<id>.png` through
    `StillImageEncoder.writePNG` when `VC_WRITE_STILLS` names a folder.
  - Requirements: FR-R04F04-012; SC-R04F04-008. Depends on: T-023. Proof: T-027. — Verified 2026-12-26: the installed
    suite has 5 tests; `stills-27-x` exit 0.
- [X] T-R04F04-025 [US5] (lead) W8: install the file, commit, push, and make the export (plan §Simulator route 1 … 3).
  - Extract `git archive HEAD` into a fresh `<export>`; clone `External/projectm-ios/Build/ANGLEFrameworks` into the
    same relative place (`cp -c -R`, no symlink); delete `docs/architecture/geometry-audit-round4/ios27` there if it
    exists.
  - The file compiles only for iOS. A trial build may use an overlaid export first, but the recorded runs use an export
    of the commit. An export that another gate uses is not replaced.
  - Requirements: FR-R04F04-012. Depends on: T-024.
  - Expected: the tick records the exported HEAD and the tree hashes of `Packages/VisualCore` and
    `Packages/VisualCoreRendering`. No run-check. — Verified 2026-12-26: file committed as de46abd3c; the export holds
    7a6141d6f (VisualCore tree 719f73e24, VisualCoreRendering tree dc874d23d). It is the shared warm export refreshed by
    `git archive`, not a fresh folder; before the run no `ios27` still folder of this gate existed in it. The push
    follows with the CI mirrors.
- [X] T-R04F04-026 (lead) The scenes tests on both runtimes from the export, one after the other. The iOS 26.5 run stays
  in this gate, because the feature has no X gate that could carry it (ruling O2).
  - Requirements: FR-R04F04-011; SC-R04F04-001 … -005. Depends on: T-025.
  - Expected: each log shows the N of `host-scenes` (re-read if another gate landed) and 0 failures, so every pinned
    digest is equal on 3 of 3 platforms.
  - Check: `scenes-27-x` (row 29): `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCore
    --scheme VisualCore-Package --destination sim-27.2 --action test --result-name r04f04-scenes-27-x --only-testing
    VisualCoreScenesTests`.
  - Check: `scenes-26-x` (row 30): `python3 <export>/scripts/xcodebuild_package.py --package Packages/VisualCore
    --scheme VisualCore-Package --destination sim-26.5 --action test --result-name r04f04-scenes-26-x --only-testing
    VisualCoreScenesTests`. — Verified 2026-12-26: `scenes-27-x` and `scenes-26-x` exit 0, each 911 tests in 93 suites,
    the count of `host-scenes`.
- [X] T-R04F04-027 [US5] (lead) The stills and the two curve suites of VisualCoreRendering. Set
  `TEST_RUNNER_VC_WRITE_STILLS` in the shell, never in the argv, to the absolute path of the export's own
  `docs/architecture/geometry-audit-round4/ios27`. After the run, copy the five PNGs into
  `docs/architecture/geometry-audit-round4/ios27/`, look at each, prove the copy equal, commit.
  - Requirements: FR-R04F04-006, -012; SC-R04F04-008. Depends on: T-025.
  - Expected, row 31: N equals the file's `@Test` count, five `PROBE still` lines, quoted with their SHA-256.
  - Expected, row 32: "worst 0/255 limit 0/255 over 5 stills".
  - Expected, row 50, after row 31 from the same export and with the variable unset: "Executed 6 tests, with 0 failures"
    (1 + 5 at analyze). `CurveBatchRuntimeTests` and `FamilyBatchFrameTests` build ribbons and tubes from
    `CurveSamples`; they check lit pixels and the centre colour, so this row shows that they still draw. That the
    samples are bit-equal is proven by the pins of rows 12, 19 and 49. One runtime is enough for it.
  - Check: `stills-27-x` (row 31): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name
    r04f04-stills-27-x --only-testing VisualCoreRenderingTests/Round4GeometryStillsTests`.
  - Check: `curve-frames-27-x` (row 50): `python3 <export>/scripts/xcodebuild_package.py --package
    Packages/VisualCoreRendering --scheme VisualCoreRendering-Package --destination sim-27.2 --action test --result-name
    r04f04-curve-frames-27-x --only-testing VisualCoreRenderingTests/CurveBatchRuntimeTests
    VisualCoreRenderingTests/FamilyBatchFrameTests`.
  - Check: `stills-copy-equal` (row 32): `python3 scripts/compare_stills.py --a
    docs/architecture/geometry-audit-round4/ios27 --b <export>/docs/architecture/geometry-audit-round4/ios27 --limit
    0`. — Verified 2026-12-26: `stills-27-x` exit 0, 5 tests; SHA-256 crystal-joint ee2aa7c2…, framed-cube a7a3422c…,
    frustum-loft 213e52f0…, tick-ribbon 01d01063…, wedge-edges e34e5630…; all drawn 1.0, stray 0.0; `stills-copy-equal`
    worst 0/255 over 5; `curve-frames-27-x` 6 tests, 0 failures. Each picture was looked at; the wedge facet is seen
    almost from the side.
- [X] T-R04F04-028 [US5] (lead) `SPEC/model/audit_round4_geometry.py`: add the 8 lift declarations (`framed`, `aligned`,
  `points`, `edges`, `PolytopeEdge`, the subset `edgeTubes`, `tickRibbon`, `loft`) to `DECL` and to the needs they
  serve; add `Mesh.beads` and `BeadShape`, which turn need 24 from pending to covered; add `--audit <doc>`, which
  compares every `file:line` of the document; exit 1 on any miss.
  - The script exits 0 today whatever it finds. So prove that it can fail: against a copy of the audit in `<scratch>`
    with one line number changed, it exits 1 and names that row. This helper run is quoted in the tick of T-029.
  - Requirements: FR-R04F04-012; SC-R04F04-007. Depends on: T-023. Proof: T-029. — Verified 2026-12-26: the script holds
    the lift, bead and `--audit` checks; proven by T-029.
- [X] T-R04F04-029 [US5] (lead) `docs/architecture/geometry-audit-round4.md`: 58 needs of 25 games in 8 families, each
  with its verdict (20 covered, 17 composition, 12 served by the four lifts, 0 pending, 9 portrayal) and its
  declarations by file and line, read after W7.
  - Per lift: callers, digests, still (linked, with SHA-256), counts, cost and facing. Per need: whether the mesh is
    built once and placed, or rebuilt on a rule change; never per frame (plan §Pre-mortem).
  - Need 24 (ghost snapshots) is covered by `Mesh.beads` and `BeadShape`, cited by file and line. A note names
    `SpokeLayout.point` for G09, G11 and G15. A name that is not in the baseline is written without backticks, for
    example the internal `CurveSamples.runs`.
  - Requirements: FR-R04F04-012; SC-R04F04-007. Depends on: T-018 (baseline), T-027, T-028.
  - Expected, row 33: 58 needs; 54 of 54 declarations found, each at the audit's file and line.
    Row 34: "PASS N cited names found in the public API". Commit the audit and the script; push.
  - Check: `audit-probe` (row 33): `python3
    specs/r04-f04-procedural-surface-ribbon-and-shape/model/audit_round4_geometry.py . --audit
    docs/architecture/geometry-audit-round4.md`.
  - Check: `audit-names` (row 34): `python3 scripts/check_doc_names.py docs/architecture/geometry-audit-round4.md`. —
    Verified 2026-12-26: `audit-probe` exit 0: 58 needs, 54 declarations, 150 file:line entries; `audit-names` 58 names.
    A copy with one line number changed gives "MISS row 1" and exit 1.

## Phase 9: Polish (lead)

The whole-package run and the reference regression (T-032, T-033) stand in Phase 7.

- [X] T-R04F04-030 (lead) `Packages/VisualCore/README.md`: section "Round 4 geometry (R04-F04)" with the four lifts,
  `PolytopeEdge`, their suites and the link to the audit; the picking text names `MeshScreenHit`.
  - Requirements: FR-R04F04-010, -012. Depends on: T-023, T-029.
  - Expected: "PASS: every VisualCore API the consumer uses is documented"; the log lists `ok PolytopeEdge` and
    `ok MeshScreenHit` (the one undocumented name before the edit). The script also reads the contracts, so it proves
    only `MeshScreenHit`; the section of the lifts is read, and the tick names its heading and the names it holds.
  - Check: `documented-api` (row 18): `python3 scripts/check_documented_api.py --sources
    Packages/VisualCore/Tests/VisualCoreScenesTests`. — Verified 2026-12-26: `documented-api` exit 0, with `ok
    PolytopeEdge` and `ok MeshScreenHit`; the section "Round 4 geometry (R04-F04)" was read and names the four lifts,
    their suites and the audit.
- [X] T-R04F04-031 (lead) The other documents, with counts as the logs print them:
  - `docs/automatedtesting.md`: the R04-F04 entry (pins before a forward, the shared drop rule, rows that can pass
    without proving anything, the still camera, the export route) and "Last updated";
  - `docs/catalog/shared-feature-map.json`: the `rounds-03-12` F04 note gains "As built by R04-F04: …"; then
    `python3 scripts/render_autocreator.py` renders it into `Auto-Creator.md`;
  - `README.md`: the row "Round 4 geometry (R04-F04)" and the date. The edit is made on a copy of
    `git show HEAD:README.md`, stored with `git hash-object -w` and staged with `git update-index --cacheinfo`; the same
    edit goes into the working tree, and foreign hunks stay unstaged. Never `git add README.md` or `git commit -a`.
  - Requirements: FR-R04F04-012. Depends on: T-030.
  - Expected: exit 0 three times. Docs commit; push.
  - Check: `render` (row 38): `python3 scripts/render_autocreator.py --check`.
  - Check: `docs` (row 39): `python3 scripts/validate_docs.py`.
  - Check: `autocreator` (row 40): `python3 scripts/validate_autocreator.py`. — Verified 2026-12-26: `render`, `docs`
    and `autocreator` exit 0; the testing entry, the F04 note of the shared feature map and the README row are written.
- [X] T-R04F04-034 (lead) The script tests alone, one after the other. No other build, run-check, tick, ledger write or
  agent write runs meanwhile, in this or another gate. Each takes `--timeout 900`; the patterns are quoted in zsh.
  - Requirements: spec §Exit gates. Depends on: T-031.
  - Expected: "OK" and "Ran N tests" with N above 0, three times.
  - Check: `script-tests-a` (row 41): `python3 scripts/test_scripts.py -k '__main__.[A-L]*'`.
  - Check: `script-tests-b` (row 42): `python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`.
  - Check: `script-tests-c` (row 43): `python3 scripts/test_scripts.py -k 'tool_tests_*'`. — Verified 2026-12-27: the attested runs of this closing batch are cited: R03-G20-04 `script-tests-a`, `-b`, `-c`, exit 0 at 3e606d687, 557 + 508 + 356 tests; `scripts` and `Tools` are unchanged since (docs/automatedtesting.md).
- [X] T-R04F04-035 (lead) The CI read. Work never waits for it. When the pushed head's run is not finished, the tick
  says that the read is deferred by the owner ruling of 2026-12-26 and gives the run id and the state seen. A deferred
  read is not called a pass. A real failure is fixed; a runner-capacity cancel is rerun with `gh run rerun --failed`.
  - Requirements: spec §Exit gates. Depends on: T-031.
  - Check: `ci-read` (row 44): `gh run list --workflow ci.yml --branch main --limit 3`. — Verified 2026-12-27: CI read deferred by the owner's ruling of 2026-12-26: the commits of this gate are not pushed yet; the last ci run of main, 52036946061, is still pending and does not hold them. Failures will be fixed when a run is read.

## Phase 10: Close (lead)

- [X] T-R04F04-036 (lead) Reconcile spec, plan, research, data model, contracts and quickstart with the installed code
  and the measured values. Record dated "Reconcile amendments" below; "proposed" is dropped where a thing exists.
  - The public declarations of the four new files equal the contracts' signatures; `git show --stat` of the gate's
    commits names no `Package.swift`, `project.yml`, `ci.yml`, `Vendor/angle` or `External/projectm-ios` path.
  - Requirements: FR-R04F04-010, -012. Depends on: T-026, T-029, T-034, T-035.
  - Expected: `docs-r2` (the argv of row 39) exits 0 when a document changed. — Verified 2026-12-26: ten documents
    reconciled (I18 … I31) in bb6374af0; the overflow case found without a test has one (`suite-frame-r2`, 13 tests).
- [X] T-R04F04-037 (lead) Run `/speckit-converge`, then `/speckit-implement` for what it appended, each through its
  skill, until converge appends nothing.
  - A task that changes `VCS` or `VCST` repeats rows 12, 16, 19, 22, 29, 30, 33 and 49 under their next names, and rows
    35 … 37; one that changes the stills suite repeats rows 31 and 32 from a new export.
  - Requirements: spec §Exit gates. Depends on: T-036. Expected: the last converge round appends nothing. — Verified 2026-12-27: rounds 1 and 2 were implemented through the skills; round 3 by an independent reviewer appended nothing.
- [X] T-R04F04-038 (lead) The close, in this order:
  1. pin check: `pins-core-r2` (the argv of row 22) prints nothing and exits 0;
  2. audit check: `audit-probe-r2` (the argv of row 33) exits 0, since another gate's commit may have moved a line;
  3. every planned row has an exit-0 record, and every tick quotes its counts;
  4. `catalog`, last, after any `planning_index.py build`;
  5. `python3 scripts/migration_ledger.py seal --gate R04-F04`, then `record --gate R04-F04 --result pass`;
  6. the README row "pass" with its date (as a blob, T-031), commit, `prepush_scan.py`, push, then
     `python3 scripts/migration_ledger.py next`.
  - Requirements: every FR and SC. Depends on: T-037.
  - Check: `catalog` (row 45): `python3 scripts/build_catalog.py --check`. — Verified 2026-12-27: pins-core-r2, audit-probe-r2, catalog exit=0 (catalog last); 52 passing, 1 failed attempts; record R04-F04 pass; README row "R04-F04 pass (2026-12-27)" staged as a blob; no physical destination in the gate's argvs; the last pin ran after the last test edit.

## Dependencies

- T-001, T-002 → T-003 → T-004 → T-005 → T-006 → the agents.
- Drafts run in parallel after T-006: A (T-007 → T-008), B (T-010 → T-011), C (T-013 → T-014), D (T-016 → T-017).
- Installs run in this order, one window each: T-009 → T-012 → T-015 → T-018. The order is the lead's convenience; no
  lift needs another lift.
- T-018 → T-019 → T-020 → T-021, T-022; T-022 → T-032 → T-033; T-021, T-033 → T-023 (all in W7).
- T-023 → T-024 → T-025 → T-026, T-027 (one simulator run at a time). T-023 → T-028. T-027, T-028 → T-029.
- T-029 → T-030 → T-031 → T-034, T-035.
- T-026, T-029, T-034, T-035 → T-036 → T-037 → T-038.
- Stories: US1 … US4 are independent of each other. US5 needs all four.

## Parallel example

1. After T-006, agents A, B, C and D draft their test and source files at once, each in its own scratch copy.
2. While they draft, the lead may prepare the audit table text in `<scratch>`; its line numbers come from T-029.
3. After T-023, agent D drafts the stills suite while the lead edits the audit script (T-028).
4. Every `swift test`, simulator run, reference chunk and script-test run is alone.

## Implementation strategy

- **MVP:** Phases 1 and 2 with US1 and US2 (the 7 Crystal solids). Each lift is shippable alone at its window's commit.
- **Increments:** US3 (trails), US4 (shafts), the forwards, then US5 (stills and audit).
- **Rollback:** revert the commits. The three edits of existing files keep every pinned digest.
- The gate closes only with all five stories.

## Coverage

| Requirement | Tasks |
|---|---|
| FR-R04F04-001 frame mapping, identity equal | T-007, T-008, T-009 |
| FR-R04F04-002 L1 refusals and `aligned` | T-007, T-008, T-009 |
| FR-R04F04-003 polytope points | T-010, T-011, T-012 |
| FR-R04F04-004 polytope edges, `PolytopeEdge` | T-010, T-011, T-012 |
| FR-R04F04-005 edge subset and forward | T-010, T-011, T-012, T-020 |
| FR-R04F04-006 tick ribbon, one drop rule | T-005, T-013, T-014, T-015, T-022, T-027 |
| FR-R04F04-007 L3 refusals | T-013, T-014, T-015 |
| FR-R04F04-008 loft | T-016, T-017, T-018 |
| FR-R04F04-009 L4 refusals | T-016, T-017, T-018 |
| FR-R04F04-010 home, purity, `///`, baseline | T-006, T-008, T-009, T-011, T-012, T-014, T-015, T-017, T-018, T-023, T-030, T-036 |
| FR-R04F04-011 digests, pins, capsule loop, reference | T-001 … T-005, T-007, T-010, T-013, T-016, T-019, T-020, T-022, T-026, T-032, T-033 |
| FR-R04F04-012 audit, stills, documents | T-024, T-025, T-027 … T-031, T-036 |

| Success criterion | Tasks |
|---|---|
| SC-R04F04-001 L1 digests, 3 platforms | T-002, T-007, T-009, T-026 |
| SC-R04F04-002 L2 hashes and `c29ca9b9…` | T-002, T-010, T-012, T-020, T-026 |
| SC-R04F04-003 L3 runs, v and digests | T-002, T-013, T-015, T-026 |
| SC-R04F04-004 L4 digests | T-002, T-016, T-018, T-026 |
| SC-R04F04-005 at least 18 refusals (6 + 3 + 4 + 5) | T-007, T-009, T-010, T-012, T-013, T-015, T-016, T-018, T-026 |
| SC-R04F04-006 API +11, pins, reference 7 of 7 | T-003, T-009, T-012, T-015, T-018, T-022, T-023, T-032, T-033 |
| SC-R04F04-007 58 needs, 54 declarations | T-028, T-029, T-038 |
| SC-R04F04-008 five stills | T-024, T-027 |

| Run-check rows of the plan | Task | | Run-check rows of the plan | Task |
|---|---|---|---|---|
| 1 | T-001 | | 16, 17 | T-023 |
| 2, 3 | T-002 | | 29, 30 | T-026 |
| 5 | T-003 | | 31, 32, 50 | T-027 |
| 4 | T-004 | | 33, 34 | T-029 |
| 6 | T-005 | | 18 | T-030 |
| 7, 15 | T-009 | | 38, 39, 40 | T-031 |
| 8, 46 | T-012 | | 35 | T-032 |
| 9, 47 | T-015 | | 36, 37 | T-033 |
| 10, 48 | T-018 | | 41, 42, 43 | T-034 |
| 11 | T-019 | | 44 | T-035 |
| 12 | T-020 | | 45 | T-038 |
| 13, 14 | T-021 | | reruns: `docs-r2` | T-036 |
| 19 … 28, 49 | T-022 | | reruns: `pins-core-r2`, `audit-probe-r2` | T-038 |

Tasks without a run-check of their own: T-006 (briefs), T-007, T-008, T-010, T-011, T-013, T-014, T-016, T-017 and
T-024 (agent drafts, proven by the lead's install task), T-025 (export), T-028 (proven by T-029), T-036, T-037.

| Edge case or counterexample | Task |
|---|---|
| Counterexample 1 (arc length is not time) | T-013 (v 3/7 at the resting point, 4/7 at tick 4) |
| Counterexample 2 (mirrored frame) | T-007 |
| Counterexample 3 (a joint without faces) | T-010 (region points), T-024 (`crystal-joint`) |
| Capsule about 1e-160 long still returns a mesh | T-007, T-019 |
| Collapsed upper or lower loop; loop length overflow | T-016 |
| Bad width inside a rest; trail that never moves | T-013 |
| Coincident end points (sliver) | T-010 |

## Points for analyze (2026-12-26, tasks step)

- **P1 (contract L4, a test that can hide a missing check).** The contract tests refusal 5 with "steps of 1e160" and
  gives no height. At height 1 the area products overflow too, so refusal 6 also throws and a missing refusal 5 goes
  unseen. T-016 uses height 1e-7. The contract should state it. The compiled prototype lacks refusal 5.
- **P2 (plan §Two writers is incomplete).** It names only R03-G20-04 and R03-G21-04. R03-G16-06 also adds a file to
  VisualCoreScenes (`ScenePickCache.swift`), and R03-G17-05, R03-G19-05 and R03-G24-03 or R03-G25-03 add files elsewhere
  in `Packages/VisualCore` or its tests. Its rule 2 already covers them by path; the text should name them. The plans
  read name no other gate that edits this gate's three existing files. R03-G16-06 is being implemented now (uncommitted
  files under `Packages/ExperiencesRound03` on 2026-12-26), so its lift may land first and raise the base counts.
- **P3 (row 15 against "commit per lift").** Plan §Order of work 3 commits each lift with its baseline lines and cites
  row 15, one run-check that proves +11. Four updates are needed. This list records row 15 once, at the last lift, and
  runs the same command unrecorded before; the alternative is `api-update`, `-r2`, `-r3`, `-r4`.
- **P4 (row 18 does not prove the README).** `check_documented_api.py` also reads `specs/*/contracts/*.md`, and contract
  L2 already names `PolytopeEdge`. Only `MeshScreenHit` depends on the README edit (run on 2026-12-26: 206 of 207
  documented). The section for the lifts is proven by reading.
- **P5 (`CurveSamples` callers).** CHK032 names Aurora Loom and Harmonic Helix. Ripple Clockwork's and Harmonic Helix's
  picking files build `CurveSamples` too, and scene digests do not cover picking. A run of
  `RippleClockworkInteractionTests` and `HarmonicHelixInteractionTests` after T-005 would. `CurveBatchRuntimeTests` and
  `FamilyBatchFrameTests` in VisualCoreRendering are also callers and are not rerun.
- **P6 (capsule about 1e-160 long).** FR-R04F04-011 requires bit-equality for every input and gives this case as the
  reason for the internal loop, but no contract tests it. T-007 adds one test; contract L1 §Tests should list it.
- **P7 (spec wording).** FR-R04F04-009 reads "a non-finite point a lower loop whose length is not finite": a comma is
  missing.
- **P8 (test first is not observable).** Agents do not build, so no red run is recorded. The order is the hand-over
  order of the files. If a red run is wanted, the lead must install each test file first.
- **P9 (line ranges).** Rows 20, 21 and 23 … 27 compare fixed line numbers. A gate that inserts lines above them
  (R03-G19-05 works on Pendulum Timeglass, R03-G16-06 on Color Vaults) fails the row though no pin changed. T-022 gives
  the rule.
- **P10 (order of pushes).** Plan §Order of work pushes the forwards before `host-full` and the reference regression.
  This list keeps that order. Running rows 35 … 37 directly after T-023 would find a failure earlier.
- **P11 (stills suite is compiled late).** It is iOS only, so the host never compiles it and it is committed before its
  first build. T-025 allows an unrecorded trial build in an overlaid export.
- **P12 (run time of rows 5 and 19).** No earlier record runs `digestsArePinned` over the whole Round 3 package, so
  its time is unknown. The CI mirror of one group took up to 465 s with all its tests. Ruling O5 gives the split.
- **P13 (quickstart, low).** It lists only part of the 45 commands and refers to plan §Evidence for the names. One
  sentence that the plan's table is the full list would be clearer.

## Analyze amendments (2026-12-26)

The analysis ran before implementation, first against `ca378e829` and again against HEAD `3e75ffb98`, because
R03-G21-04's lift landed meanwhile. No critical finding. P1 … P13 above are settled by the entries that name them.
 50 planned run-checks (rows 46 … 50 are new).

- **I1 (high, P1).** Contract L4 tested the length overflow without a height, and at height 1 the test cannot fail when
  refusal 5 is missing. A scratch program showed it: at height 1 the area check throws; at 1e-7 the prototype, which
  lacks refusal 5, returns a mesh with four texture coordinates that are not finite. The contract now states 1e-7 and
  calls refusal 5 mandatory. Changed: contract L4, research G16, §Ownership, T-018.
- **I2 (high, P9).** Rows 20, 21 and 23 … 27 held fixed line numbers. `compare_line_range.py` knows only one line range
  for both versions, no named block, so the old rule (replace `<base>` alone) would also have failed after a shift. The
  lines are read at T-001 and read again whenever `<base>` is replaced. Changed: plan §Evidence, §Conventions, T-001,
  T-022.
- **I3 (high, P2).** The writer list was incomplete, and one gate was missing everywhere: `SphereFraming.farToNear`
  (R03-G17-05 or R03-G18-05) adds a file to VisualCoreScenes. The lifts of R03-G16-06 and R03-G21-04 have
  landed, so the counts of the tasks step (6,551 declarations, 846 tests in 84 suites) were stale; HEAD has 6,560, 858
  and 87. Every criterion is now relative (N + 11). Changed: spec §Audit summary (round-three lifts), plan §Two writers
  and row 1, research, the gate table, T-001.
- **I4 (medium, P3).** Each lift commit records its own baseline update: rows 15, 46, 47 and 48 (`api-update`, `-r2`,
  `-r3`, `-r4`) with +2, +7, +1 and +1 lines. Changed: plan §Evidence and §Order of work, T-009, T-012, T-015, T-018.
- **I5 (medium, P5).** Picking had no proof. New row 49 `curve-picking` runs both interaction suites right after the
  forwards. New row 50 `curve-frames-27-x` runs `CurveBatchRuntimeTests` and `FamilyBatchFrameTests` once on iOS 27.2.
  The other `CurveSamples` callers are inside VisualCoreScenes (row 12), in Harmonic Helix's scene (row 19) and in
  Aurora Loom (row 28). Changed: plan §Evidence, quickstart, CHK032, T-022, T-027, T-037.
- **I6 (medium, P10).** T-032 and T-033 move into W7, before the commit of T-023. The commit of T-018 is pushed together
  with it unless another gate has to push first. The latest records took 80 s (whole package) and 56 s and 51 s
  (reference). Changed: plan §Order of work, §Lift windows, T-018, T-023, T-032 … T-034, dependencies.
- **I7 (medium).** The window check wanted no uncommitted file under all of `Packages`, while its own rule spoke of
  `Packages/VisualCore`. With a game gate always in progress, no window could open. It now leaves out the experience
  packages, except before the runs that compile them. VisualCoreRendering stays in the check, because the baseline scan
  reads it. Changed: plan §Two writers rule 2, §Lift windows.
- **I8 (medium).** SC-R04F04-007 and row 33 fixed 52 declarations and one pending need. R03-G21-04 landed `Mesh.beads`,
  `BeadShape` and `SpokeLayout.point` during the analysis (`f622e65c3`). Need 24 is now covered (20 / 17 / 12 / 0 / 9)
  and the total is 54 (46 existing, 8 lifted). Changed: spec §Audit summary, user story 3, SC-007 and §Rejection, plan
  §Two writers rule 5 and row 33, data model, quickstart, T-028, T-029.
- **I9 (medium, P6).** Contract L1 lists the tiny-capsule test and the range test. The scratch program gives 65 vertices
  and 336 indices for 4 segments, not 74 and 384, because the revolution welds the two side rings. Changed: contract L1,
  research G17, T-007.
- **I10 (medium).** The tick rule wanted "Test run with N tests" from every simulator run; the two XCTest classes of row
  50 print "Executed N tests". Changed: plan §Evidence, §Conventions, T-027.
- **I11 (low, P7).** The missing comma in FR-R04F04-009 is set; the meaning is unchanged. Changed: spec, plan A10.
- **I12 (low, P8).** The documents say plainly that no red run is recorded. Changed: plan §Constitution Check IV,
  §Tests.
- **I13 (low, P4).** Row 18 proves only `MeshScreenHit`; the README section of the lifts is proven by reading. Changed:
  plan §Evidence notes, T-030.
- **I14 (low, P13).** The quickstart says that the plan's table is the full list, and shows the two new commands.
- **I15 (low, P12).** Ruling O5 stays: one filter, split by game near 540 s. The longest single `digestsArePinned` on
  record took 100 s. Changed: T-003.
- **I16 (low, P11).** The unrecorded trial build of the stills suite in an overlaid export stays (T-025). No text
  changed.
- **I17 (low).** "A frame off by 1e-10" did not say how. T-007 now names a scaled axis and a tilted axis. Export and
  clone carry this gate's own folder names. Changed: T-007, §Conventions, plan §Simulator route.

**Prompt items that do not apply to a shared CPU feature:** a unique mechanic and shader signature, bundle and game
identity, texture memory and a shader version (no game, no GLSL file). Thread affinity concerns only the stills suite
(main actor).

**Assumptions to verify before execution:**

- N, the scenes test count and the pin lines (T-001); which gate lifted what in the meantime (each window);
- the total time of `digestsArePinned` over the Round 3 package (row 5, no record yet);
- equal digests on iOS 27.2 and 26.5, the capsule and tube pins included, which use `sin` and `cos` (rows 29, 30);
- the five still predictions and that the stills suite compiles for iOS (rows 31, 32).

## Reconcile amendments (2026-12-26)

Made at T-036 against the installed code (lifts `8a71509b2`, `8a2338c53`, `5f15f27f5`, `45b55984f`; forwards
`24d68d8d8`; stills suite `de46abd3c`; audit and documents `2d65260c0`) and the run-check records. The numbering
continues I1 … I17.
No box, tick or source is changed by this section.

- **I18 (wording).** "Proposed", "not yet built" and "estimate" are dropped where the thing exists. The public
  declarations of the four new files equal the contracts' signatures (2, 7, 1 and 1). The spec's section "Proposed
  files" is now "Files (built)"; plan A8 and the checklist cite it by the old name. Changed: spec, plan, data model,
  contracts L1 … L4.
- **I19 (audit totals).** The spec's verdict table still held the draft's 19 covered and 1 pending. It now reads 20, 17,
  12, 0 and 9, as the audit and `audit-probe` do. Changed: spec §Audit summary.
- **I20 (line numbers).** The header comments of the forwards moved two declarations: `Mesh.capsule` stands at
  MeshPlacement.swift:147 (was :144), the older `edgeTubes` at PolytopeMeshes.swift:142 (was :140). Changed:
  contracts L1 and L2, research §0.
- **I21 (count of T-032).** The `host-full` log holds 12 result lines that add up to 3,688 tests in 369 suites. The tick
  of T-032 first said 3,687 tests over 11 lines, without the line "Test run with 1 test in 0 suites"; it is corrected.
  All passed.
- **I22 (push of T-018).** The L4 commit `45b55984f` was pushed with `8525005fd`, before the forwards, the whole package
  and the reference regression had run. T-018 allows this only for another gate's push and asks the tick to say so; the
  tick does not. The commit was complete by itself, and the later checks passed. Changed: plan §Order of work.
- **I23 (export).** §Conventions and plan §Simulator route ask for a folder of this gate's own. The runs used the
  shared warm export of R03-G16-06, refreshed to `7a6141d6f`, as the tick of T-025 says. Changed: plan §Simulator route.
- **I24 (reference regression).** `reference-2-x` is a recorded failure (exit 1, 2 of 4 steps): the clone lacked
  `Harnesses/`. The proof of row 37 is `reference-2-x-r2`. Changed: plan row 37 and §Simulator route, quickstart.
- **I25 (tree of the regression).** T-033 wants the tree hash of `Packages/VisualCore` in the T-023 commit, and its tick
  has none. It is `719f73e24`. Later commits changed only the package README (tree `115042fe9`); `Sources` (`e071f6aba`)
  and `Tests` (`b1c062e11`) are the same trees, so T-032 and T-033 need no new run.
- **I26 (pinned games).** `scene-pins-before` ran 14 games and `scene-pins` 15. The 70 digests of the 14 games are equal
  in both logs. Phase Garden landed in between, so this gate has no earlier value for it; its own pins pass. Changed:
  plan row 19.
- **I27 (order in W7).** Rows 13 and 14 ran before row 49, and rows 16 and 17 before rows 36 and 37. Changed: plan
  §Order of work.
- **I28 (measured values).** Suite times, build times and still figures come from the logs. The recorded release times
  are above the plan's scratch figures (L3 5.968 ms against 3.4 ms). Changed: plan §Performance Goals and §Stills,
  research §Measurements at implement, quickstart §Measured values.
- **I29 (tests beyond the contracts).** The suites also test the order of L1's refusals, the contact region of two
  octahedra, budgets one index short, and `CurveSamples` closed records after the move. Changed: contracts L1 … L3.
- **I30 (other gates).** Pendulum Timeglass's forward to `Mesh.beads` and `SpokeLayout.point` landed, and Phase Garden
  and Time-Lock Labyrinth use both. `SphereFraming.farToNear`, `LitPartDrawing.translucentClasses`,
  `LitShading.levelled`, `TickBlend` and `HexSymmetry` are not in the shared sources. Changed: spec, plan §Two writers.
- **I31 (scope of the commits).** The gate's commits name no `Package.swift`, `project.yml`, `ci.yml`, `Vendor/angle` or
  `External/projectm-ios` path. The five committed PNGs have the SHA-256 values that `stills-27-x` printed.

**Open at reconcile:** `script-tests-a`, `-b`, `-c` (T-034), `ci-read` (T-035), `docs-r2` (T-036), `pins-core-r2`,
`audit-probe-r2` and `catalog` (T-038).

- **I32 (2026-12-27, convergence; corrects I25)**: `10d8407c5` added `overflowIsReportedByTheMeshCheck` to
  `MeshFrameTests` (13 tests, `suite-frame-r2`), so the `Tests` tree changed after the regression. `Sources` changed by
  one comment line only; the reference regression needs no new run.

## Phase 11: Convergence

Round 1 (2026-12-27, an independent reader; code against spec, plan, tasks and constitution): no gap in the code; three
gaps in evidence and documents.

- [X] T-R04F04-039 (lead) Correct the counts after the overflow test: `contracts/l1-frame-placement.md` and
  `docs/architecture/geometry-audit-round4.md` name 13 tests with `suite-frame-r2`, and an amendment corrects I25, per
  contract L1 §Tests (partial). — Verified 2026-12-27: both documents name 13 tests with `suite-frame-r2`; amendment
  I32; `validate_docs.py` exit 0.
- [X] T-R04F04-040 (lead) Run the frame suite with `overflowIsReportedByTheMeshCheck` once on iOS 27.2 from the next
  export, per spec edge case L1 overflow (partial).
  - Check: `suite-frame-27` : the export's `scripts/xcodebuild_package.py` with `--only-testing` of `MeshFrameTests`. —
    Verified 2026-12-27: `suite-frame-27` exit 0 on iOS 27.2 from the export of 2521e66eb, 13 tests in 1 suite.
- [X] T-R04F04-041 (lead) Record `docs-r2` (argv of row 39) after the last document edit, per T-R04F04-036 (partial). —
  Verified 2026-12-27: `docs-r2` exit 0 after the last document edit.

## Phase 12: Convergence

Round 2 (2026-12-27, an independent reader): no gap in shipped code; two low gaps in documents.

- [X] T-R04F04-042 (lead) Say in `docs/architecture/geometry-audit-round4.md` that `scenes-27-x` and `scenes-26-x` ran
  12 of the 13 tests of L1, that the 13th ran on iOS 27.2 in `suite-frame-27` and has no iOS 26.5 run, and set the
  status
  line of `spec.md`; then record `docs-r3`, per SC-R04F04-001 and T-R04F04-036 (contradicts). — Verified 2026-12-27: the audit's L1 row names 12 and 13 tests with their runs; status line set; `docs-r3` exit 0.
