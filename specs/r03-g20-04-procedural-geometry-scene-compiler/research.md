# Research: R03-G20-04 — Time-Lock Labyrinth: procedural geometry scene compiler

**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

Every decision below was settled by reading the committed source at `bfe6e12c8` (the clarify commit is `21366947c`; no
later commit touches `Packages/ExperiencesRound03/TimeLockLabyrinth`, `Packages/ExperiencesRound03/PendulumTimeglass`
or `MeshPlacement+DialMark.swift` up to that reading; at analyze the lift `f622e65c3` and Pendulum Timeglass's
forwarding `0579eafa2` were read too), by rerunning the specify model, by the plan model `derive.py`, and by a
scratch compile of a Swift draft in a `git archive` copy outside the repository (never committed; the numbers it
gave are cross-checks, the evidence is the run-checks of §Run-checks in the plan).

## Model rerun and extension

- The specify model (`run_all.py`, `tlrules.py`, `tlfixtures.py`, `tlscene.py` in
  `.autonomy/private/lead-scripts/g2004/`) was rerun from the repository root with `python3 -I`: exit 0, output
  byte-equal to the lead's `out.txt` (SHA-256 `2b85a20d…`), 16 of 16 committed facts reproduced, prediction digest
  `60725005a7ea971eacb5666ba2db6aeae6a3b76816d5a356cc8a2d3497453947` (unchanged).
- The plan model `derive.py` (same folder) imports the four modules unchanged plus a copy of R03-G19-04's `ptrules.py`
  and `ptscene.py` (under `pt/`, unchanged) and prints every number the plan needs: the pieces table, the rules bound
  and memory, a counts digest over the 200 focus scenes (part kinds and vertices / triangles per row), the five still
  scenes (parts, vertices, cache keys, witness steps, bounding radius, pixel scale), the fixtures' bounds, the echo
  stacks of both games through the proposed lift, the replay subset, the refusal population against an independent
  `isBoard`, the gaps between merged shapes and the probe line count. Run twice: byte-equal output, **derived digest
  `32a7a4cd3b86827b4fdd10f4125c37a49ba125399f90a5d4889db7dd9fd2a7b8`**.
- Derived facts (all also asserted inside the model): records digest over the 200 records texts `5cf6284c…` (equal to
  the specify model); counts digest `22d827fb2776a10fd029c511727dafd6ac8a42753fe24f3e3f52876ffedbce5c`; echo stacks of
  the 200 Time-Lock Labyrinth paths equal the path part's counts on all four rows (digest `c303ea3d…`); the 1,888 echo
  parts of Pendulum Timeglass (472 per row) equal their counts through the proposed lift (digest
  `e6331f29…`), with Pendulum Timeglass's records digest `616bd199…` reproduced first; the refusal population of 1,100
  mutated pattern sets gives 175 boards, 200 `gates`, 675 `gate <k>`, 50 `locked <k>`, with 0 disagreements between the
  reason order and an independently written `isBoard`.

- Added at analyze: `probe.py` (same folder) imports the specify modules unchanged and prints the 343 promised probe
  lines of contracts/scene.md §5 (`probe.txt`, SHA-256
  `fb8edeecc8257dc971519f678a7c51af354918adfe4bfb6596e3c9697b4b7d04`); two runs agree. The digests of `run_all.py` and
  `derive.py` are unchanged.

## Scratch compile (cross-check, not evidence)

A copy of `Packages` from `git archive HEAD` (outside ~/Documents) with a trimmed VisualCore manifest held the proposed
lift, the Pendulum Timeglass forwarding and a draft of the two scene files. Results (debug build, this Mac):

- Lift under its first name `Mesh.echoStack`: 4 tests and the copied `MeshDialMarkTests` 4 tests: "8 tests in 1 suite
  passed". **Repeated at checklist (2026-12-26) with R03-G21-04's `Mesh.beads(at:shapes:)`:** 800 path parts (the 200
  start and target paths on four rows, 307,236 vertices), 1,888 echo parts of Pendulum Timeglass (371,952 vertices) and
  16 rules-bound echo parts are equal, mesh and digest, to the merged dial marks of today; all paths validate closed.
  So both stacks are expressible with the shared contract at equal counts and bytes.
- Forwarding: Pendulum Timeglass's `digestsArePinned`, `PendulumTimeglassPinSetTests`, `echoesFollowTheRun` and
  `edgeLevelsAreClosed` passed (4 tests in 2 suites), and the five printed scene digests equal the committed pins
  (`PendulumTimeglassSceneTests.swift:369–373`). So the forwarding is bit for bit, as clarify Q4 requires.
- Scene draft: records digest over the 200 focus scenes `5cf6284c…` (equal to both models); vertex sums per row
  1,490,489 / 1,086,721 / 984,541 / 705,261; every part closed with no problem; no step-down; 2,930 tick scenes at
  tier 3, largest 7,761; cache keys 8,604 over rows 0 … 3 for the 462 witness settings and 362 steps; step changes
  dial 362, path 285, verdict 244, traveler 122, door 109, nothing else; fixtures' counts and records equal the model;
  refusals `tier`, `tick`, `gates`, `gate 0`, `gate 1` with `r3-g20.scene`.
- Timing (debug, parallel `concurrentPerform`): 800 focus scenes fresh 16.1 s; 2,930 tick scenes fresh 42.5 s, with one
  cache per pattern set 6.1 s; tl-087's target at tier 0 alone 165 ms (best of 5, debug; release is measured by
  `compile-time`); the whole scratch sweep suite (4 tests) 135.8 s under a contended machine.
- Bounding spheres of the still scenes (scratch `MeshBounds`, equal to the model's box estimate to 4 decimals): tl-001
  3.7523, tl-021 5.3871, tl-041 5.7700, tl-061 5.4608, tl-081 6.3190. The scratch scene digests are not pins: the pins
  are written by the RECORD runs of the repository code only.
- Public declarations of the scene draft: 58 (`check_public_api.py --update` on a scratch root), 0 undocumented.
- **At analyze**, against the installed `Mesh.beads` and `SpokeLayout.point`: the draft of the scene and a drawing after
  Pendulum Timeglass's compile (macOS; iOS simulator), 58 + 11 public declarations; compiled with a printer, the draft
  gives 323 of the 343 probe lines equal to `probe.py`'s (all scenes, extremes, sums, cache keys, bounds and the three
  digests). Pieces, rules bound, stills, counterexamples, steps, tick sweep, gaps and memory were not in that printer.

## Decisions

### D0 — Shared builders adopted (clarify Q4; settled at analyze)

- **Decision**: R03-G21-04 implemented first. `f622e65c3` holds `BeadShape`, `Mesh.beads(at:shapes:)`
  (`MeshPlacement+Beads.swift`) and `SpokeLayout.point(around:radius:spoke:of:y:)` (`SpokeLayout.swift`), with 7 tests,
  4 API lines (6,556 → 6,560) and the README sentences; `0579eafa2` forwards Pendulum Timeglass's two bead loops and its
  pointer. This gate calls both and does not touch `VisualCoreScenes`, Pendulum Timeglass or the API baseline.
- **Proof**: `host-shared` (the lifted suites at this gate's commit), `pathUsesTheSharedStack`, `cursorMarksTheTick`,
  and Pendulum Timeglass's pins inside `ci-mirror-e`. The path's vertex counts do not change (a bead is the same
  `dialMark` piece). No reference regression is due: no VisualCore change here, and R03-G21-04 ran the seven steps.
- **Rejected**: a Time-Lock Labyrinth copy (rule 13); `Mesh.echoStack(centres:boxed:…)`, this gate's first proposal (two
  shapes only, so Phase Garden would need a second builder).

### D1 — Targets and dependencies

- **Decision**: four new targets mirroring Pendulum Timeglass (Package.swift, now :258–285): `TimeLockLabyrinthScene`
  (Core, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation), `TimeLockLabyrinthSceneTests`,
  `TimeLockLabyrinthExperience` (Scene, Core, VisualCoreRendering on iOS only, VisualCoreScenes, VisualCoreMath) and
  `TimeLockLabyrinthExperienceTests`; library products `TimeLockLabyrinthScene` and `TimeLockLabyrinthExperience`
  after the core product (:96, :98, :99). As installed the targets stand at :216, :223, :230 and :238, and the
  experience tests also depend on `VisualCoreTestSupport` (the stills folder switch). No app target, scheme, bundle or
  XcodeGen change (the experience joins the app at X-R03-G20).

### D2 — Layout and parts

- **Decision**: spec clarifications 1 … 3 as written; `cellCentre` is `LatticeLayout.cellCentre(_:size:lift:)`
  (LatticeLayout.swift:17), the bed `LatticeLayout.bed(size:margin:thickness:)` (:30). Parts in order: ground, route,
  corridors, every door k in gate order, then every dial k in gate order (not interleaved), path, sweep j, traveler,
  sentinel j, cursor, verdict.
- **Scratch finding**: posts of a door sit across the direction of travel (the door's axis follows the step from the
  previous route cell; `alongX` when the column index changes). Gaps between merged shapes are all positive
  (`derive.py` I): echo 0.05, sweep 0.20, panel 0.02, lintel 0.02, badge and tag 0.01, exit ring 0.02.

- **As installed**: the path, the route tiles, the rails and badges, the sweeps and the sentinels are `Mesh.beads`
  calls (`.sphere`, `.cube`, `.badge`); door boxes are `Mesh.bevelledBox`, the dial `Mesh.sectorRing` and
  `Mesh.dialMark`, the cursor `Mesh.capsule` and `Mesh.sphere`, the rings and the frame `Mesh.band`. The counts are the
  model's, since a `.badge` bead is the same `Mesh.flatPrism`.

### D3 — Records and digest

- **Decision**: records text and digest exactly as spec clarification 5 (header `tl-scene 1\n<tier> <row>\n`, per
  part `kind index meshDigest records`, `readout`, `judgement`); the records digest omits mesh digests (so the model can
  check it). Swap contacts are read from `readout.ticks[t].contact?.swapped` (Run.swift:71 and BodyContact.swift:18),
  since `LabyrinthJudgement.caught` carries no swap flag (Run.swift:86).
- **Access (analyze)**: `TimeLockLabyrinthRun.normalized` (Run.swift:452) and `run` (:385) are internal to the core, so
  the scene passes the validated patterns to `readout`; a board is its own normalized form. `LabyrinthTick` has no
  offsets: a sentinel's offset is the index of its cell in `level.corridor(j)` minus its amplitude, from the one
  readout.

### D4 — Focus tick

- **Decision**: escaped → arrival tick a, caught → contact tick, stranded → horizon H (clarify Q2).

### D5 — Detail rows and budget

- **Decision**: the table of clarification 4; `SceneRowPlan.firstFitting` (SceneRowPlan.swift:28) with the "Temporal
  puzzles" family budget (BatchPlanner.swift:18, :118–121). No curriculum scene steps down; the rules bound (37,003
  vertices, 25 parts) fits tier 3's 39,321 vertices, 48 draw calls and 819 instances. A test seam with a budget of
  11,000 steps tl-087's target down to row 2 (10,516) and 7,000 refuses (row 3 needs 7,748).

### D6 — Cache

- **Decision**: one `MeshCache` (MeshCache.swift:21, cap 256 entries and 32 MiB) per `LabyrinthSceneCache`, keys
  `kind << 56 | row << 52 | index << 48 | value` (kind 0 door with the open bit, 1 dial with the pattern bits, 2 path
  with all gate bits, 3 traveler with the route index, 4 sentinel with offset + 8); level-only meshes (ground, route,
  corridors, sweeps) per row in a table keyed by the row (at most 4 entries, read by key only; planned as a fixed
  array). At most 45 keys per row (tl-097), 180 over four rows < 256; the largest
  cached part 76,864 bytes (tl-100's door); 180 × 76,864 = 13,835,520 < 32 MiB.
- **Measured (scratch)**: 2,930 tick scenes with one cache per pattern set 6.1 s against 42.5 s fresh. The installed
  walk took 10.4 s in `probe-r2`. Keys, key totals and the largest part (76,864 bytes) are asserted by
  `cacheEqualsCompileAndCountsPartBuilds` and `sceneCacheEvictsOldestPastItsCap`.

### D7 — Errors

- **Decision**: `TimeLockLabyrinthSceneError` with `tier`, `tick`, `patterns(reason:)`, `budget(tier:vertices:)`,
  `mesh(part:reason:)` and `reasonCode` `r3-g20.scene`, conforming to `SceneBudgetFailure` (SceneRowPlan.swift:13),
  which includes `SceneMeshFailure` (SceneMeshBuild.swift:10); the last two cases are those protocols' requirements.
  Reason order tier, tick, gates, gate k, locked k (FR-012).

### D8 — Stills from an export (2026-12-26 stall)

- **Decision**: since 2026-12-26 simulator test runners stall in `open()` under ~/Documents. The simulator and still
  runs go from a `git archive HEAD` export outside ~/Documents, with the ANGLE frameworks the rendering package needs
  APFS-cloned into the same relative place (`External/projectm-ios/Build/ANGLEFrameworks`, 18 MB, untracked build output
  of the pinned submodule, so the archive does not carry it), and the export's own `scripts/xcodebuild_package.py`
  called by a relative path from the repository root, as R04-F03's `math-27-x` did. Stills are written to the export's
  `docs/apps/time-lock-labyrinth/stills/ios27` (`TEST_RUNNER_VC_WRITE_STILLS` exported for `stills-27` only), then
  copied to the repository by the lead and compared (`stills-copy-equal`: `compare_stills.py --a … --b …`, since `--dir`
  fails without an `ios26` folder). The reference chunk 2 runs from an APFS clone the same way
  (R04-F03's `reference-2-x`).
- **Settled (lead, 2026-12-26)**: an `ExperiencesRound03` export with APFS-cloned ANGLE frameworks built and passed 61
  tests on iOS 27.2 (O2).
- **As run**: export of `7a6141d6f`; `build-experience-x` 108.8 s, `sim-27` 116.7 s, `stills-27` 18.9 s, all exit 0.
- **Runtimes**: iOS 27.2 here; the scene digests, the stills and the comparison between the runtimes on iOS 26.5 are
  X-R03-G20's (owner's faster-gates rule).

### D9 — CI group e (clarify Q1)

- **Decision**: `TimeLockLabyrinth` leaves group c (ci.yml:316) and joins group e (:333) as
  `'PendulumTimeglass|TimeLockLabyrinth'`, with a dated comment; past 459 s in the local mirror a new group at
  the next free letter (g at analyze; f is Color Vaults') holds `TimeLockLabyrinth`. Estimate: Pendulum Timeglass
  143.3 s (R03-G19-04 `ci-mirror-e`) + Time-Lock Labyrinth core about 36 s (its suites in R03-G20-03's `ci-mirror-c`
  log) + the scene suites 100 … 200 s → 280 … 380 s alone; Pendulum Timeglass's scene run took
  192.1 s beside other work (`R03-G21-04.pt-unchanged`), so the mirror runs alone. Group c without it: 397.6 s
  (`R03-G21-03.ci-mirror-c`) minus about 36 s → about 360 s.
- **As committed** (`5063511ad`): group c at ci.yml:316 without `TimeLockLabyrinth`, group e at :335 with
  `'PendulumTimeglass|TimeLockLabyrinth'` and the dated comment above it. Group times: e 290 s, c 455 s, then 315 s
  without the two games of the new group g.

### D10 — Dial pointer (O6)

- **Decision**: the cursor's pointers call `SpokeLayout.point(around: door, radius: 0.50, spoke: tick mod L, of: L, y:
  1.10)`, the lift of Pendulum Timeglass's expression (x + r sin θ, y, z − r cos θ). A private copy is refused by
  CLAUDE.md rule 13; T-033 reads the two scene files for one.

### D11 — Compile time

- **Decision**: printed, not asserted (SC-008), release build with `-DVISUALCORE_AUTOMATION`. R03-G19-04 measured
  pt-093's target at 8.246 ms with 6,726 vertices at row 0; tl-087's target has 15,438, so about 19 ms by vertices,
  under 50 ms (scratch debug 165 ms). The release value is 18.652 ms (`compile-time`, 2026-12-27). The tick compares the
  printed
  time with 50 ms and records a finding above it.

### D12 — Probe

- **Decision**: 343 promised lines in two tests (241 in `piecesAndRulesBound` plus scenes, 102 in
  `probeCacheAndSteps`: 101 cache lines and 1 steps line), counted by `probeListsEveryPromisedField` (data model §5);
  the formats are frozen in contracts/scene.md §5, and the log is compared with the model's `probe.txt`.

## Measurements

Read on 2026-12-26 from the run-check records (exit code, `elapsed_seconds`, build included) and their logs. The machine
also did other work, so times are not benchmarks. Nothing here is a device measurement.

| Check | Exit | Elapsed | Printed |
|---|---|---|---|
| `baseline`, `tl-core-unchanged` | 0 | 0.03 s each | no difference to `f622e65c3` |
| `documented-decls-before` | 0 | 0.1 s | 223 public declarations, 0 undocumented |
| `host-shared` | 0 | 5.2 s | 11 tests in 2 suites |
| `probe` | 0 | 37.7 s | 1 test; 8 lines equal to the first 8 of `probe.txt` |
| `build-scene` | 0 | 13.6 s | build complete |
| `host-scene` | 0 | 110.3 s | 36 tests in 2 suites, 92.7 s |
| `host-scene-a2` | 0 | 136.9 s | 36 tests in 2 suites, 124.9 s |
| `host-scene-r2` | 0 | 115.2 s | 37 tests in 3 suites, 92.2 s |
| `pin-set` | 0 | 10.8 s | 1 test in 1 suite |
| `probe-r2` | 0 | 90.1 s | 2 tests in 1 suite, 80.2 s; 343 lines equal to `probe.txt`, no `PROBE error` |
| `build-experience` | 0 | 7.7 s | build complete (the target is empty on macOS) |
| `documented-decls` | 0 | 0.1 s | 292 public declarations, 0 undocumented |
| `build-experience-x` | 0 | 108.8 s | test build succeeded, iOS 27.2 |
| `sim-27` | 0 | 116.7 s | 37 tests in 3 suites, 104.4 s; 3 tests in 1 suite, 1.6 s; 343 lines equal to `probe.txt` |
| `stills-27` | 0 | 18.9 s | 3 tests in 1 suite, 1.5 s |
| `stills-copy-equal` | 0 | 0.2 s | worst 0/255 over 5 stills; `SHA256SUMS` ok |
| `ci-mirror-e`, `ci-mirror-c-r2` | exit 0 | 290 s; 455 s | then g split off, c 315 s |
| `type-check-scan-r2` | 0 | 9.0 s | from removed module folders; no slow expression |
| `compile-time` (tl-087, release) | 0 | 1 test | 18.652 ms against 50 ms |

Scene digests at the targets and escape ticks, tier 0; the same in `host-scene`, `host-scene-a2`, `host-scene-r2` and
`sim-27`, and pinned in `TimeLockLabyrinthSceneTests.pinnedDigests`:

| Level | Tick | Scene digest |
|---|---|---|
| tl-001 | 5 | `3c7e9ace53ffa4e73e612a37f76ee7eaa76d0721f3cf3f59abd492485e1422d2` |
| tl-021 | 9 | `640fd4ae76fb2f23c4a69bb974409b3ccaa66d25b3f076f614e1700cbb85fc0e` |
| tl-041 | 11 | `4ea7d503f6375463767d274211109407f03a9e86a82c96b0bedd7c304eb3950b` |
| tl-061 | 15 | `e76b6e97101eba73ae389c0b8de6b3d19ef7a1daae75c4d98068fd2bbc2fa26a` |
| tl-081 | 24 | `db7258fbf9b42d72e0e3e8436e6bf8e3e49d31d118507bb920fa37b811f50352` |

Stills on iOS 27.2, 256 × 256; `sim-27`, `stills-27` and `SHA256SUMS` hold the same hashes:

| Still | Covered pixels | Drawn | Stray | PNG SHA-256 |
|---|---|---|---|---|
| tl-001 | 9,571 | 1.0 | 0.0 | `29e5e9de390b5585b3a39286237bc40a3b36b845a2db7b111314adcfe5da5aec` |
| tl-021 | 7,956 | 1.0 | 0.0 | `c3ec9b355f0497c5bddc8727eea0aef723c9d030b8a2a997cd90ee61b5561150` |
| tl-041 | 8,518 | 1.0 | 0.0 | `0f28259c55eba9fcd0409eab3d9ae5df91f2535daffa49f85d0221691f0ac3c4` |
| tl-061 | 7,399 | 1.0 | 0.0 | `c413e562411fb028723554abc751d5bce996663f6b57af3e0348fb3447a8c03d` |
| tl-081 | 7,192 | 1.0 | 0.0 | `ef787d41c68d931ed63dc3ec2177aefc26eef50b0693d8fcb4f03da415d7b4f4` |

Shared walks, seconds (the plain `scene-tests` lines of the host logs):

| Walk | Rows | `probe-r2` | `host-scene` | `host-scene-a2` | `host-scene-r2` |
|---|---|---|---|---|---|
| `sweep` | 800 | 23.9 | 62.4 | 65.5 | 54.8 |
| `tickSweep` | 2,930 | 10.4 | 40.3 | 34.5 | 14.3 |
| `stepRows` | 362 | 7.0 | 35.7 | 11.4 | 27.9 |
| `cacheWalk` | 100 | 15.1 | 51.8 | 50.0 | 45.7 |
| `fixtureRows` | 5 | 3.1 | 6.7 | 14.5 | 14.9 |

- **Tests above 30 s:** in the full runs all 34 scene tests report 69 … 101 s (`sim-27`: 78 … 94 s), and
  `piecesAndRulesBound` 73 … 85 s (62.0 s in `probe-r2`, 83.7 s in `sim-27`). They wait for the shared walks or for a
  free thread; the logs do not separate a test's own time. `probeCacheAndSteps` waits for nothing when it runs second:
  18.2 s in `probe-r2`, 39.6 s in `host-scene-a2`. None is shortened, and no time is asserted.
- **`PROBE replay-all-ms`** (462 settings once at tier 3, 1,932,621 vertices): 18,203.9 (`probe-r2`), 19,639.6
  (`host-scene`), 39,625.1 (`host-scene-a2`), 19,184.0 (`host-scene-r2`).
- **`PROBE scene-compile-ms tl-087`** in debug, beside the shared walks: 4,106.4, 1,042.2 and 3,453.6 on the host, 887.8
  on iOS 27.2. These are waits under load and say nothing about SC-008; its release value comes from `compile-time`.
