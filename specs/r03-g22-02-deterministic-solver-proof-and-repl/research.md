# Research: R03-G22-02 — Moire Observatory solver, proof and replay

## 0. Read-only audit (2026-12-26, at commit `27c0aa878`, the clarify commit)

- `MoireObservatoryCore` (R03-G22-01, pass 2026-12-25 04:11 UTC; the ledger's recorded revision is `2ba888512`, the
  HEAD when `record` ran; sealed and recorded by `329a7ab61`; the last commit under `MoireObservatory/` is
  `2234da195`, which changed only `MoireObservatoryCounterexampleTests.swift` after the implement commit `162edaf24`)
  holds `MoireObservatoryLevel.swift` (465 lines), `MoireObservatorySky.swift` (506), `MoireObservatoryPlay.swift`
  (327) and `MoireObservatoryPuzzle.swift` (58); `CoreTests` holds `MoireObservatoryTestFixtures.swift` (372),
  `MoireObservatoryLevelTests.swift` (582), `MoireObservatorySkyTests.swift` (989), `MoireObservatoryPlayTests.swift`
  (1,086), `MoireObservatoryPuzzleTests.swift` (536) and `MoireObservatoryCounterexampleTests.swift` (781): 69 `@Test`
  functions in 5 suites (14, 16, 18, 7, 14) and 9 `checkPin` call sites (Level 1, Sky 3, Play 1, Puzzle 4). No
  solver, replay or board rule. `git diff --stat 2234da195 -- Packages/ExperiencesRound03/MoireObservatory` and
  `git diff --stat a3b068ee9 HEAD -- Packages/ExperiencesRound03/MoireObservatory
  Packages/VisualCore/Sources/VisualCoreSimulation` are empty (2026-12-26); so is the same diff from the clarify commit
  `27c0aa878`, which `baseline-head` uses (re-read at analyze, HEAD `de838bce9`).
- `MoireObservatoryPuzzle` (`MoireObservatoryPuzzle.swift:17`): `State` = `MoireSetting` (`:19`), `Move` =
  `MoireDialEdit` (`:22`), `rulesID` `r03-g22-moire-observatory` (`:25`), `level` (`:28`), `start` (the level's
  `startSetting`, `:36`), `moves(in:)` (`:40`, = `MoireObservatorySky.moves`: free layers ascending, rotations 0 … 7
  then offsets 0 … p − 1, the current value skipped; at most 48), `apply(_:to:)` (`:47`, = `applied`), `isSolved(_:)`
  (`:54`, `physicalJudge` is `solved`).
- `MoireObservatorySky` (`MoireObservatorySky.swift:105`): `normals` `:112` (the ring (1, 0) (2, 1) (1, 1) (1, 2)
  (0, 1) (−1, 2) (−1, 1) (−2, 1), header `:8`), `lights` `:120`, `lit` `:131`, `stars` `:146` (at most 576 tests),
  `readout` `:167`, `judge` `:180`, `physicalJudge` `:189`, `moves` `:199`, `applied` `:219`, `constraintCount` `:240`
  (3), `domainSizes` `:248` (8 then p per free layer), `setting(_:values:)` `:262` (nil unless one value per variable
  inside its domain; locked layers keep their stored dials), `firstViolation(_:prefix:)` `:275`, `violates(_:prefix:
  constraint:)` `:285` (false outside 0 ..< 3), `layerID` `:292` (`l<k>`), `layer(_:id:)` `:300`, `readoutHash`
  `:314`, `judgementDigest` `:343`; the internal `dials` `:428`, `lights(_:_:)` `:439`, `strays` `:444`, `judgement`
  `:452`, `wellShaped` `:460`, `filled` `:466` and `violations` `:478 … 498` (a prefix too long or out of range
  violates nothing, `:481 … 482`; a full prefix judged by the whole sky, `:484 … 489`; a proper prefix only through
  constraint 0 over the decided layers, `:491 … 497`).
- `MoireObservatoryLevel.swift`: `MoireObservatoryError` `:35` (`reasonCode` "r3-g22." + code, `:83`), `MoirePoint`
  `:90`, `MoireSetting` `:119` (unchecked, doc `:114 … 118`; `line` text `r/o,r/o,…`), `MoireDial` `:146`
  (`rotation`, `offset`), `MoireDialEdit` `:156` (`layer`, `dial`, `value`), `MoireObservatoryLevel` `:177` with the
  limits `minSide` 2 `:181`, `maxSide` 12 `:183`, `maxLayers` 4 `:187`, `maxPeriod` 6 `:191`, `rotationCount` 8
  `:193`, `maxBudget` 40 `:201`, `digestLimit` 4,096 `:203`; the initializer `:243 … 246` (labels `version`, `id`,
  `width`, `height`, `periods`, `rotations`, `offsets`, `locked`, `targetX`, `targetY`, `forbiddenX`, `forbiddenY`,
  `allowance`, `budget`, `certifiedImpossible` (default false)) refuses a level whose start solves (`startSolved`,
  `:287 … 290`) and does not check `certifiedImpossible`; `fingerprint` `:339`, `layerCount` `:366`, `freeLayers`
  `:372`, `targets` `:379`, `forbidden` `:388`, `startSetting` `:397`.
- `MoireObservatoryPlay` (`MoireObservatoryPlay.swift:114`): `apply(_:) -> Result<Outcome, ActionRejected>` `:209`,
  `setting`, `edits`, `outcome` (`open`, `failedCommit(MoireJudgement)`, `solved`, `impossible`; `:116`),
  `fingerprint` `:193` (level fingerprint, setting line, edits and outcome text; never the tick). The commit judges
  with `judge`, so a `certifiedImpossible` level ends `impossible` (`committedOutcome`, `:297 … 304`).
  `MoireObservatoryAction` `:30`: `setRotation(layer:value:tick:)`, `setOffset(layer:value:tick:)`, `undo`, `redo`,
  `restart`, `commit`. Nine refusal reasons with cues (`ActionRejected`, `:54 … 110`).
- VisualCoreSimulation (unchanged; last change under `VisualCoreSimulation` is `73db5de29`, R03-G21-02's lift):
  `CheapestDialSearch.swift` (133 lines): `CheapestDialOutcome` `:14` (`Sendable`, not `Equatable`), the ring-and-line
  overload `:68`, the unit-cost overload `:106` (doc from `:84`; guards `:108 … 114` return nil for unequal lengths, a
  size below 1 or a start outside its domain; rows 0/1; one step per changed entry with delta `best − start`).
  `ProductSearch` `ProductRefutation.swift:80` (`maxVariables` 64 `:82`, `run` `:104`, refusals domain, variables,
  budget, keep limit before any node, `violated` once per visited node, the root included), `ProductSearchError` `:44`,
  `RefutationError` `:166` (`size`, `gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`), `RefutationChecker`
  `:195` (`verify` `:211`), `CheapestSolution` (`CheapestSolution.swift:12`, `record` `:62`), `PuzzleContrast.first`
  (`PuzzleContrast.swift:22`), `PuzzleReplay.digest` (`PuzzleReplay.swift:24`) and `replayed` (`:49`),
  `FingerprintChain` (`FingerprintChain.swift:8`), `PuzzleValidator.certify` (`PuzzleValidator.swift:26`),
  `LevelWitness` (`LevelWitness.swift:58`).
- `docs/api/visualcore-public-api.txt`: 6,513 lines; `python3 scripts/check_public_api.py` prints "public
  declarations: 6512; undocumented: 0" and PASS (2026-12-26). The rule for `api`: this gate adds no line; the count
  reads 6513 (6,514 lines) once R03-G17-04's `MeshOutline.hueGlyph` lift lands, which the tick names.
- Public declarations of the Moire Observatory module today (`check_public_api.py --packages
  Packages/ExperiencesRound03/MoireObservatory`, run for this plan with a baseline outside the repository): "public
  declarations: 117; undocumented: 0".
- `.github/workflows/ci.yml`: `round03-host-tests` `:279`, `timeout-minutes: 45` `:286`, group c `:311`, its filter
  `:312` (13 games, `PhotonOrchard` and `MoireObservatory` among them), the join comment `:303`, group d `:323`. Last
  `ci.yml` commit `d8af791d7` (R03-G16-04's `ColorVaults` move). R03-G17-04 (in progress; plan `414f94e80`)
  decided at clarify to move `PhotonOrchard` from group c to group a (its spec :102 … 103, :254 … 256). Latest group c
  mirror: `R03-G21-02.ci-mirror-c`, 382.19 s, exit 0 (started 2026-12-26 04:03 UTC).
- Name freedom (whole-word grep under `Packages/`, no match, 2026-12-26): `MoireObservatorySolver`,
  `MoireSolverError`, `MoireSolverResult`, `MoireWitness`, `MoireContrast`, `MoireObservatoryReplay`,
  `MoireSolverFixtures`, `MoireModelRow`, `MoireReplayScript`, `MoireObservatorySolverTests`,
  `MoireObservatoryReplayTests`, `MoireObservatorySolverProbeTests`; `pinnedReplayDigest` and `isBoard` have no match
  in `MoireObservatory/`.
- Working tree at plan time: `README.md` modified by another gate (3 lines), this gate's `plan.md` untracked; nothing
  under `Packages/` or `.github/` modified. R03-G17-04's plan (`414f94e80`) and checklist (`e9869d1d1`) were committed
  meanwhile; neither touches `Packages/` or `.github/` (`git diff --stat 27c0aa878 HEAD -- Packages .github` empty).

## 1. Compilation of the contract (not done at plan time; trial at tasks; recorded at T-002; installed at T-015)

R03-G21-02 compiled its drafted declarations in a scratch SwiftPM copy at plan time (its research §1). This plan step
was drafted without a build. The lead compiles the contract's declarations in a scratch copy outside the repository,
as T-002, ahead of the agents' drafts and before any agent is handed the frozen name list. The copy holds
`Packages/ExperiencesRound03`, `Packages/VisualCore` and `Packages/VisualCoreRendering` without their `.build`, and a
link named `External` beside `Packages` to the repository's `External`: the round-three manifest resolves
`../VisualCoreRendering`, whose binary targets name `../../External`, so neither manifest is edited. Drafts of the two
new sources and a test file with the fixture API and the committed fixture call forms are added; `swift build
--target MoireObservatoryCore` and `--target MoireObservatoryCoreTests` run in the copy, and `check_public_api.py
--packages` (a copy of the script beside it) must read 146. A signature that does not compile is corrected in
contracts/solver.md first and named here.

Tasks-time trial (2026-12-26, tasks.md §Compile trial at tasks; scratch, not evidence): both builds complete, no
signature changed, "public declarations: 146; undocumented: 0" with the stubs and 117 without; fx-small solved in 4
edits with work 353, 272 entries proving 1 and contrast l1 r1 `missing:5.2`; the worst level's two searches 1,205 ms
and 1,180 ms (debug, unloaded). T-002 records the date, the builds, the count and these values here (or repeats the
trial if a declaration of the contract or an input changed since).

Recorded at T-002 (2026-12-26): the tasks-time trial is reused as is, not repeated. `baseline-head` exit 0, and the
declaration lines of contracts/solver.md changed since `003274ce2` only by spelling out the two probe helpers'
parameter types (`milliseconds(_ duration: Duration) -> Int64`, `work(_ result: MoireSolverResult) -> Int`), which the
trial's test file already used (tasks.md Analyze amendments A13). Scratch, not evidence.

As installed (T-015 … T-018, 2026-12-26; solver commit `a6597104c`): the five files of agents B, C and D built with no
fix (`build` exit 0) and no signature change against the contract; `documented-decls` "public declarations: 146;
undocumented: 0" (117 + 29, as `api.py` predicts); `documented-api` exit 0; `type-check-scan` exit 0 with no
"expression took" warning; `no-hand-composition` and `no-judgement-memo` exit 0, each listing the solver file.

## Model (commands)

All in `.autonomy/private/lead-scripts/g2202` (git-ignored); copy the folder and run from the copy:

- `VC_REPO=<repo> python3 run_all.py` — pins, report, cx, replay, api in order; prediction digest
  `f980bb4e28a0dd794d6975cf0a364118fa0b5e57c2179eade43b9b6122316193` (re-run from a copy for this plan on 2026-12-26:
  equal; about 6.4 s). `run_all.txt` holds a reference output (154 lines).
- `python3 pins.py` — reproduces the 24 R03-G22-01 pins before any prediction is used ("pins equal 24 of 24").
- `python3 report.py` — the 26 model levels (the 24 small ones, wide and worst), the seeded data and fingerprints, the
  level limits, the 300-draw sweep, the boundaries, the work-equals-bound and work-equals-tree lists, the validator
  levels and the 12 contrast-commit levels.
- `python3 cx.py` — data-only fingerprints, counterexamples, tampered certificates, trivial starts, skips, non-board
  starts, refusals and the cannot-fire sweep (11,896 full vectors, 3,456 proper prefixes, 11,896 settings reachable).
- `python3 replay.py` — the 22-action list, the three digests and the witness digest; `python3 api.py` — 117 → 146.

The model was not extended for this plan; no printed value changed.

## Decisions

- **S1 No lift (clarify answer 2; ADR-style record).** Context: the committed unit-cost overload
  (`CheapestDialSearch.swift:106`) is exactly the search-and-keep step this game needs; R03-G21-02 lifted it naming
  Moire Observatory as its second user (its research S1). Decision: no VisualCore change; the about 20 lines that turn
  a `CheapestDialOutcome` into the four results stay typed per game. Consequences: no API baseline line, no lift test,
  no lift window, no SwiftPM cache-key change on CI. Alternatives: a generic verdict helper in
  VisualCoreSimulation (rejected at clarify: a VisualCore change for a mapping of types).
- **S2 Search shape (spec Q1, Q2, Q13).** Decision: two variables per free layer (`domainSizes`), the start vector read
  from the origin setting (2q its rotation, 2q + 1 its offset), `violated` = `MoireObservatorySky.firstViolation(level,
  prefix:)` passed straight through, no memo, no visited set, no lit-point cache. Work = sky judgements = nodes. Bound:
  work ≤ 1 + Σ 8^k · 8 · (1 + p_(k+1)), k = 0 … F − 1 ≤ 32,761, because for one target and one rotation exactly one
  offset of 0 … p − 1 lights it, so at most 8^k prefixes survive k decided free layers.
- **S3 Board rule (spec Q8).** Decision: `MoireObservatoryPuzzle.isBoard(_:)` in a `public` extension inside the new
  solver file: exactly `layerCount` rotations and offsets, each rotation 0 … 7, each offset 0 … p − 1 of its layer,
  every locked layer equal to its stored rotation and offset. Cost O(layers + locked). The budget is checked before it.
  Alternative: normalising the setting (silently fixes a locked layer); rejected.
- **S4 Edits from steps (spec Q4).** Decision: step (i, d) becomes `MoireDialEdit(layer: freeLayers[i / 2], dial: i
  even ? .rotation : .offset, value: start[i] + d)`; a step index outside 0 ..< 2F gives `undecided(work:)` (cannot
  fire). Edits on different dials commute and a rotation edit keeps the offset (`MoireObservatorySky.swift:213 …
  214`), so variable order is one valid order. fx-small: l1 rotation 0, l1 offset 1, l2 rotation 2, l2 offset 1.
- **S5 Work, budget and results (spec Q7, clarify answer 1).** Decision: `defaultBudget` 40,000, `maxBudget`
  100,000,000, `certificateLimit` 65,536; results `solved`, `trivial` (bestCost 0), `unsolvable(work:certificate:)`,
  `undecided(work:)`; the target re-judged with `physicalJudge` before return; the contrast and re-judgement are not
  work. No `stranded` result.
- **S6 Contrast (spec Q6).** Decision: `PuzzleContrast.first(MoireObservatoryPuzzle(level:), from: target)` with the
  physical judgement when not `solved`; at most 48 judgements; may skip still-solving moves (sf-05 skips l0 rotations
  1 … 7, sf-06 skips l0 rotation 0).
- **S7 Certificate checker (spec Q5).** Decision: domain sizes equal to `domainSizes(level)` first (`.size` before any
  entry), then `RefutationChecker.verify` with `violates(level, prefix:, constraint:)` for dead ends and, for
  solutions, `setting(level, values:)` non-nil with `physicalJudge` `solved`. Never the solver, `judge` or
  `firstViolation`.
- **S8 Replay, RECORD and probe (spec Q11, §Lessons).** Decision: `PuzzleReplay.digest` over a fresh
  `MoireObservatoryPlay(level:)`; the 22-action list on fx-small; the pin `static let pinnedReplayDigest: String =
  "RECORD"` read by a non-failing helper that prints `PROBE replay-digest <hex>` and passes until two agreeing exit-0
  host runs (pair read with `^PROBE replay-digest [0-9a-f]{64}$`), then compared; never `checkPin`, which records an
  Issue (`MoireObservatoryTestFixtures.swift:42`). A separate non-failing suite `MoireObservatorySolverProbeTests`
  prints the eight FR-R03G2202-010 lines on every run.
- **S9 Observation without a public counter.** Decision: an internal `searched(_:start:budget:)` returns the result,
  the search sizes and the raw `CheapestDialOutcome?`; `solve` forwards to it. `CheapestDialOutcome` is `Sendable`
  only, not `Equatable` (tuple `steps`), so tests compare it field by field: `search` with `==`, `best`, `bestCost` and
  `bestChanged` with `==`, `steps` mapped to `[[index, delta]]`, nil kept distinct from `[]`.
- **S10 Witness actions (spec Q10).** Decision: edit i (0-based) → `.setRotation(layer: layerID, value: v, tick: i +
  1)` or `.setOffset(layer: layerID, value: v, tick: i + 1)`, then `.commit(tick: n + 1)`; a nil id gives `[]`. The
  play then decides `budgetExhausted` (fx-b3) and `impossible` (cx-flag).
- **S11 Seeded table and data-only levels (clarify answer 4).** Decision: the 12 `r03-g22-sf-*` levels (seed 2202, 353
  draws) and the four data-only levels (`r03-g22-fx-b3`, `r03-g22-cx-flag`, `r03-g22-cx-ring`, `r03-g22-worst`) as
  Swift literals in `MoireSolverFixtures`; expected rows in a loop-built table (CI type-check lesson); plain counts
  and reach through R03-G22-01's `IndependentSky` (its own residue, lit lists and judgement text; the physical
  judgement, flag ignored), never a second enumeration in the new files.
- **S12 The worst level, its time and the fallback (clarify answer 3).** Decision: `r03-g22-worst` is searched only
  in `worstLevelAttainsTheNodeBound` (default budget and 32,760) and once in the probe at the default budget; no other
  test reads it. Its time cannot be measured before the solver exists; the arithmetic estimate:
  - *Nodes.* One default search visits 32,761 nodes: 24,576 full vectors (4,096 surviving three-layer prefixes × the
    6 offsets of the last layer; each a whole-sky judgement over 12 × 12 = 144 points × 4 layers = 576 lighting tests)
    and 8,185 proper prefixes (each at most 4 decided layers × 1 target = at most 4 lighting tests). The test's two
    searches visit 65,521 nodes (49,151 full vectors).
  - *Reference.* R03-G21-02 measured a heavier judgement, one whole Phase Garden run per node (120 ticks of 4 flowers
    with about 3 … 4 array allocations per tick): `PROBE wide-20k-ms 12540` for 20,000 nodes on a loaded machine
    (0.627 ms per node; its research §Tuning), 6,877 ms in the group c mirror (0.344 ms; `R03-G21-02.ci-mirror-c` log)
    and 3.8 … 3.9 s in an unloaded debug build (0.195 ms; its spec §Lessons).
  - *Ceiling (a Moire node as costly as a Phase Garden node).* 65,521 × 0.195 ms ≈ 12.8 s unloaded, × 0.344 ms ≈
    22.5 s under the mirror's load, × 0.627 ms ≈ 41.1 s on a loaded machine.
  - *Estimate by work per node.* A full Moire node does 576 lighting tests and about a dozen small allocations; a
    Phase Garden node about 1,500 integer steps and about 450 allocations; taking a full Moire node as about 0.35 of a
    Phase Garden node and a proper prefix as about 0.05, one worst search costs about 24,576 × 0.35 + 8,185 × 0.05 ≈
    9,000 Phase Garden node-equivalents: about 1.7 s unloaded, 3.1 s under the mirror's load, 5.5 s loaded; the test's
    two searches about 3.5 s, 6.2 s and 11.3 s.
  - *Tasks-time trial (2026-12-26; scratch, not evidence; tasks.md §Compile trial at tasks).* In a debug build,
    unloaded: 1,205 ms for the default search (32,761 nodes, about 0.037 ms per node, about a fifth of a Phase Garden
    node) and 1,180 ms at 32,760, about 2.4 s for the test's two searches. By the reference ratios above (mirror load
    × 1.76, loaded × 3.2) about 4.2 s and 7.7 s. This supersedes the estimate; the measured values are the host-core
    logs' printed duration and `PROBE worst-ms` (T-019, T-020).
  - *Rule.* The fallback applies if the test's printed duration in a host-core run exceeds 25 s, or `PROBE worst-ms`
    exceeds 12,500 (one search; a per-node cost above 25 s / 65,521 ≈ 0.38 ms, heavier than a Phase Garden node under
    the mirror's load). Then the test runs at 32,760 only and the 32,761 row is bounded by arithmetic from the model,
    recorded as an amendment. Expected outcome: no fallback (the trial is about a tenth of the 25 s trigger).
- **S13 Wide at the default budget.** Decision: `r03-g22-wide` (491,520 settings, whole tree 605,721 nodes) is searched
  at the default budget wherever a test needs it (1,345 nodes, about one fx-small solve four times over); no wide
  test budget and no lazy static (contrast R03-G21-02 S12, whose wide search needed 20,000 nodes).
- **S14 Group c (one rule for `ci.yml`).** Decision: no `ci.yml` edit unless `ci-mirror-c` exceeds 459 s (85 % of
  540 s); only then the heaviest stored-curriculum game of group c moves to group d (own hunk, dated comment naming
  the seconds, one writer of `ci.yml` at a time, coordinated with R03-G17-04's `PhotonOrchard` move to group a), then
  `ci-mirror-d` and the next free `ci-mirror-c-rN`. Above 432 s only a warning is recorded. The mirror's argv: the
  `--filter` value is group c's committed filter, read from `ci.yml` at run time and copied as one argument (13 names
  at plan, `ci.yml:312`; 12 once R03-G17-04 moves `PhotonOrchard` to group a). Estimate: 382.19 s + the slowest new
  suite (about 4 … 12 s; about 4 s by the tasks-time trial under the mirror's load) ≈ 386 … 395 s, lower after
  R03-G17-04's move; expected outcome: no edit.
- **S15 Scoped VisualCore guard.** Decision: `vc-unchanged` compares only the VisualCore modules this target compiles
  against (VisualCoreMath, VisualCoreParameters, VisualCoreSimulation and their three test targets, as FR-R03G2202-013
  names them; `VisualCoreParametersTests` added to the argv at analyze) with the clarify commit.
  Context: R03-G17-04 proposes a VisualCoreScenes lift (`MeshOutline.hueGlyph`) in the same days; the spec's whole-
  `Packages/VisualCore` form would then fail on another gate's change. This gate's commits stage no VisualCore path.
- **S16 Reference chunks.** Decision: `reference-1` and `reference-2` run, each alone, as every round-three solver gate
  did (R03-G01-02 … R03-G21-02; R03-G13-02 T-010 had no VisualCore change). Rule 13 does not require them here
  (no VisualCore change) and the owner's faster-gates ruling keeps the reference regression for X gates and shared
  VisualCore features; spec §Lessons (amended at plan) says rule 13 asks none and that both chunks still run as the
  round standard, and the spec's §Exit gates lists both (settled at checklist).

## Tuning

Measured at implement (2026-12-26) and written here: which model values held on the first run; the pinned digest
against the model's `12dd59bc…`; the action-7 (`52409c87…`), empty-list (`1fb6443b…`) and witness (`e6b6ed95…`)
digests; each new suite's printed duration; `PROBE fx-small-ms`, `wide-ms`, `wide-work` (model 1,345), `worst-ms`,
`worst-work` (model 32,761) and the S12 fallback decision; `documented-decls` against 146; `api`; `ci-mirror-c` against
382.19 s. The CI run ids are written at T-025.

Measured 2026-12-26 (host, debug; `R03-G22-02.host-core`, `-r2`, `-r3`):

- Every model value held on the first run: 117 tests in 8 suites passed in each of the three runs (69 R03-G22-01 tests
  with their 24 pins, 28 solver, 16 replay, 4 probe). The pinned digest is
  `12dd59bc88311f93ea731626db0b3416653ae08fe5d29d2e5d91b13cf7b490b0`, equal to the model's, printed identically by the
  two RECORD runs; `host-core-r3` passed with the pin. Action 7 at rotation 4 `52409c87…`, the empty list `1fb6443b…`
  and the fx-small witness `e6b6ed95…` equal the model.
- Suite durations (run 1 / 2 / 3): solver 8.430 / 7.149 / 4.556 s, replay 4.162 / 4.276 / 3.029 s, probe 4.588 /
  4.897 / 3.096 s (suites run in parallel, so each is the finishing time in the run).
- `worstLevelAttainsTheNodeBound` printed 7,095 / 6,530 / 4,048 ms; `PROBE worst-ms` 4,525 / 3,741 with
  `worst-work 32761`; `wide-ms` 179 / 190 with `wide-work 1345`; `fx-small-ms` 44 / 18. Every figure is far below the
  25 s / 12,500 ms trigger, so the S12 fallback does not apply and the 11 boundaries stay tested.
- `documented-decls`: 146 / 0, as predicted. `api` (T-022): "public declarations: 6512; undocumented: 0", PASS, no
  line from this gate (R03-G17-04's lift not landed); `vc-unchanged` exit 0, empty stat.
- `probe` (T-020): exit 0, 4 tests in 1.694 s; the eight FR-010 lines once each: `replay-digest` equal to the pin,
  `replay-digest-action7-r4 52409c87…`, `replay-digest-empty 1fb6443b…`, `fx-small-ms 10`, `wide-ms 65`,
  `wide-work 1345`, `worst-ms 1693`, `worst-work 32761`. Below 12,500 ms and 25 s: no fallback. CPU per target run:
  three worst searches (the probe, the worst-level test at the default budget and at 32,760), 98,282 nodes, about
  1.7-2.4 s each alone on this Mac.
- Reasons that cannot fire (T-021; plan §Reasons that cannot fire, arguments there), each asserted by a test that
  passed in `host-core-r3`: 1 `everySettingIsReachableSoNoStrandedResult`; 2
  `fullVectorJudgementAgreesWithThePhysicalSky`; 3 and 5 `sharedSearchNeverRefusesBeyondTheBudget`; 4
  `workNeverExceedsTheNodeBound` and `worstLevelAttainsTheNodeBound`; 6 `contrastCommitGivesTheContrastReason`; 7
  `witnessesNeverEditALockedLayerAndCountTheirChanges`; 8 `everyWitnessListsItsActionsAndVerifies`; 9 and 10
  `certificateEntriesStayInsideTheDomains`; 11 `levelStartsAreNeverTrivial` (worst half in
  `worstLevelAttainsTheNodeBound`). Eleven rows, ten tests, none added.
- `core-27` and `core-26` (T-023, parallel pair): each 117 tests in 8 suites, TEST SUCCEEDED.
- `ci-mirror-c` (T-024, alone, `ci.yml:312` with `PhotonOrchard` still in it): exit 0 in 455.12 s against 382.19 s
  for `R03-G21-02.ci-mirror-c`; the Moire suites finished by 3.669 s (solver), 2.216 s (probe), 2.108 s (replay).
  **Warning:** above 432 s (80 % of 540 s) and 4 s under the 459 s move line. R03-G17-04 moves `PhotonOrchard` to
  group a (its fallback; spec Q1), which lowers group c; the next gate that adds to group c reads this figure first
  and plans a move if group c stays above 432 s.
