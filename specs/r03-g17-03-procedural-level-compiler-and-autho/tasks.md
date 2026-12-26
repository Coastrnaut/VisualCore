# Tasks: R03-G17-03 — Photon Orchard: procedural level compiler and authored curriculum

**Input**: [spec.md](spec.md), [plan.md](plan.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/curriculum.md](contracts/curriculum.md), [quickstart.md](quickstart.md),
[checklists/curriculum.md](checklists/curriculum.md)

- **Evidence:** `python3 scripts/migration_ledger.py run-check --gate R03-G17-03 --name <check> -- <command>`, with
  relative paths only (never an absolute or scratchpad path in an argv) and a new name for every run; the names and
  commands are plan.md's "Tests and commands" table. Every run stays under 540 s; a run that nears it is split by
  `--filter` into `<check>-a` and `<check>-b` (whole test classes). Each task names its checks after "Check:".
- **Ticks:** a task is ticked only on a run-check whose recorded `exit=` reads 0, read before the tick (never chained
  after a run-check unread); an agent's report is never evidence. The tick line cites the date, the check name and
  `exit=0`.
- **Commits:** commit after each task with explicit paths (never `git commit -a`; `tick_task` is given the task's
  paths, since it otherwise commits the whole tree, where `.build-typecheck/` and other gates' checks may sit) and
  no trailers. Push in batches (every gate or about 30 minutes, the owner's CI-capacity rule) after
  `python3 scripts/prepush_scan.py` passes. Two code commits:
  - **Commit 1, the lift** (T-R03G1703-002 … 005): `LatticeSymmetry.swift`, `LatticeSymmetryTests.swift`,
    `docs/api/visualcore-public-api.txt` and the ticks, before any game file or the bootstrap resource exists in the
    working tree. The baseline update rides with the source (CI's API check).
  - **Commit 2, the curriculum** (T-R03G1703-006 … 030, R03-G16-03 analyze A6/M1): the sources and tests of agents A
    and B, the probe test, the generated resource, the `Package.swift` entry, the digest pin and the ticks, in one
    commit (as 8e5e58387 did for R03-G15-03); nothing of it is committed or pushed in between.
  - **Shared files** (analyze F3): `Package.swift`, `README.md`, `.github/workflows/ci.yml`,
    `docs/automatedtesting.md` and `docs/api/visualcore-public-api.txt` may hold other gates' uncommitted hunks.
    Before every stage, commit or `--update` run touching one, read `git diff -- <file>` and stage only this gate's
    hunks (`git diff -U0 -- <file>` cut to the own hunks, then `git apply --cached --unidiff-zero`); never
    `git add <file>` whole when a foreign hunk is present. Other gates' uncommitted sources in
    `Packages/ExperiencesRound03` are compiled into every host run: confirm the package builds (`build`) before
    a run whose result a tick cites.
- **Order:** write the tests before the code they prove; the lift before the compiler (the geometry key calls it).
- **Ownership (one writer per file; shared files with the lead only):**
  - The lead owns `Packages/ExperiencesRound03/Package.swift`, `PO/CoreTests/PhotonOrchardProbeTests.swift`, the
    generated resource `PO/Core/Resources/PhotonOrchardCurriculum.json`, `docs/api/visualcore-public-api.txt`,
    `.github/workflows/ci.yml` (only for a group-d move), tuning of `PhotonCurriculumManifest.standard`'s attempt
    limits, the digest pin (one line of agent B's test file, edited only after installation), `README.md`,
    `docs/automatedtesting.md`, the spec documents, every run, pin, tick and commit.
  - Agent A drafts `PO/Core/PhotonOrchardCompiler.swift` and `PO/CoreTests/PhotonOrchardCompilerTests.swift`.
  - Agent B drafts `PO/Core/PhotonOrchardCurriculum.swift`, `PO/Core/PhotonOrchardCurriculum+Authored.swift`
    (`standardAuthored`, the 10 recipes of the spec's "Authored recipes" table with its notes) and
    `PO/CoreTests/PhotonOrchardCurriculumTests.swift`, against the compiler contract.
  - Agent C drafts `VC/Sources/VisualCoreMath/LatticeSymmetry.swift` and
    `VC/Tests/VisualCoreMathTests/LatticeSymmetryTests.swift`.
  - Every agent drafts in a scratchpad copy and never builds, tests, commits or pushes; the lead installs, retests
    every draft and fixes compile errors in place before a task is ticked. The interface between agents is the
    contract: C's `LatticeSymmetry` for A's key; B's types for A's compiler; A's internal helpers (`recipe(of:)`,
    `seenKeys(of:)`, `checkAuthored`, `candidate`, `placed`, `varieties`, `draft`, `traceLevel`, `repaired`,
    `probe`) for B's tests; and A's test-side `enum PhotonCompilerFixtures` in `PhotonOrchardCompilerTests.swift`
    (the small manifest, the exhausted shape, the cx-spare and cx-still recipe forms), which B's tests reference
    and never redefine (analyze F9).
  - An agent's ownership of its files ends at installation (T-004, T-025); afterwards the lead edits them, and may
    narrow `PhotonCurriculumManifest.standardShapes` at T-027 (analyze F21).
- **Fixtures:** recipes in code by plain initializer calls with typed array literals (no nested-closure literals);
  the standard seed 0x000035b065212463 (never changed after the pin); seeded draws from `SeededRandom` with seeds
  derived by `SeedDerivation` from the fixed test constant 0x5EED1703 or from the standard seed; the committed
  R03-G17-02 counterexample levels `r03-g17-cx-spare` (`PhotonSolverFixtures.cxSpare()`), `r03-g17-cx-still`
  (`.cxStill()`), `r03-g17-cx-flag` (`.cxFlag()`) and `r03-g17-cx-tight` (`.cxTight()`) plus their recipe forms
  (cx-spare with hidden target [3, 3, 2]; cx-still with hidden target +y, directions [1, 0, 4, 0, 2]); the brute force
  `PhotonSolverFixtures.brute(_:start:)` (PhotonOrchardSolverTests.swift:367), which judges every setting of
  `OrchardFixtures.allSettings` (PhotonOrchardTestFixtures.swift:374) with the independent plain judgement
  `OrchardFixtures.plainJudge` (line 317) only, plus `PhotonOrchardField.physicalJudge` equal to `.solved` on the
  target; the test-only small manifest of research D9 (id "po-small-test", the 10 standard authored recipes, which
  the authored check never compares with the shape; five shapes with 1 turnable prism, moves 1 … 3, slack 4,
  attempts 300, the cumulative standard ideas, one (lattice size, emitter count) class per band that no other band
  and no authored recipe of another band has: band index 0 4 × 4 × 1 with 1 emitter, 1 5 × 3 × 1 with 1, 2
  4 × 4 × 1 with 2, 3 3 × 3 × 2 with 1, 4 4 × 4 × 2 with 2; bands 0 … 2 flat; band 1 with shifts and decoys 0 … 1;
  bands 2 … 4 foliage 0 … 1 and most 2; the other fields inside the shape bounds, written in the test file's header);
  the exhausted shape of research D9 (turnable 2, emitters 1 … 1, bends 1 … 1, attempts 5); the small manifest,
  the exhausted shape and the recipe forms live in agent A's `PhotonCompilerFixtures` (analyze F9). No placeholder
  levels. Expected numbers come from the spec's model tables; generated expectations are read from the stored
  resource, never re-derived from the model. Pins follow the RECORD rule (spec Q9: pin after the writing run and two
  agreeing host runs; never seal with "RECORD"); analyze F6: the two RECORD runs are two exit-0 runs whose printed
  digests are equal; a failed run keeps its record and the next run takes the next free `-rN`; the T-030 ticks cite
  the first exit-0 `host-core-rN` after the pin.
- **Paths:** `PO` is `Packages/ExperiencesRound03/PhotonOrchard`; `VC` is `Packages/VisualCore`.
- **Test time:** each test case under 30 s on the host and each new suite at most 60 s in the `ci-mirror-c` log
  (measured, never asserted on CI); each band recompiles in one parameterized case through `compileBand` and one
  generated slot per band through `compileSlot` (research D6); the full `compile` only in the probe test's write
  path; no soak or long replay run; generation always bounded (8 repair rounds, 64 start tries, at most 216 settings
  per trace level, twin test or screen in the standard shapes, at most 1,152 key images, the shape's attempts). Test
  runs go in their own call (`run_in_background` when long), never with a trailing `&`.
- **Device and owner items:** none ([device] and [owner] tags are not used). This feature is pure logic; any later
  device check of these levels belongs to the campaign after ImplementationLock-100.
- **Rules for every file:** Swift 6 strict concurrency, `Sendable` values; `///` docs with range, cost and
  determinism on every public declaration; a plain `catch` (never `catch let … as T`) around typed-throws calls;
  loops, not nested literals, for test tables; no e-mail- or UUID-shaped literal, absolute path or denylisted
  ProjectM name; lines at most 120 characters; LF.

## Lessons carried from R03-G16-03 and R03-G15-03 (applied up front)

- **Compile once per process:** a shared static per band; `compile` = concatenation proven on the small manifest.
- **Authored recipes** are checked against moves 1 … 12, their own slack and their band's ideas, never the band shape.
- **Resource bootstrap:** `{}` in the working tree only until the first compile; the `Package.swift` entry is
  committed together with the generated file (A6/M1: one commit, T-006 … T-030).
- **Manifest check order** (A1, A2, A9): "start" before the level build (else `startSolved` hides it), "target" by
  length, range and `physicalJudge` without `isBoard` (so "pinned" stays reachable), "idea" before "note".
- **Small manifest and cross-band duplicate** (A3, M2, M4): key-disjoint (size, emitter count) classes; the copy goes
  through `joinBands` (key `geometryKey`, position (band, index)); rejection counts compared with `attempt` values.
- **Uniqueness proof** (A4, A13): plain-judgement brute force plus `physicalJudge` plus `certify` with an explicit
  `FairnessBudget` (plan §References) on all 100.
- **Pin path** (A5): the digest test prints `PROBE curriculum-digest <value>` and passes while "RECORD", never
  `OrchardFixtures.checkPin` (PhotonOrchardTestFixtures.swift:49), which records an Issue on "RECORD".
- **Copies** (A7): `geometryKey` and "po-key" `fingerprint` compared directly, plus `checkAuthored` with a seen set of
  `seenKeys(of:)` refusing each copy "duplicate".
- **Key unwrap** (A11): `leastFingerprint`'s `String?` unwrapped with `?? CanonicalJSON.fingerprint(image 0)`.
- **Indices** (A15): band indices 0 … 4 in code, the stored `band` field and the idea introduction; prose bands 1 … 5.
- **Commands** (A10, A18, A20): `round03-curricula`, `type-check-scan` and the diagnostic `host-bootstrap` exactly as
  the plan table; `swift test --skip` verified on the toolchain at R03-G16-03 analyze round 2 (M3).
- **API** (A17): `PhotonOrchardCore` is outside the VisualCore API baseline; only the 7 `LatticeSymmetry` lines change.
- **CI group time** (A8): Interference Orchard's tests pushed the group-c mirror to 458 s and it moved to group d;
  group c was 382.0 s at R03-G18-02 and Color Vaults' curriculum (R03-G16-03) shares its headroom, so the new suites
  are budgeted at 60 s each and the move procedure is ready (T-R03G1703-036).
- **CI:** loops, not nested literals; no `catch let … as` on a typed-throws call; pushes batched.
- **Text equals code before close** (T-R03G1703-041).

## Phase 1: Setup

- [X] T-R03G1703-001 (lead) Baseline: `PO/`, `VisualCoreMath` and `VisualCoreSimulation` are unchanged since the
  checklist commit 582b8f44c (equivalent to the plan's 6df995f81 for these paths: the 6df995f81 … 794b16b35 range
  plus the specify, clarify, plan and checklist commits touched only `specs/`; analyze F14), and the round-three
  `Package.swift` is unchanged since a00a91376, whose Color Vaults `resources` hunk is its only change since
  582b8f44c (analyze F1). Expected: exit 0, empty stat, for each. Check: `--name baseline -- git diff --exit-code
  --stat 582b8f44c -- Packages/ExperiencesRound03/PhotonOrchard Packages/VisualCore/Sources/VisualCoreMath
  Packages/VisualCore/Sources/VisualCoreSimulation`; `--name baseline-package -- git diff --exit-code --stat
  a00a91376 -- Packages/ExperiencesRound03/Package.swift`. Refs: FR-R03G1703-012, SC-R03G1703-008. — Verified 2026-12-25: baseline exit=0 (PhotonOrchard, VisualCoreMath, VisualCoreSimulation unchanged since 582b8f44c); baseline-package exit=0 (Package.swift unchanged since a00a91376)

## Phase 2: Foundational — the `LatticeSymmetry` lift (blocks the geometry key)

- [X] T-R03G1703-002 [P] (agent C) Write tests first in `VC/Tests/VisualCoreMathTests/LatticeSymmetryTests.swift`:
  the oracle of spec clarify Q1 on the 14 sizes (4 × 3 × 1, 5 × 4 × 1, 4 × 3 × 2, 5 × 4 × 3; 3 × 3 × 1, 4 × 4 × 1,
  5 × 5 × 1, 3 × 3 × 2, 4 × 4 × 2, 4 × 4 × 3, 2 × 3 × 2, 1 × 5 × 1; 3 × 3 × 3, 1 × 1 × 1), one parameterized case
  per property: count 8, 16 or 48; `identity` first, fixing every cell and axis; the (permutation, mask) order
  (3 × 3 × 3 element 8 is (021, 0); 2 × 3 × 2 element 8 is (210, 0)); a bijection on the box's cells; nil for a
  point outside the box and for an element of another box's list that does not keep this box (102 on 4 × 3 × 1);
  adjacency kept (image(c stepped along a) = image(c) stepped along image(a) wherever the step stays inside);
  `image(of: a.opposite) == image(of: a).opposite`; the 6 axis images pairwise distinct; closure of every ordered
  pair (on every cell and every axis) within the list; distinct cell maps 8 of 16 on 3 × 3 × 1, 4 × 4 × 1 and
  5 × 5 × 1, 4 of 8 on 4 × 3 × 1 and 5 × 4 × 1. Expectations computed by plain loops in the test, never by the type.
  Fixture: the 14 sizes; no random source. Check: `--name host-vc -- timeout 540 swift test --package-path
  Packages/VisualCore` (T-004). Refs: FR-R03G1703-013, SC-R03G1703-009. — Verified 2026-12-25: host-math exit=0 (13 LatticeSymmetry tests, 140 box cases); host-vc exit=0 (whole VisualCore package)
- [X] T-R03G1703-003 (agent C) Write `VC/Sources/VisualCoreMath/LatticeSymmetry.swift` per the contract: `public
  struct LatticeSymmetry: Sendable, Hashable` with `permutation`, `reversals`, a private `init(permutation:reversals:)`
  (no public initializer, no `Codable`), `identity`, `symmetries(of:)` (permutations 012, 021, 102, 120, 201, 210
  that keep the box, each with masks m = 4 · rx + 2 · ry + rz, 0 … 7 ascending), `image(of:in:)` (nil outside the
  box or for a size the symmetry does not keep) and `image(of:)` (raw value j + 3 when s XOR `reversals[j]`); exact
  integer arithmetic, O(1) maps, O(48) list; `///` docs on every public declaration, file header as
  `GridSymmetry.swift`. Expected: T-002's cases pass. Check: `--name host-vc` (T-004). Refs: FR-R03G1703-013. — Verified 2026-12-25: host-math exit=0 (13 LatticeSymmetry tests, 140 box cases); host-vc exit=0 (whole VisualCore package); api-r2 exit=0, no UNDOCUMENTED line
- [X] T-R03G1703-004 (lead) Install agent C's two drafts; scan them for e-mail- or UUID-shaped literals and absolute
  paths; run the lift's host tests and the name check; fix compile errors in place (recorded in the task line).
  Expected: every `LatticeSymmetryTests` case passes and the whole VisualCore package stays green; every public
  name the math sources use is named in a package README or feature contract (`check_documented_api.py` checks
  naming, not `///`). The `///` docs of the lift are proven by `api` (T-005): `check_public_api.py` lists each
  undocumented public declaration as `UNDOCUMENTED` and exits 1 (analyze F2). Check: optional diagnostic first
  `--name host-math -- timeout 540 swift test --package-path Packages/VisualCore --filter LatticeSymmetry`;
  tick evidence `--name host-vc -- timeout 540 swift test --package-path Packages/VisualCore` (the plan table's
  whole package, analyze F12); `--name documented-api-math -- python3 scripts/check_documented_api.py --sources
  Packages/VisualCore/Sources/VisualCoreMath`. Refs: FR-R03G1703-013, SC-R03G1703-009. — Verified 2026-12-25: host-math exit=0 (13 LatticeSymmetry tests, 140 box cases); host-vc exit=0 (whole VisualCore package); documented-api-math exit=0
- [X] T-R03G1703-005 (lead) API baseline: read `git diff -- docs/api/visualcore-public-api.txt` first (a foreign
  hunk stays unstaged, analyze F3); `python3 scripts/check_public_api.py --update`; the diff of
  `docs/api/visualcore-public-api.txt` is exactly the contract's 7 `LatticeSymmetry` lines plus any foreign hunk
  read before (any other line stops the task); `api` also proves the lift's `///` docs (no `UNDOCUMENTED` line,
  analyze F2). Then commit 1 (T-002 … T-005: the two lift files, the baseline, the ticks) and push with the next batch.
  The seven-step reference regression for this VisualCore change runs at the close (T-R03G1703-038). Check: `--name
  api -- python3 scripts/check_public_api.py`. Refs: FR-R03G1703-013, SC-R03G1703-008. — Verified 2026-12-25: no foreign hunk in the baseline before; api (--update) exit=0 wrote exactly the contract's 7 LatticeSymmetry lines; api-r2 (check) exit=0

## Phase 3: Resource bootstrap (lead, working tree only)

- [X] T-R03G1703-006 (lead) Resource bootstrap: `PO/Core/Resources/PhotonOrchardCurriculum.json` holds `{}` in the
  working tree only, created after commit 1; replaced by T-R03G1703-029 and committed only in commit 2. Expected:
  the package resolves and builds with the entry of T-007. Check: `--name host-core-r3` (T-030). Refs:
  FR-R03G1703-010. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; bootstrap {} replaced by the 100-entry resource-write output)
- [X] T-R03G1703-007 (lead) `Packages/ExperiencesRound03/Package.swift`: `PhotonOrchardCore` (line 184) gains
  `resources: [.copy("Resources/PhotonOrchardCurriculum.json")]` as `InterferenceOrchardCore` has; no product, target
  or test target added; the model entry is `InterferenceOrchardCore`'s `resources` line (`Package.swift` line 209,
  analyze F19). Committed in commit 2, own hunk only (analyze F3). Expected: `load()` from `Bundle.module` passes on
  the host. Check: `--name host-core-r3` only (tick evidence, analyze F5); `core-27` and `core-26` are T-034's
  evidence. Refs: FR-R03G1703-010, SC-R03G1703-004. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; load() from Bundle.module passes)

## Phase 4: User Story 1 — a complete, ordered catalog of 100 orchards (P1) 🎯 MVP

- [X] T-R03G1703-008 [P] [US1] (agent A) Write tests first in `PO/CoreTests/PhotonOrchardCompilerTests.swift`,
  part 1:
  - **Construction.** For the 10 authored recipes and 5 fixed generated ones, `level(from:id:budget:)` gives the
    size, emitters, prisms (cells, shifts, start directions), pinned list, fruits and leaves exactly and ignores the
    hidden target; a recipe whose start solves throws `r3-g17.startSolved`; the internal `build(_:setting:id:budget:)`
    builds at any full setting.
  - **Walk = trace.** For each standard shape, 20 seeded `draft` draws (seeds from 0x5EED1703): every beam's walked
    cells, hues, final hue and fruit equal `PhotonOrchardField.trace(level at the hidden target, target, emitter:)`'s
    `path`, `hues`, `finalHue` and `end = .fruit(k)`; no decoy or leaf cell on any path; `physicalJudge` of the
    target `.solved` (SC-R03G1703-009).
  - **Generation.** The drafts lie inside the shape (size from its list, emitter, bend, decoy and foliage counts,
    turnable count, shift 0 without shifts, no ±z draw in a flat lattice), pinned start = target, turnable prisms
    among the beam prisms, `start = target` and the shape's slack; same seed, same recipe; `blocked`, `clash` and
    `sparse` each reached by a named seeded or fixed draft.
  - **Trace level, twin and screen.** On 20 seeded drafts per band, `traceLevel` exists and is refused nowhere;
    `screen` is nil exactly when the solver counts 1 solution; `twin` is nil on every draft that passed generation.
  - **Acceptance.** `accept` with a target that does not solve gives `targetFails`; an over-large slack passed
    directly gives `overBudget`; an accepted level's witness target equals the hidden target and replays with
    `PhotonOrchardReplay.verify` at budget moves + slack.
  - **Compile.** On the small manifest, `compile` equals the concatenation of its 5 `compileBand` calls with summed
    rejections; ids `po-001` …; levels rebuilt with id and budget moveCount + slack; worlds and slots; `compileSlot`
    for each generated slot (2 … 19) of band index 0, with T-013's seen set (the band's authored keys and the
    earlier slots' geometry keys and "po-key" fingerprints; analyze F25), equals the compiled entry after `placed`
    (except index, id, world, tier, palette, variety); a slot outside 2 … 19 throws `.shape(band:reason:
    "position")`.
  Check: `--name host-core-r3 -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PhotonOrchardCoreTests`. Refs: FR-R03G1703-001, -002, -004, -005, SC-R03G1703-009. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent A's draft installed unchanged, built first time (build exit=0); host-bootstrap exit=0 with 131 tests)
- [X] T-R03G1703-009 [US1] (agent A) Write `PO/Core/PhotonOrchardCompiler.swift`, part 1, per the contract and spec
  clarify Q2 (the single source of the draw order, not restated in code comments beyond a reference): `workBudget`,
  `maxRepairs`, `level(from:id:budget:)`, internal `build`, `draft` (steps 1 … 4 with the walk record per beam:
  emitter, cells, hues, final hue, fruit; rejections `blocked`, `loop`, `clash`, `sparse`), `generate` (step 5's
  target check `targetFails`/`invalidLevel` and `twin`), `traceLevel` (spec clarify Q3: first turnable prism
  outermost, directions 0 … 5, pinned at their target), `twin` (`CurriculumIdeas.firstTwin`, key
  `PhotonOrchardField.readout(traceLevel, setting).beams`; no trace level → the first turnable setting other than
  the target), `screen` (research D3), the start through `CurriculumDraw.start` (sizes 6, half widths 3, moves
  n′ … n′, 64 tries, distance Σ `RingTurns.distance(from:to:count: 6)`, solves = refused with `startSolved`;
  `noCandidate`), `accept` through `CurriculumAcceptance.accept` (summary of spec Q4, `largestBudget` 60, a thrown
  `PhotonSolverError` → `invalidLevel`, `replays` on the level rebudgeted to moves + slack with the flag kept),
  `candidate` with the reasons in spec clarify Q2's order, bands through `CurriculumBandAssembly.assemble`,
  `finalEntries` with ids `CurriculumText.levelID(prefix: "po", index:)`, world index / 10 + 1, tier = world, slot,
  attempt, palette and variety from `LevelVarietyPlanner.planCurriculum` (scope "r03-g17", bands 5, perBand 20; the
  contract's palettes and ranges), `compile` through `joinBands` (key `geometryKey`, position (band, index)),
  `compileBand`, `compileSlot` through `CurriculumBandFiller.fillOne`, `placed`, `varieties`. `///` docs and a file
  header as R03-G15-03's. Expected: T-008 passes. Check: `--name host-core-r3` (argv as T-008; `///` docs proven by
  `documented-decls`, T-031). Refs: FR-R03G1703-002, -004, -005, -009, -010, -012. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent A's draft installed unchanged, built first time (build exit=0); host-bootstrap exit=0 with 131 tests)
- [X] T-R03G1703-010 [P] [US1] (agent B) Write tests first in `PO/CoreTests/PhotonOrchardCurriculumTests.swift`,
  catalog part, working from the loaded resource (bands also compiled once per process): 100 entries, 20 per band,
  band = index / 20, ids `po-001` … `po-100`, world index / 10 + 1, tier = world (SC-R03G1703-001); every witness
  verifies with `PhotonOrchardReplay.verify`, and its `actions(for:in:)` (which already end with the commit action; no
  second commit is appended, analyze F24) applied to a `PhotonOrchardPlay` give `solved` with moveCount = turns.count ≤
  budget ≤ 60; palette and variety equal `planCurriculum` for the standard seed (FR-R03G1703-011). Fixture: the stored
  resource, standard seed. Check: `--name host-core-r3` (argv as T-008). Refs: FR-R03G1703-001, -005, -011,
  SC-R03G1703-001. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent B's draft installed unchanged, fixture names matched agent A's; built first time (build exit=0))
- [X] T-R03G1703-011 [US1] (agent B) Write `PO/Core/PhotonOrchardCurriculum.swift`, part 1: `PhotonIdea`,
  `PhotonRecipe`, `PhotonBandShape`, `PhotonCurriculumManifest` (constants `perBand` 20, `authoredPerBand` 2,
  `bandCount` 5, `maxNoteLength` 80, `maxIDLength` 64; `standard` with id "photon-orchard", seed
  0x0000_35b0_6521_2463, the spec's band table with names "first-beam", "tinted-glass", "hedgerow", "canopy",
  "full-orchard" and attempts 2,000, `standardAuthored`), the internal `keyID` "po-key", `keyBudget` 60,
  `standardSeed`, `standardIdeas`, `standardShapes`, `digestLine`, `world(of:)`, `moveBounds` 1 … 12, `slackBounds`
  0 … 10; `PhotonCurriculumEntry` (with `slot`, `attempt`, `repairs`), `PhotonCurriculumError` (reason code
  `r3-g17.curriculum`, `CurriculumFillFailure`, `CurriculumStoreFailure`), `PhotonOrchardCurriculum` init, `schema`
  1, `resourceName`. `///` docs. Expected: T-010 passes. Check: `--name host-core-r3` (argv as T-008; `///` docs
  by `documented-decls`, T-031). Refs: FR-R03G1703-001, -003, -011. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent B's draft installed unchanged, fixture names matched agent A's; built first time (build exit=0))
- [X] T-R03G1703-012 (lead) Probe: `PO/CoreTests/PhotonOrchardProbeTests.swift` runs the candidate step per standard
  shape until 20 acceptances or the shape's attempts and prints one `PROBE <band>` line (attempts, acceptances,
  rejections by reason, repair rounds, leaves after repair, move range and median, solver work and certificate
  sizes, trace-level builds, key images and key time, seconds); every draft that reaches the trace level is checked
  walk = trace (four equalities per beam, no decoy or leaf cell on any path, `physicalJudge` of the hidden target
  `.solved`); asserts only that every band accepts at least one candidate; `writeCurriculum` compiles the standard
  manifest and writes `PO/Core/Resources/PhotonOrchardCurriculum.json` when `VC_WRITE_CURRICULUM` is set ("1" names
  the module resource, as `InterferenceOrchardProbeTests.swift`), else does nothing. No wall-clock assertion. Seeds:
  the standard seed through the shared filler. Check: `--name probe -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter PhotonOrchardProbeTests`. Refs: FR-R03G1703-003, -004, SC-R03G1703-009. — Verified 2026-12-25: probe exit=0, every band accepts 20 candidates and walk = trace on every drafted level (73 drafts)

## Phase 5: User Story 2 — the same catalog everywhere (P1)

- [X] T-R03G1703-013 [P] [US2] (agent B) Write tests in `PO/CoreTests/PhotonOrchardCurriculumTests.swift`, resource
  part: the digest of `load()` equals a pinned constant; while the pin reads "RECORD" a non-failing path prints
  `PROBE curriculum-digest <value>` and passes (as InterferenceOrchardCurriculumTests.swift:794; not
  `OrchardFixtures.checkPin`); the model's authored digest lines (po-001 begins `db83e4f68c9cafe60196` and ends
  " 1 3"; po-082 ends " 7 3,2,5"); authored 1's "po-key" level (budget 60) fingerprint begins `090cc5f4917a1b90`;
  band indices 0 … 4 (one parameterized case each): the fresh `compileBand` encodes equal to the resource's entries;
  one fixed generated slot per band: `compileSlot` with the band's authored keys and the stored earlier slots'
  geometry keys and "po-key" fingerprints as the seen set equals the stored entry field by field after `placed`
  (except index, id, world, tier, palette, variety); `encoded()` → `decode` round trip byte-equal; compiling band
  index 0 twice gives equal bytes; band index 0 of a manifest with seed + 1 changes at least one of its 18 generated
  levels and keeps its 2 authored ones (SC-R03G1703-004, US2 scenario 2). Check: `--name host-core-r3` (argv as
  T-008). Refs: FR-R03G1703-002, -010, SC-R03G1703-004. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent B's draft installed unchanged, fixture names matched agent A's; built first time (build exit=0))
- [X] T-R03G1703-014 [US2] (agent B) Write `PO/Core/PhotonOrchardCurriculum.swift`, part 2: `digest` through
  `CurriculumText.catalogDigest` over id "photon-orchard" and lines `<fingerprint> <moveCount> <target.line>`;
  `encoded()` and `decode` through `CurriculumDocument` (schema 1, the entry keys of spec Q8, seed as 16 lowercase
  hex digits, `CanonicalJSON.encoder` plus one LF); `load()` from `Bundle.module` through
  `CurriculumText.resourceData` and `decodeCatalog`; every decode refusal of spec clarify Q4 in its order
  (`resource`, `schema(n)`, per entry checks 1 … 9 with the five Photon Orchard additions: level id other than
  `levelID(prefix: "po", index:)`, a turn row naming a pinned prism (`level.pinned`), a turnable prism no beam's
  `path` enters in `readout(level, target)`, a solution count other than 1, the `authored` flag and idea/note
  presence; `isBoard` as the instance method `PhotonOrchardPuzzle(level:).isBoard(_:)`), then the entry count 100,
  positions, bands, last `digest`. Expected: T-013 and T-022's decode cases pass. Check: `--name host-core-r3` (argv
  as T-008; `///` docs by `documented-decls`, T-031). Refs: FR-R03G1703-010. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent B's draft installed unchanged, fixture names matched agent A's; built first time (build exit=0))

## Phase 6: User Story 3 — each orchard unique, reachable, proven and fair (P1)

- [X] T-R03G1703-015 [P] [US3] (agent A) Write tests in `PO/CoreTests/PhotonOrchardCompilerTests.swift`, proof part:
  - Counterexample 1 (`cxSpare`): `solved` with 6 solutions, target [3, 3] two turns away (p1 −1 twice), work 43,
    certificate 36, contrast p1 +1 `unripe:0::0`; as a recipe with hidden target [3, 3, 2], `twin` gives [0, 3, 2]
    and `generate`/`candidate` refuse `twin` before any start; carried on, `screen` gives [0, 3, 2], `repair`
    returns nil and acceptance is `ambiguous`; with prism 1 also pinned, no trace level exists and the reason is
    `twin`.
  - Counterexample 2 (`cxStill`): 3 solutions, target +y two turns away (p0 −1 twice), work 7, certificate 6,
    contrast p0 +1 `unripe:0::0`; as a recipe with hidden target +y the twin test passes, `screen` gives +x, `repair`
    returns nil (every cell of the competitor's beam holds an object) and the candidate is `ambiguous` in every
    band index 0 … 4.
  - Counterexample 3 (`cxFlag`): solved, 1 solution, target −y, 3 turns p0 +1, work 7, certificate 6, contrast
    p0 +1 `unripe:1::1`, `contradictsFlag`; acceptance `unverified`; the same level without the flag accepted with
    moves 1 … 12 and slack 3 and `outOfBand` with band index 0's moves 1 … 2; `cxTight` (budget 2 below its 3
    moves) is `unverified` through `accept(cxTight, target: [4], moves: 1...12, slack: -1)` (rebudget 3 − 1 = 2;
    analyze F4).
  - `repair`'s nil paths: a competitor that is not a setting, no trace level, leaves already at `mostLeaves`, no free
    unentered cell (cx-still); on a seeded draft whose screen returns a competitor (if the 20 per band hold one), the
    appended leaf lies on the competitor's traced beam and the target's beams are unchanged.
  - Key: every key image of authored 8 (3 × 3 × 3, 48 symmetries × 24 hue maps) built as a level keeps 1 solution;
    `geometryKey` equal under a hue rotation, a hue reflection, a mirror, an axis swap and a relisting of objects of
    5 catalog-like recipes; a change of one cell, shift, pinned flag or target direction changes it.
  Check: `--name host-core-r3` (argv as T-008). Refs: FR-R03G1703-004, -005, -006, -007, SC-R03G1703-003, -007. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent A's draft installed unchanged, built first time (build exit=0); host-bootstrap exit=0 with 131 tests)
- [X] T-R03G1703-016 [US3] (agent A) Write `PO/Core/PhotonOrchardCompiler.swift`, part 2: `repair` (research D4: first
  cell, walking the competitor's beams by `trace` on the trace level in emitter and path order, holding no object and
  entered by no beam at the hidden target; cap `mostLeaves`), the internal `repaired(_:mostLeaves:)` through
  `CurriculumRepair.repaired` with `maxRepairs` and the internal `probe` (as InterferenceOrchardCompiler.swift's
  `repaired` and `probe`; analyze F17) (target check: built → `targetFails`, other refusal → `invalidLevel`; then
  `screen` → `settled` or `ambiguous(goal:solutions:)`), the competitor through `CurriculumDraw.competitor`,
  `geometryKey` (spec clarify Q5, research D5: `CanonicalJSON.leastFingerprint` over every (symmetry, s, r) image of
  {emitters, fruits, leaves, prisms, size} with rows sorted, cells through `image(of:in:)`, directions through
  `image(of:)`, shifts s · δ mod 12; unwrapped with `?? CanonicalJSON.fingerprint(image 0)`, no force unwrap), the seen
  check on geometry key and "po-key" fingerprint at budget 60, `checkAuthored` (twin, repaired with 0 rounds, the
  "po-key" level, acceptance with moves 1 … 12 and the recipe's slack, idea, seen; refusals `recipe(index:reason:)`),
  `recipe(of:)`, `seenKeys(of:)`. Expected: T-015, T-017 pass. Check: `--name host-core-r3` (argv as T-008). Refs:
  FR-R03G1703-007, -012. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent A's draft installed unchanged, built first time (build exit=0); host-bootstrap exit=0 with 131 tests)
- [X] T-R03G1703-017 [P] [US3] (agent B) Write tests in `PO/CoreTests/PhotonOrchardCurriculumTests.swift`, uniqueness
  part (one parameterized case per band): every level's solver result is `solved` with solution count 1, a certificate
  that `PhotonOrchardReplay.verifyCertificate` re-checks to 1, a contrast and moves in its band's range (authored: 1 …
  12); `PhotonSolverFixtures.brute(level)` (plain judgement over `OrchardFixtures.allSettings`) has `solutions ==
  [PhotonSolverFixtures.values(level, target)]` (analyze F23), the stored target, which `physicalJudge` alone solves
  among the same settings; `PuzzleValidator.certify` of a `PuzzleLevel<PhotonOrchardPuzzle>` with the stored turns,
  uniqueness `.goal` and `FairnessBudget(minLength: 1, maxLength: max(moveCount, 3 · turnable + 4), maxBranching: 2 ·
  turnable, nodeBudget: FairnessBudget.maxNodes)` is `.valid` with `solvedStates == 1`, `shortest == moveCount` and
  `explored == settingCount`; `screen` and `twin` are nil; the stored level's trace at its target ends every beam on a
  fruit holding its hue; 100 distinct "po-key" fingerprints and geometry keys; authored 8 and its hue-rotated,
  hue-reflected, x-mirrored (permutation (0, 1, 2), reversals (1, 0, 0)), x↔y-swapped (permutation (1, 0, 2), no
  reversal), relisted and all-five copies (as `lead-scripts/g1703/cx.py`; analyze F16): one `geometryKey`, 7 pairwise
  different "po-key" `fingerprint`s, 1 solution and 6 moves each, and each copy refused `.recipe(index:reason:
  "duplicate")` by `checkAuthored` with a seen set holding authored 8's keys (`seenKeys(of:)`) (SC-R03G1703-003). Check:
  `--name host-core-r3` (argv as T-008). Refs: FR-R03G1703-005, -006, -007, SC-R03G1703-002, -003. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent B's draft installed unchanged, fixture names matched agent A's; built first time (build exit=0))

## Phase 7: User Story 4 — an authored teaching sequence (P2)

- [X] T-R03G1703-018 [P] [US4] (agent B) Write tests in `PO/CoreTests/PhotonOrchardCurriculumTests.swift`, teaching
  part: the first 2 entries of each band are the authored recipes in order with their ideas (`aim`, `wrap`, `tint`,
  `pinned`, `pair`, `leaf`, `lift`, `bruise`, `trio`, `grove`) and the spec's notes verbatim; each authored entry's
  moves (1, 2, 3, 3, 5, 5, 5, 6, 7, 7), budgets (5, 6, 7, 7, 8, 8, 8, 9, 9, 9), contrast (p0 +1 `unripe:0::0` except
  authored 8 p1 +1 `unripe:0:1:` and authored 9 p1 +1 `unripe:0::0`), work (7 ×4, 13 ×3, 19 ×3) and certificate
  size (6 ×4, 11 ×3, 16 ×3) equal the spec; for every level each idea it uses was introduced at or before its band
  (SC-R03G1703-005); within each band the generated moves never decrease and the medians of the 18 generated levels
  rise strictly from band index 0 to 4 (SC-R03G1703-006). Check: `--name host-core-r3` (argv as T-008). Refs:
  FR-R03G1703-008, SC-R03G1703-005, -006. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent B's draft installed unchanged, fixture names matched agent A's; built first time (build exit=0))
- [X] T-R03G1703-019 [P] [US4] (agent B) Write `PO/Core/PhotonOrchardCurriculum+Authored.swift`: the internal static
  `PhotonCurriculumManifest.standardAuthored` with the 10 recipes of the spec table in order (size; emitters as cell,
  direction raw value, hue; prisms as cell, shift, target direction, pinned list; fruits; leaves; target and start
  as `PhotonSetting`; slack = budget − moves: 4, 4, 4, 4, 3, 3, 3, 3, 2, 2), ideas in table order and the spec's 10
  notes verbatim (each at most 80 characters); explicit types and plain initializer calls (no nested-closure
  literals). `///` docs. Expected: T-018 passes and `checkAuthored` accepts all 10 with 0 repair rounds. Check:
  `--name host-core-r3` (argv as T-008). Refs: FR-R03G1703-008. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent B's draft installed unchanged, fixture names matched agent A's; built first time (build exit=0))
- [X] T-R03G1703-020 [P] [US4] (agent A) Write tests in `PO/CoreTests/PhotonOrchardCompilerTests.swift`, ideas
  part: one fixed level per idea gives exactly the ideas of spec §Ideas, the expected sets written out in the test
  (`wrap` replayed from the level's start: authored 2; `tint` read at `witness.target`; `lift` only for a beam whose
  cells change z: authored 7; `bruise` read from the contrast judgement: authored 8's `unripe:0:1:`; `trio` at 3
  turnable prisms; `grove` at 3 emitters: authored 10); authored 8 (`bruise`) checked as band index 1's first
  authored recipe is refused `.recipe(index: 2, reason: "untaught")` by `checkAuthored`. Check: `--name host-core-r3`
  (argv as T-008). Refs: FR-R03G1703-008. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent A's draft installed unchanged, built first time (build exit=0); host-bootstrap exit=0 with 131 tests)
- [X] T-R03G1703-021 [US4] (agent A) Write `PO/Core/PhotonOrchardCompiler.swift`, part 3: `ideas(_:witness:)` per spec
  §Ideas and the contract; the `untaught` gate through `CurriculumIdeas.isTaught` with the introduction band indices
  0, 0, 1, 1, 2, 2, 3, 3, 4, 4. Expected: T-020 passes. Check: `--name host-core-r3` (argv as T-008). Refs:
  FR-R03G1703-008. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent A's draft installed unchanged, built first time (build exit=0); host-bootstrap exit=0 with 131 tests)

## Phase 8: User Story 5 — refusals and reports (P2)

- [X] T-R03G1703-022 [P] [US5] (agent B) Write tests in `PO/CoreTests/PhotonOrchardCurriculumTests.swift`, refusal part,
  each with reason code `r3-g17.curriculum` and the first bad value: manifest `id` not a slug, 4 shapes (`shapes`), 9
  recipes (`authored`), one shape per field (`name`, `sizes`, `emitters`, `bends`, `decoys`, `foliage`, `turnable`,
  `mostLeaves`, `moves`, `slack`, `attempts`), and the recipe reasons with the contract's inputs: authored 1 with start
  [3] → "start"; a leaf on a fruit's cell → "r3-g17.cells"; the cx-still recipe with start +x and target +y →
  "r3-g17.startSolved"; authored 3 with a 3-entry target and with target [3, 0, 0, 5] → "target"; authored 3 with start
  [1, 1, 0, 5] → "pinned"; authored 1 with slack 11 → "slack"; idea nil → "idea"; a note of 81 characters → "note". The
  manifest whose authored index 0 is the cx-spare recipe compiles to `recipe(index: 0, reason: "twin")` before any
  solve; `compile` of the small manifest with the exhausted shape at band index 0 (`PhotonCompilerFixtures`, research
  D9) throws and returns no partial catalog (only this; the `compileBand` counts are agent A's T-024 case; analyze F10);
  decode refusals: schema 2 (`schema(2)`), a changed digest (`digest`), an unknown idea, a turn row naming a pinned
  prism, direction 2, 99 entries, an entry out of position, a band other than index / 20, an `authored` flag out of
  place, a note on a generated entry, a level id other than po-NNN, a turnable prism off every beam, a solution count 2,
  the cx-tight level stored at budget 2, a flagged level, a world other than index / 10 + 1 (each a tampered copy with
  its digest recomputed, `resource`; each copy differs from the stored bytes only in the intended field and the digest,
  and its untampered sibling, rebuilt by the same path without the edit, decodes; analyze F8); seeds 0 and `UInt64.max`
  compile band index 0. Check: `--name host-core-r3` (argv as T-008). Refs: FR-R03G1703-003, -009, -012,
  SC-R03G1703-007. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent B's draft installed unchanged, fixture names matched agent A's; built first time (build exit=0))
- [X] T-R03G1703-023 [US5] (agent B) Write `PO/Core/PhotonOrchardCurriculum.swift`, part 3: the manifest
  initializer's checks in the contract's order through `CurriculumManifestCheck.validate` (`shapeProblem` with the
  11 single-field tests, `recipeProblem` with start, level, target, pinned, slack, idea, note). Expected: T-022's
  manifest cases pass. Check: `--name host-core-r3` (argv as T-008). Refs: FR-R03G1703-003, -012. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent B's draft installed unchanged, fixture names matched agent A's; built first time (build exit=0))
- [X] T-R03G1703-024 [P] [US5] (agent A) Write tests in `PO/CoreTests/PhotonOrchardCompilerTests.swift`, report
  part: the rejection counts of a small-manifest band sum to the generated entries' `attempt` values; every key is
  one of the named reasons of spec clarify Q2; the exhausted small band (Fixtures)
  `compileBand` throws `.exhausted(band: 0, level: 2, rejections:)` with counts summing to 5 and keys within
  {`blocked`, `sparse`} (this `compileBand` case on the small manifest is the counts' only test; analyze F10); the
  cross-band duplicate (research D9): an x-mirrored, hue-rotated (r = 5) copy of
  authored index 2 with idea `trio` and its own note replaces authored index 8 in the small manifest; its
  `geometryKey` equals the source's, its "po-key" fingerprint differs, it passes `checkAuthored` in band index 4
  with 3 moves, and `compile` throws `.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])` from `joinBands`
  (mirroring InterferenceOrchardCompilerTests.swift's cross-band case). Check: `--name host-core-r3` (argv as
  T-008). Refs: FR-R03G1703-007, -009, SC-R03G1703-007. — Verified 2026-12-25: host-core-r3 exit=0 (159 PhotonOrchardCoreTests in 10 suites after the pin; agent A's draft installed unchanged, built first time (build exit=0); host-bootstrap exit=0 with 131 tests)

## Phase 9: Integration — install, probe, tuning, resource and pin

- [X] T-R03G1703-025 (lead) Install the drafts of agents A and B beside the probe test; scan them for e-mail- or
  UUID-shaped literals, absolute paths and denylisted names; build; fix compile errors in place (recorded in the task
  line). Read `git status --short Packages/ExperiencesRound03` first: other gates' uncommitted sources there are
  compiled too, and must build before any cited run (analyze F3). Expected: exit 0. Check: `--name build -- timeout
  540 swift build --package-path Packages/ExperiencesRound03 --build-tests`. Refs: FR-R03G1703-012. — Verified 2026-12-25: drafts scanned (no e-mail, UUID or absolute-path literal); build exit=0 with no compile fix and no Photon Orchard warning
- [X] T-R03G1703-026 (lead) Run the probe (T-012); record the per-band figures in research §Tuning, and read the
  generated move medians of band indices 0 and 1 from its `PROBE` lines before `resource-write` (SC-R03G1703-006 tie
  risk: model medians 1.5 and 2.5; analyze F7). Expected: every band accepts candidates; walk = trace on every draft;
  median 0 < median 1. Check: `--name probe -- timeout 540 swift test --package-path Packages/ExperiencesRound03
  --filter PhotonOrchardProbeTests`. Refs: FR-R03G1703-003, SC-R03G1703-009. — Verified 2026-12-25: probe exit=0; figures in research §Tuning; medians 1.0 < 3.0 for band indices 0 and 1, rising to 7.0
- [X] T-R03G1703-027 (lead) Tuning: where a band is exhausted, a test case nears 30 s or the medians do not rise, narrow
  the shape or change the attempt limit (never widen a range), update the spec band table and §Tuning, rerun as
  `probe-r2`. Pre-decided (analyze F7): if band index 0's generated median is not below band index 1's, band index 0 is
  narrowed to moves 1 … 1, nothing else. Expected: no change needed, or each change recorded with its figure. Check:
  `--name probe-r2` (only after a change; argv as T-026). Refs: FR-R03G1703-001, -003, SC-R03G1703-006. — Verified 2026-12-25: no change needed (bands fill in 20 to 33 attempts, medians rise, longest suite 14.3 s); probe-r2 not run
- [X] T-R03G1703-028 (lead) Diagnostic, never sealing: with the bootstrap `{}` resource, every Photon Orchard test but
  the suite that reads the resource passes (after the probe, unlike the plan's order; harmless, since the probe neither
  reads nor writes the resource without `VC_WRITE_CURRICULUM`; analyze F26). Check: `--name host-bootstrap -- timeout
  540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests --skip
  PhotonOrchardCurriculumTests`. Refs: FR-R03G1703-012. — Verified 2026-12-25: host-bootstrap exit=0, 131 tests in 9 suites with the {} resource and the curriculum suite skipped
- [X] T-R03G1703-029 (lead) Generate the resource, then two host runs with the "RECORD" pin; both print the same `PROBE
  curriculum-digest <value>` line (compared from the two logs) and exit 0 (a failed run keeps its record and the next
  run takes the next free `-rN`; the pair is the first two exit-0 runs with equal digests; analyze F6); record the byte
  count (under 1 MB) and the compile seconds in §Tuning. Check: `--name resource-write -- env VC_WRITE_CURRICULUM=1
  timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter PhotonOrchardProbeTests/writeCurriculum`;
  `--name host-core -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  PhotonOrchardCoreTests`; `--name host-core-r2` (same argv). Refs: FR-R03G1703-002, -010, SC-R03G1703-004. — Verified 2026-12-25: resource-write exit=0 (3.81 s, 100 entries, 74,117 bytes); host-core and host-core-r2 exit=0 both printing digest 135b76fe…
- [X] T-R03G1703-030 (lead) Pin the agreed digest in `PhotonOrchardCurriculumTests.swift` (replacing "RECORD"); run
  `host-core-r3` (the next free `-rN` if earlier runs failed); tick T-006 … T-030 on the first exit-0 run after the pin
  (each tick read against `exit=0`; analyze F6); run T-031 and T-033 on the working tree (analyze F13); then commit 2
  (`Package.swift` own hunk only, analyze F3): the resource, `Package.swift`, the three source files, the three test
  files of the agents, the probe test, research §Tuning, spec table changes (if any) and tasks.md, with explicit paths;
  push with the next batch. Check: `--name host-core-r3 -- timeout 540 swift test --package-path
  Packages/ExperiencesRound03 --filter PhotonOrchardCoreTests`. Refs: FR-R03G1703-010, SC-R03G1703-004. — Verified 2026-12-25: pinned 135b76fe8991144d9f1a79bb2c0c9ba6922f19849fca347c530d4ab92cfa92e6; host-core-r3 exit=0, 159 tests

## Phase 10: Checks (T-031 and T-033 on the working tree before commit 2; T-032 after)

- [X] T-R03G1703-031 (lead) Documentation of every public declaration of the game files (the `///` part of T-009,
  T-011, T-014, T-016, T-019, T-021, T-023), run on the working tree before commit 2 (analyze F13). `///` is proven
  by `documented-decls` (analyze F2): `check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard`
  scans every `.swift` file under that directory (`Core` and `CoreTests`: the `Experiences*` skip tests only the
  first path part under the scan root, and `SKIP` names `Tests` exactly), prints `UNDOCUMENTED <path>:<line>:
  <declaration>` for each public declaration without a `///` (or `*/`) line above it, and with `--update` writes the
  surface to the git-ignored `.build/r03g1703-po-api.txt` (`.gitignore:43`) instead of comparing a baseline, exiting
  1 when any declaration is undocumented, else 0 (the baseline path must stay repo-relative: an absolute path
  outside the root raises after the write). `documented-api` stays the name check (public names used are named in
  a package README or feature contract). Check: `--name documented-decls -- python3 scripts/check_public_api.py
  --packages Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1703-po-api.txt --update`; `--name
  documented-api -- python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/PhotonOrchard/Core`.
  Refs: FR-R03G1703-012. — Verified 2026-12-25: documented-decls exit=0 (226 public declarations of PhotonOrchard, 0 UNDOCUMENTED); documented-api exit=0
- [X] T-R03G1703-032 (lead) Every earlier curriculum digest unchanged by the new resources entry and files. Check:
  `--name round03-curricula -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
  CurriculumTests`. Refs: FR-R03G1703-012, SC-R03G1703-008. — Verified 2026-12-25: round03-curricula exit=0 (every curriculum suite, each digest pin unchanged)
- [X] T-R03G1703-033 (lead) No new expression over 100 ms of type checking in a new file (CI type-check rule), run on
  the working tree before commit 2 (analyze F13). Check: `--name type-check-scan -- timeout 540 swift build
  --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc
  -warn-long-expression-type-checking=100` (`.build-typecheck/` is never committed). Refs: SC-R03G1703-008. — Verified 2026-12-25: type-check-scan exit=0, no expression over 100 ms

## Phase 11: Platforms

- [X] T-R03G1703-034 Run the Photon Orchard package tests on both runtimes in parallel; the loaded digest equals the
  pin on both. Check: `--name core-27 -- python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03
  --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing PhotonOrchardCoreTests
  --result-name r03g1703-core-27`; `--name core-26` (`sim-26.5`, `r03g1703-core-26`). Refs: SC-R03G1703-004, -008. — Verified 2026-12-25: core-27 and core-26 exit=0, PhotonOrchardCoreTests 159 tests in 10 suites each; the loaded resource's digest equals the pin
- [X] T-R03G1703-035 Run the lift's tests on both runtimes in parallel (plan keeps them; precedent R03-G14-03).
  Check: `--name vc-27 -- python3 scripts/xcodebuild_package.py --package Packages/VisualCore --scheme
  VisualCore-Package --destination sim-27.2 --action test --only-testing VisualCoreMathTests/LatticeSymmetryTests
  --result-name r03g1703-vc-27`; `--name vc-26` (`sim-26.5`, `r03g1703-vc-26`). The pair stays parallel; before the
  tick, confirm a non-zero `LatticeSymmetryTests` count in each run's xcresult or log (a filter that matched no test
  also exits 0; analyze F15). Refs: FR-R03G1703-013, SC-R03G1703-008. — Verified 2026-12-25: vc-27 and vc-26 exit=0, each log shows 13 LatticeSymmetryTests tests in 1 suite (non-zero count, analyze F15)

## Phase 12: CI

- [X] T-R03G1703-036 (lead) Group-c mirror with the new suites; each new suite at most 60 s ("Suite … passed after") and
  no case at 30 s. The filter is copied verbatim from `.github/workflows/ci.yml` (`round03-host-tests`, group c) at run
  time; today it names 15 games, `ColorVaults` and `PhotonOrchard` among them (plan table). Rerun `ci-mirror-c` first,
  before judging; a group-d move is plausible (analyze F27). `ci.yml` own hunk only (analyze F3). Check: `--name
  ci-mirror-c -- timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter '<group c filter>'`. If it
  exceeds 459 s or a case reaches 30 s, the lead removes `PhotonOrchard` from group c's filter and appends it to group
  d's with a dated `ci.yml` comment naming the seconds (a concurrent Color Vaults move is a separate commit), then
  records `--name ci-mirror-d` (group d's new filter) and `--name ci-mirror-c-r2` (group c's new filter), each exit 0
  under `timeout 540`. Refs: SC-R03G1703-008. — Verified 2026-12-25: ci-mirror-c exit=0 in 314.1 s with the filter read from ci.yml (Polar Waveglass already in group d); PhotonOrchardCompilerTests 13.9 s and PhotonOrchardCurriculumTests 5.6 s, under 60 s, no case near 30 s; no move
- [X] T-R03G1703-037 (lead) After pushing commit 1 and commit 2, read their `ci` runs with `gh run list` (`gh run
  watch` only for a run already `in_progress`, never a queued one; never wait for CI); record each outcome and the
  group duration in research §Tuning; fix any failure before the close. Check: none (CI run ids in §Tuning). Refs:
  SC-R03G1703-008. — Verified 2026-12-25: ci run 51852624401 (752f488a5) green except two runner-capacity cancels; ci run 51863462747 on f29d1526c success in all 11 jobs, group c 28 min 16 s; recorded in research §Tuning

## Phase 13: Reference regression and script tests

- [X] T-R03G1703-038 Run the seven-step reference regression for the VisualCore change in two chunks. Check: `--name
  reference-1 -- python3 scripts/release_check.py --only reference-engine-xcframework
  reference-build-projectm-ios-sim reference-clean`; `--name reference-2 -- python3 scripts/release_check.py --only
  reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27
  projectm-reference-ios26`. Refs: SC-R03G1703-008. — Verified 2026-12-25: reference-1 and reference-2 exit=0
- [X] T-R03G1703-039 Run the script tests alone in three parts (no other run-check, tick or agent write meanwhile).
  Check: `--name script-tests-a -- python3 scripts/test_scripts.py -k '__main__.[A-L]*'`; `--name script-tests-b --
  python3 scripts/test_scripts.py -k '__main__.[M-Z]*'`; `--name script-tests-c -- python3 scripts/test_scripts.py
  -k 'tool_tests_*'`. Refs: SC-R03G1703-008. — Verified 2026-12-25: script-tests-a, -b, -c exit=0 (run alone)

## Phase 14: Documents

- [X] T-R03G1703-040 (lead) `docs/automatedtesting.md` (the Photon Orchard curriculum entry, the `LatticeSymmetry`
  oracle and the lessons), `README.md` R03-G17 row, `Packages/` row and its date, research §Tuning complete; both shared
  files staged by own hunks only (analyze F3; at analyze time `README.md` held an uncommitted foreign change). Check:
  `--name docs -- python3 scripts/validate_docs.py`. Refs: SC-R03G1703-008. — Verified 2026-12-25: docs/automatedtesting.md Photon Orchard and LatticeSymmetry entries with lessons; README R03-G17 row (own hunk staged alone); the Packages section lists modules only, VisualCoreMath already named, date 2026-12-25; research §Tuning complete; docs exit=0
- [X] T-R03G1703-041 (lead) Reconcile the text with the installed code: contract (every public declaration, the 7
  baseline lines), data model, plan file table and research §Tuning match the sources; amendments recorded in this
  file. Check: `--name documented-decls-r2` and `--name documented-api-r2` (argvs as T-031's `documented-decls` and
  `documented-api`, only after a source change; analyze F2). Refs: FR-R03G1703-012. — Verified 2026-12-25: contract names all 80 public declarations of the compiler and curriculum files; plan file table names every installed file and the resource; research §Tuning matches the probe; no source change after documented-decls/documented-api, so the -r2 checks are not due

## Phase 15: Close

- [X] T-R03G1703-042 Run `/speckit-converge` and `/speckit-implement` (each through its skill) until nothing is
  appended; every appended task is ticked only on an exit-0 run. Check: the checks the appended tasks name. — Verified 2026-12-25: converge round 1 appended Phase 16, implement round 2 ticked it on exit-0 runs, converge round 2 appended nothing
- [X] T-R03G1703-043 (lead) The catalog check last, then `seal --gate R03-G17-03` (never with a "RECORD" pin) and
  `record --gate R03-G17-03 --result pass`, README totals. Check: `--name catalog -- python3
  scripts/build_catalog.py --check`. Refs: SC-R03G1703-008. — Verified 2026-12-25: catalog exit 0 last; sealed (36 passing, no RECORD pin); recorded pass

## Analyze amendments (2026-12-25)

- F1 (HIGH): `Package.swift` changed after 582b8f44c (a00a91376 added Color Vaults' `resources` hunk, its only change
  since), so T-001's single argv would fail; T-001 is split into `baseline` (`PhotonOrchard/`, `VisualCoreMath`,
  `VisualCoreSimulation` against 582b8f44c) and `baseline-package` (`Package.swift` against a00a91376). Changed:
  T-001; plan table (`baseline`, `baseline-package`) and Order.
- F2 (HIGH): `check_documented_api.py` checks that public names used are named in a package README or feature
  contract, not `///`. The lift's `///` is proven by `api` (`check_public_api.py` prints `UNDOCUMENTED` and exits 1);
  the game files' `///` by the new check `documented-decls` = `python3 scripts/check_public_api.py --packages
  Packages/ExperiencesRound03/PhotonOrchard --baseline .build/r03g1703-po-api.txt --update` (scans `Core` and
  `CoreTests`, writes the git-ignored surface file instead of comparing, exits 1 on any undocumented declaration);
  `documented-api` stays the name check. Changed: T-004, T-005, T-009, T-011, T-014 ("docs by T-031" wording),
  T-031, T-041 (`documented-decls-r2`); plan table; contract header.
- F3 (HIGH): shared files (`Package.swift`, `README.md`, `ci.yml`, `docs/automatedtesting.md`, the API baseline) are
  staged by own hunks only after reading `git diff -- <file>` (`git diff -U0` cut + `git apply --cached
  --unidiff-zero`); other gates' uncommitted round-three sources are compiled into host runs, so `build` must pass
  first. Changed: Commits bullet ("Shared files"), T-005, T-007, T-025, T-030, T-036, T-040.
- F4: T-015's cx-tight case is `unverified` through `accept(cxTight, target: [4], moves: 1...12, slack: -1)`.
  Changed: T-015.
- F5: T-007 ticks on `host-core-r3` only; `core-27`/`core-26` are T-034's evidence. Changed: T-007.
- F6: pin rule: the RECORD pair is the first two exit-0 runs with equal printed digests; a failed run keeps its
  record and the next run takes the next free `-rN`; the T-030 ticks cite the first exit-0 run after the pin.
  Changed: Fixtures bullet, T-029, T-030; plan table (`host-core` row).
- F7: SC-R03G1703-006 tie risk (model medians 1.5 and 2.5 for band indices 0 and 1): T-026 reads both medians from
  the probe before `resource-write`; T-027's pre-decided narrowing is band index 0 moves 1 … 1. Changed: T-026,
  T-027; stale assumptions.
- F8: each decode-refusal copy differs from the stored bytes only in the intended field (and the recomputed digest),
  and its untampered sibling decodes. Changed: T-022.
- F9: agent A owns `enum PhotonCompilerFixtures` in `PhotonOrchardCompilerTests.swift` (small manifest, exhausted
  shape, cx recipe forms); B references it. Changed: Ownership (agent interface), Fixtures bullet; plan agents
  paragraph.
- F10: the exhausted band's `compileBand` counts are A's T-024 case on the small manifest; B's T-022 case only shows
  "no partial catalog" through `compile` on the small manifest (research D9). Changed: T-022, T-024.
- F11: plan table gains `build`, `probe-r2`, `documented-api-r2`, `documented-decls` (with `-r2`) and
  `baseline-package` (and `host-math`, F12). Changed: plan table, Order (`build`).
- F12 [accept plan]: `host-vc` is the whole package (tick evidence); an optional filtered `host-math` may run first.
  Changed: T-002, T-004; plan table.
- F13 [accept plan]: `documented-decls`, `documented-api` and `type-check-scan` run on the working tree before
  commit 2. Changed: T-030, T-031, T-033, Phase 10 title, Dependencies; plan Order.
- F14: T-001 keeps 582b8f44c; noted as equivalent to the plan's 6df995f81 for these paths. Changed: T-001; plan table.
- F15: `vc-27`/`vc-26` stay parallel; the tick confirms a non-zero `LatticeSymmetryTests` count in each xcresult or
  log. Changed: T-035.
- F16: the copies are named: x mirror (permutation (0, 1, 2), reversals (1, 0, 0)) and x↔y swap (permutation
  (1, 0, 2)), as `lead-scripts/g1703/cx.py` lines 88-89; stale assumption that every copy stays taught at band
  index 3 (R03-G16-03 lesson I1: the idea gate precedes the duplicate check). Changed: T-017; stale assumptions.
- F17: the contract names the internal `repaired(_:mostLeaves:)` and `probe`, as InterferenceOrchardCompiler.swift
  (`repaired` line 552, `probe` line 579). Changed: contract internal list, T-016, agent interface.
- F18: plan's helper list (`walk`) aligned on the contract's list. Changed: plan agents paragraph.
- F19: Interference Orchard's `resources` line is `Package.swift` line 209 (plan said 208). Changed: plan Package
  dependency graph paragraph, T-007.
- F20: `clarify_probe`/`clarify_walk` figures are labelled model output with no file kept. Changed: research header,
  spec clarify sources paragraph.
- F21: an agent's ownership ends at installation; the lead may narrow `standardShapes` at T-027. Changed: Ownership.
- F22: accepted deviation, no change: one curriculum commit, batched pushes and parallel simulator pairs follow the
  owner rules (CLAUDE.md rule 7, 11).
- F23: the brute-force comparison is `brute(level).solutions == [PhotonSolverFixtures.values(level, target)]`
  (PhotonOrchardSolverTests.swift:288). Changed: T-017.
- F24: `actions(for:in:)` already ends with `.commit` (PhotonOrchardReplay.swift:64); no second commit is appended.
  Changed: T-010.
- F25: T-008's `compileSlot` comparison uses T-013's seen set. Changed: T-008.
- F26: the probe (T-026) before `host-bootstrap` (T-028) is harmless (no resource read or write without
  `VC_WRITE_CURRICULUM`); noted. Changed: T-028.
- F27: `ci-mirror-c` is rerun first; a group-d move is plausible. Changed: T-036.

### Stale assumptions to verify before execution

- The plan read the sources at 6df995f81 (unchanged through 794b16b35). Checked 2026-12-25 at analyze (HEAD
  14e10f773): `git diff --stat 582b8f44c` over `PhotonOrchard/`, `VisualCoreMath` and `VisualCoreSimulation` is
  empty, and `Package.swift` differs from 582b8f44c only by a00a91376's Color Vaults hunk (empty against a00a91376).
- Line references checked at tasks time: `PhotonSolverFixtures.brute` (PhotonOrchardSolverTests.swift:367),
  `OrchardFixtures.plainJudge` (PhotonOrchardTestFixtures.swift:317), `allSettings` (line 374), `checkPin` (line 49),
  the RECORD print (InterferenceOrchardCurriculumTests.swift:794), `PhotonOrchardCore` in `Package.swift` (line 184).
  Added at analyze: `PhotonSolverFixtures.values` (PhotonOrchardSolverTests.swift:288), `actions(for:in:)` appends
  `.commit` (PhotonOrchardReplay.swift:64), `InterferenceOrchardCore` resources (`Package.swift` line 209),
  Interference Orchard's `repaired` and `probe` (InterferenceOrchardCompiler.swift:552, 579).
- Verified 2026-12-25: `check_public_api.py --packages Packages/ExperiencesRound03/PhotonOrchard` reports 154 public
  declarations and 0 undocumented today; `.build/` is git-ignored (`.gitignore:43`); a baseline path outside the
  repository raises after writing, so the argv keeps the relative `.build/` path.
- Shared files may carry other gates' uncommitted changes (at analyze time `README.md` was modified in the working
  tree); read `git diff -- <file>` before each stage.
- The 382.0 s group-c figure is from R03-G18-02; Color Vaults' curriculum (R03-G16-03) and later gates may have
  added group-c tests or moved a game: rerun `ci-mirror-c` before judging the move, and reread group c's filter.
- The five small shapes fill within 300 attempts each, and band index 1 (5 × 3 × 1, one emitter, decoys 0 … 1) is
  not short of keys; if one does not fill, change only the test manifest and keep the (size, emitter count) classes
  disjoint.
- The x-mirrored, hue-rotated copy of authored index 2 keeps 1 solution and 3 moves, passes `checkAuthored` in band
  index 4, and `joinBands` reports `.exhausted(band: 4, level: 80, rejections: ["duplicate": 1])`.
- The key's 1,152 images per 3 × 3 × 3 level fit the 30 s case limit when every catalog level is keyed in one case;
  if not, images are fingerprinted one at a time (research D5) before any split.
- `certify` with `maxLength` max(moveCount, 3 · turnable + 4) explores exactly `settingCount` states within the
  30 s case limit on all 100 levels.
- Authored 8's six copies each have 6 moves (spec model); an axis swap on the ring of 6 may change move counts of
  other levels, which the tests never compare. Every copy keeps the ideas of band index 3 (`lift`, `bruise`) so the
  idea gate passes and the refusal is `duplicate`; if a copy is refused `untaught` (as R03-G16-03 I1), the test
  asserts the held geometry key for it instead and the spec SC-R03G1703-003 wording follows (F16).
- The Swift probe's generated medians keep band index 0 below band index 1 (model 1.5 and 2.5); if not, T-027's
  pre-decided narrowing (band index 0 moves 1 … 1) applies (F7).
- `tick_task` commits the whole tree: T-006 … T-030 are ticked with explicit paths inside commit 2 (as 8e5e58387
  carried tasks.md); `git status` is read before every tick.

## Dependencies

- T-001 → every agent brief. Agent C: T-002 → T-003 → T-004 → T-005 (commit 1) → T-006, T-007 → every A/B install.
- Agent A: T-008 → T-009; T-015 → T-016; T-020 → T-021; T-024. Agent B: T-010 → T-011; T-013 → T-014; T-017;
  T-018 → T-019; T-022 → T-023. A and B start after T-001 against the contract (C's API is fixed there).
- T-009, T-011, T-012, T-014, T-016, T-019, T-021, T-023 → T-025 → T-026 → T-027 → T-028 → T-029 → T-030 (pin, ticks)
  → T-031, T-033 (working tree) → commit 2 → T-032, T-034 … T-041 → T-042 → T-043.
- Script tests run alone; the catalog check is the last command before seal.

## Parallel execution

- Agents A, B and C draft at the same time (disjoint files; up to three agents, one writer per file); the lead
  writes the probe test once commit 1 is in.
- `core-27`/`core-26` and `vc-27`/`vc-26` run as parallel pairs; `round03-curricula`, `type-check-scan` and
  `ci-mirror-c` one at a time; the reference chunks and the script tests alone.
- The next gate's Spec Kit steps may start while the platform and reference runs of this gate run.

## Implementation strategy

MVP: the lift (commit 1), then US1 (a compiled catalog of 100 orchards whose witnesses replay) once T-009, T-011
and T-019 pass `host-core`; US3's proofs ride on the same compile; then the stored resource and pin (US2), teaching
and refusals (US4, US5) in commit 2, platforms, CI, reference, documents and the close.

## Requirement map

| Requirement | Tasks |
|---|---|
| FR-R03G1703-001 | 008, 010, 011, 027 |
| FR-R03G1703-002 | 008, 009, 013, 029 |
| FR-R03G1703-003 | 011, 012, 022, 023, 026, 027 |
| FR-R03G1703-004 | 008, 009, 012, 015 |
| FR-R03G1703-005 | 008, 009, 010, 015, 017 |
| FR-R03G1703-006 | 015, 017 |
| FR-R03G1703-007 | 015, 016, 017, 024 |
| FR-R03G1703-008 | 018, 019, 020, 021 |
| FR-R03G1703-009 | 009, 022, 024 |
| FR-R03G1703-010 | 006, 007, 009, 013, 014, 029, 030 |
| FR-R03G1703-011 | 010, 011 |
| FR-R03G1703-012 | 001, 009, 016, 022, 023, 025, 028, 031, 032, 041 |
| FR-R03G1703-013 | 002, 003, 004, 005, 035 |
| SC-R03G1703-001 | 010 |
| SC-R03G1703-002 | 017 |
| SC-R03G1703-003 | 015, 017 |
| SC-R03G1703-004 | 007, 013, 029, 030, 034 |
| SC-R03G1703-005 | 018 |
| SC-R03G1703-006 | 018, 027 |
| SC-R03G1703-007 | 015, 022, 024 |
| SC-R03G1703-008 | 001, 005, 032, 033, 034, 035, 036, 037, 038, 039, 040, 043 |
| SC-R03G1703-009 | 002, 004, 008, 012, 026 |

## Phase 16: Convergence

- [X] T-R03G1703-044 Make the probe print what T-R03G1703-012 promised: add trace-level build counts, key-image count
  and key time to the `PROBE <band>` line of `PhotonOrchardProbeTests.swift`, and walk-check the candidate step's own
  drafts (not a separately seeded sample); rerun as `--name probe-r3` and record the key figures in research §Tuning.
  Per T-R03G1703-012, quickstart, research "the probe measures the Swift key images" (partial) — Verified 2026-12-25: probe-r3 exit=0; each band line prints trace drafts, trace builds, keys, key images and key seconds; walk = trace checked on the candidate step's own 20 drafts per band; research §Tuning table added
- [X] T-R03G1703-045 Reach `noCandidate` in a test (`started(_:moves:random:)` returning nil for a move range beyond the
  recipe's ring distances, so `candidate` refuses `noCandidate`) and record the stored catalog's rejection totals
  (ambiguous 1, blocked 14, clash 16, duplicate 3, noCandidate 4, sparse 16) in research §Tuning beside the probe's.
  Per spec edge cases (`noCandidate` … its Swift count goes to research §Tuning) (missing) — Verified 2026-12-25: noCandidateIsReachedBeyondTheRingDistances prints ["noCandidate": 40] of 40 repaired draws (host-core-r4 exit=0); stored catalog rejection totals recorded in research §Tuning
- [X] T-R03G1703-046 Add one tampered stored copy per unasserted decoder check of `PhotonOrchardCurriculum.swift`
  (moveCount ≠ row count, target not a board, contrast reason not the field's judgement, slot outside 0 ..< 20,
  negative attempt, negative repairs, tier ≠ world, an idea on a generated entry), each refused `.resource` with the
  sibling and digest discipline of analyze F8, and update the tamper count. Per FR-R03G1703-010, contract decoder
  refusals (partial) — Verified 2026-12-25: 8 new tampered copies (move count, target board, contrast reason, slot 20, negative attempt, negative repairs, tier, idea on generated), each refused with its sibling decoding; tamperCount 22; host-core-r4 exit=0
- [X] T-R03G1703-047 Assert "idea gate before duplicate": `checkAuthored` on a recipe that is both untaught in its
  band and already seen is refused `untaught`, not `duplicate`. Per plan (acceptance order), amendment F16 (missing) — Verified 2026-12-25: theIdeaGateRunsBeforeTheDuplicateCheck: authored[7] with po-062's keys seen is untaught in band index 1 and duplicate in band index 3; host-core-r4 exit=0
- [X] T-R03G1703-048 Correct the evidence text: T-R03G1703-031's count is 225 public declarations (the surface file's
  226 lines include a header); T-R03G1703-015's "`generate`/`candidate` refuse `twin`" is proven on the authored path
  (`checkAuthored`, `compileBand`) — reword it and the contract, or reach generate's twin branch in a test; record
  both in a "Converge notes" paragraph. Per T-R03G1703-031, T-R03G1703-015 (partial) — Verified 2026-12-25: converge notes for T-031 (225 declarations), T-015 (authored path) and T-041; contract twin wording; docs-r2 exit=0
- [X] T-R03G1703-049 Update stale text: the `PhotonOrchardCurriculumTests.swift` header says the `// MODEL:` numbers
  are not yet confirmed by a Swift run (host-core-r3 confirmed them); the README rows of R03-G16 and R03-G17 say
  "-03 pass" before the gates are recorded — say "implemented, close pending" until `record`. Check: `--name
  docs-r2 -- python3 scripts/validate_docs.py`. Per constitution (only true facts), README rule (partial) — Verified 2026-12-25: curriculum test header updated (host-core-r3 confirmed the MODEL numbers); README rows of R03-G16/G17 say implemented, close pending; docs-r2 exit=0
- [X] T-R03G1703-050 After T-044 … T-049 rerun the suite and the scans: `--name host-core-r4 -- timeout 540 swift
  test --package-path Packages/ExperiencesRound03 --filter PhotonOrchard`, `type-check-scan-r2`, and `core-27-r2` /
  `core-26-r2` (`--only-testing PhotonOrchardCoreTests`), all exit 0, digest pin unchanged. Per SC-R03G1703-006 (partial) — Verified 2026-12-25: host-core-r4 exit=0 (161 tests in 10 suites, digest 135b76fe… unchanged), type-check-scan-r2 exit=0 (0 warnings), core-27-r2 and core-26-r2 exit=0 (161 tests each)

Converge notes (2026-12-25): T-R03G1703-031's count is 225 public declarations ("public declarations: 225" in the
`documented-decls` log; the surface file's 226 lines include a header). T-R03G1703-015's "`generate`/`candidate`
refuse `twin`" is proven on the authored path (`checkAuthored`, `compileBand`); generated drafts never have a twin, so
the generate branch is a guard (contract updated). T-R03G1703-041's "research §Tuning matches the probe" now also
covers the stored catalog's rejection totals (T-R03G1703-045).
