# Research: R03-G20-04 — Time-Lock Labyrinth: procedural geometry scene compiler

**Date**: 2026-12-26 | **Spec**: [spec.md](spec.md) | **Plan**: [plan.md](plan.md)

Every decision below was settled by reading the committed source at `bfe6e12c8` (the clarify commit is `21366947c`; no
later commit touches `Packages/ExperiencesRound03/TimeLockLabyrinth`, `Packages/ExperiencesRound03/PendulumTimeglass`
or `MeshPlacement+DialMark.swift`), by rerunning the specify model, by the plan model `derive.py`, and by a
scratch compile of the proposed Swift in a `git archive` copy outside the repository (never committed; the numbers it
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

## Decisions

### D0 — The bead-stack lift (clarify Q4, branch A)

- **Decision**: if this gate reaches implement before R03-G21-04, it lifts `Mesh.beads(at:shapes:)` with `BeadShape`
  (sphere, cube, badge) into `VisualCoreScenes` (new file `MeshPlacement+Beads.swift`; contracts/beads.md, the same
  signature, order and refusals as R03-G21-04's). Pendulum Timeglass's `echoesMesh`
  (PendulumTimeglassSceneCompiler.swift:306) and the per-tick loop of `rulesBoundParts` (:574–584) forward to it. API
  baseline +2 / −0 for the beads, +4 / −0 with `SpokeLayout` (D10b; 6,551 → 6,555).
- **Rationale**: rule 13 (one builder, no copy) and the lead's ruling O1; the scratch compile proves bit-equal
  forwarding. Lifting the badge here too leaves one contract for both install orders.
- **Rejected**: a Time-Lock Labyrinth copy (rule 13); `Mesh.echoStack(centres:boxed:…)` (two shapes only, so Phase
  Garden would need a second builder or an overload).

### D0b — Adoption (clarify Q4, branch B)

- **Decision**: if R03-G21-04 lifted its bead builder first, this gate calls it for the path and does not touch
  `VisualCoreScenes`, Pendulum Timeglass or the API baseline. The name and signature are the same as on branch A. The
  path's vertex counts do not change (a bead is the same `dialMark` piece); the adoption is proven by `host-shared` (the
  lifted suite at this gate's commit) and by `pathUsesTheSharedStack`.
- **Consequence**: rows marked [A] in the plan's run-check table are not run; the reference regression is not run
  (no VisualCore change by this gate). The lead decides the branch once, at the start of implement, from
  `git grep -n -E 'func beads\(' -- Packages/VisualCore/Sources` and the R03-G21-04 ledger state.

### D1 — Targets and dependencies

- **Decision**: four new targets mirroring Pendulum Timeglass (Package.swift:189–216): `TimeLockLabyrinthScene`
  (Core, VisualCoreScenes, VisualCoreMath, VisualCoreSimulation), `TimeLockLabyrinthSceneTests`,
  `TimeLockLabyrinthExperience` (Scene, Core, VisualCoreRendering on iOS only, VisualCoreScenes, VisualCoreMath) and
  `TimeLockLabyrinthExperienceTests`; library products `TimeLockLabyrinthScene` and `TimeLockLabyrinthExperience`
  after the core product (:96). No app target, scheme, bundle or XcodeGen change (the experience joins the app at
  X-R03-G20).

### D2 — Layout and parts

- **Decision**: spec clarifications 1 … 3 as written; `cellCentre` is `LatticeLayout.cellCentre(_:size:lift:)`
  (LatticeLayout.swift:17), the bed `LatticeLayout.bed(size:margin:thickness:)` (:30). Parts in order: ground, route,
  corridors, every door k in gate order, then every dial k in gate order (not interleaved), path, sweep j, traveler,
  sentinel j, cursor, verdict.
- **Scratch finding**: posts of a door sit across the direction of travel (the door's axis follows the step from the
  previous route cell; `alongX` when the column index changes). Gaps between merged shapes are all positive
  (`derive.py` I): echo 0.05, sweep 0.20, panel 0.02, lintel 0.02, badge and tag 0.01, exit ring 0.02.

### D3 — Records and digest

- **Decision**: records text and digest exactly as spec clarification 5 (header `tl-scene 1\n<tier> <row>\n`, per
  part `kind index meshDigest records`, `readout`, `judgement`); the records digest omits mesh digests (so the model can
  check it). Swap contacts are read from `readout.ticks[t].contact?.swapped` (Run.swift:71 and BodyContact.swift:18),
  since `LabyrinthJudgement.caught` carries no swap flag (Run.swift:86).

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
  corridors, sweeps) per row in a fixed array. At most 45 keys per row (tl-097), 180 over four rows < 256; the largest
  cached part 76,864 bytes (tl-100's door); 180 × 76,864 = 13,835,520 < 32 MiB.
- **Measured (scratch)**: 2,930 tick scenes with one cache per pattern set 6.1 s against 42.5 s fresh.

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
- **Runtimes**: iOS 27.2 here; the scene digests, the stills and the comparison between the runtimes on iOS 26.5 are
  X-R03-G20's (owner's faster-gates rule).

### D9 — CI group e (clarify Q1)

- **Decision**: `TimeLockLabyrinth` leaves group c (ci.yml:316) and joins group e (:333) as
  `'PendulumTimeglass|TimeLockLabyrinth'`, with a dated comment; past 459 s in the local mirror a new group at
  the next free letter (R03-G16-06 takes f for Color Vaults) holds `TimeLockLabyrinth`. Estimate: Pendulum Timeglass
  143.3 s (R03-G19-04 `ci-mirror-e`) + Time-Lock Labyrinth core about 36 s (its suites in R03-G20-03's `ci-mirror-c`
  log) + the scene suites 100 … 200 s → 280 … 380 s. Group c without it: 350.2 s minus about 36 s → about 315 s.

### D10 — Pendulum Timeglass's rules-bound loop

- **Decision**: forward both per-tick loops (`echoesMesh` and `rulesBoundParts`' echoes) to the lift, so no copy of the
  stack stays in Pendulum Timeglass; `rulesBoundFitsEveryTier` and the probe's `rules_bound` lines stay equal
  (`pt-unchanged`). `no-echo-copy-pt` proves neither loop remains. Ruled by the lead (O3).

### D10b — Dial pointer (O6, ruled 2026-12-26)

- The cursor's pointer repeats Pendulum Timeglass's expression (x + r sin θ, y, z − r cos θ), which R03-G21-04 lifts as
  `SpokeLayout.point(around:radius:spoke:of:y:)` with the operations in the same order. Branch B calls it. Branch A
  lifts it together with `Mesh.beads` by that gate's contract, unchanged (+4 / −0 in all); a private copy is refused by
  CLAUDE.md rule 13.

### D11 — Compile time

- **Decision**: printed, not asserted (SC-008), release build with `-DVISUALCORE_AUTOMATION`. R03-G19-04 measured
  pt-093's target at 8.246 ms with 6,726 vertices at row 0; tl-087's target has 15,438, so about 19 ms by vertices,
  under 50 ms (scratch debug 165 ms). The tick compares the printed time with 50 ms and records a finding above it.

### D12 — Probe

- **Decision**: 343 promised lines in two tests (241 in `piecesAndRulesBound` plus scenes, 102 in
  `probeCacheAndSteps`: 101 cache lines and 1 steps line), counted by `probeListsEveryPromisedField` (data model §5).

## Measurements to record at implement

`host-shared`, `pt-unchanged`, `host-visualcore-scenes`, `probe`, `host-scene*`, `pin-set`, `probe-r2`, `ci-mirror-e`,
`ci-mirror-c-r2`, `sim-27`, `stills-27`, `compile-time` (tl-087 ms), `reference-1/2`, and any test above
30 s that waits for a shared `static let` (recorded, not shortened).
