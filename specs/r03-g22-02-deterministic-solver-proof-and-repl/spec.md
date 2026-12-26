# Feature Specification: R03-G22-02 — Moire Observatory: deterministic solver, proof and replay

**Feature Branch**: `r03-g22-02-deterministic-solver-proof-and-repl` (spec directory only; work on `main`)

**Created**: 2026-12-26

**Status**: Draft

**Ledger gate**: R03-G22-02 (migration ledger, game feature of experience R03-G22; depends on R03-G22-01) ·
FR-R03G2202-###, SC-R03G2202-###, T-R03G2202-###

**Input**: the archived R03-G22-02 `/speckit-specify` prompt (round3.md line 23623) with the canonical overrides of the
invocation. Feature contract: "Make solver produce machine-checkable win witness and rejection cases; replay hash equal
across process launches." Math foundation: "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D path sampling; quantize ω_i ratios and
phases". Solver basis: "bounded integer-frequency enumeration + adaptive swept-segment collision". Product intent:
"Rotate layered lattices until interference reveals hidden constellation points."

Canonical overrides:

- **Packaging (ADR-0009).** Moire Observatory is experience R03-G22 (`r03-g22.moire-observatory`, premium) inside the
  one VisualCore app. This feature extends `MoireObservatoryCore` in `Packages/ExperiencesRound03` (R03-G22-01, pass;
  ledger revision `2ba888512`; sealed and recorded by `329a7ab61`; the last commit under `MoireObservatory/` is
  `2234da195`) and adds no app target, bundle identifier, XcodeGen scheme or store listing. Entitlement is the shared
  premium purchase (UA-F08) through the shared purchase controller; nothing here unlocks or gates a level. Levels and
  their curriculum are R03-G22-03's work; this feature works on any valid level, including the ten fixed levels of
  R03-G22-01's tests (`MoireObservatoryTestFixtures.swift:57 … 141`).
- **Superseded parts of the source prompt.** The source's price, "no IAP", per-round device campaign and prior-round
  device prerequisites are superseded (ImplementationLock-100 replaces them). **Device-only items:** none (pure
  logic). **Owner-only items:** none. No install, launch or test on a physical device before ImplementationLock-100;
  any later device observation of this solver is tagged for after it.
- **Faster gates.** Started on 2026-12-26 after R03-G21-02's record; nothing here depends on an open task of another
  gate. Moire Observatory is in CI group c (`.github/workflows/ci.yml:311`, filter `:312`, its join comment `:303`);
  this feature edits `ci.yml` only if its `ci-mirror-c` exceeds 459 s, and then only by the group move of §Lessons (CI
  group c).
- **Shared features used (all committed, read on 2026-12-26):**
  - R03-G03-02 (`ProductSearch`, `ProductRefutation`, `RefutationChecker`, `FingerprintChain` in
    VisualCoreSimulation; `ProductRefutation.swift:80`, `:104`, `:195`, `:211`; `FingerprintChain.swift:8`): the
    search, its certificate and its checker, and the chain under the replay digest. `ProductSearch` accepts up to 64
    variables (`maxVariables`, `:82`); a Moire level has at most 8 (two per free layer, at most 4 free layers).
  - R03-G07-02 (`CheapestSolution.swift:12`, `record` at `:62`; `PuzzleContrast.swift:22`): the keeper of the
    cheapest solution (least cost, then fewest changed positions, the first of a tie) and the contrast search.
  - R03-G11-02 and R03-G21-02 (`CheapestDialSearch.swift`): the unit-cost overload
    `CheapestDialSearch.run(sizes:start:budget:keepLimit:violated:)` (documentation from `:84`, signature `:106`,
    body `:108 … 131`; last changed in `73db5de29`) and its outcome `CheapestDialOutcome` (`:14`). R03-G21-02 lifted
    the overload and named Moire Observatory as its second user (`specs/r03-g21-02-deterministic-solver-proof-and-repl/`
    `spec.md:63 … 65`, `:285 … 286`, `:293 … 294`; `research.md:112`; `plan.md:26`).
  - R03-G06-02 (`PuzzleReplay.swift:24` `digest`, `:49` `replayed`): the replay digest of a play and the state a
    `PuzzleRules` reaches by a move list.
  - R03-F07 (`LevelWitness.swift:58`) and R02-F23 (`PuzzleValidator.certify`, `PuzzleValidator.swift:26`): the witness
    is shaped so R03-G22-03 can store it, and small unique levels are checked independently through
    `MoireObservatoryPuzzle`.
  - R03-G21-02 (`PhaseGardenSolver.swift`, `PhaseGardenReplay.swift`; converged and recorded 2026-12-26): the solver,
    replay, checker, probe and RECORD shapes this feature mirrors.
  - R03-G22-01: the level (`MoireObservatoryLevel`, `MoireSetting`, `MoireDial`, `MoireDialEdit`, `freeLayers`,
    `startSetting`, `maxBudget` 40; `MoireObservatoryLevel.swift:177`, `:119`, `:146`, `:156`, `:372`, `:397`,
    `:201`), the sky (`MoireObservatorySky`: `normals` `:112`, `stars` `:146`, `judge` `:180`, `physicalJudge` `:189`,
    `moves` `:199`, `applied` `:219`, `constraintCount` 3 `:240`, `domainSizes` `:248`, `setting(_:values:)` `:262`,
    `firstViolation(_:prefix:)` `:275`, `violates(_:prefix:constraint:)` `:285`, `layerID` `:292`, `layer(_:id:)`
    `:300`, `readoutHash` `:314`, `judgementDigest` `:343`; all in `MoireObservatorySky.swift`), the play
    (`MoireObservatoryAction`, `ActionRejected`, `MoireObservatoryPlay`, `Outcome`, `fingerprint`, `apply`;
    `MoireObservatoryPlay.swift:30`, `:54`, `:114`, `:116`, `:193`, `:209`) and the puzzle contract
    (`MoireObservatoryPuzzle`, `State` = `MoireSetting`, `Move` = `MoireDialEdit`, `rulesID`
    "r03-g22-moire-observatory"; `MoireObservatoryPuzzle.swift:17`, `:25`).
- **Reuse (owner ruling of 2026-12-03, CLAUDE.md rule 13).** Every piece above is used unchanged; **no VisualCore
  change is proposed** (clarify Q2). The unit-cost overload is exactly the step this game needs: one Moire edit
  sets one dial to any other value (`MoireObservatorySky.applied`, `:219 … 236`), so the fewest edits to a setting is
  the number of dials in which it differs from the start, which is the overload's kept cost (0 for the start index,
  1 for any other, `CheapestDialSearch.swift:115 … 117`). The ring-and-line overload (`:68`) would price a rotation
  change by its ring distance, which is not an edit count here (counterexample 3). The judgement the search needs
  exists in the sky: `firstViolation` is sound on prefixes and exact on full vectors (R03-G22-01, decision 8;
  `MoireObservatorySky.swift:27 … 33`, `:478 … 498`).
- **The archived basis, mapped onto the committed kernel (and where they disagree).** The committed kernel is not the
  archived math, and this feature records the actual API rather than the prompt's words:
  - **No sinusoid, amplitude, time or 3D path exists.** The archived state model "u(t)=Σ A_i sin(ω_i t+φ_i) and 3D
    path sampling" (round3.md line 23475) became, in R03-G22-01, 2 … 4 integer line gratings on a sky of at most
    12 × 12 points: a layer lights (x, y) exactly when `RingTurns.wrapped(a·x + b·y + o, count: p) == 0`
    (`MoireObservatorySky.swift:8 … 11`, `:438 … 441`). Nothing is sampled over time and no curve or path exists.
  - **"Bounded integer-frequency enumeration"** is the enumeration of integer dial settings, as R03-G22-01 already
    said (`specs/r03-g22-01-domain-rules-normalized-action-cont/spec.md:42 … 43`): a layer's period p (2 … 6) is its
    integer spatial frequency, its rotation (0 … 7) picks a primitive integer normal from the fixed ring (the
    quantized frequency direction, the archived "quantize ω_i ratios"), and its offset (0 … p − 1) is its quantized
    phase ("and phases"). The periods are fixed by the level; the search enumerates rotations and offsets of the free
    layers (`domainSizes`, `:248`). "Bounded": the work budget, and a node bound proven below.
  - **"Adaptive swept-segment collision" has no counterpart.** Nothing moves, so no segment is swept and nothing
    collides (R03-G22-01 spec, line 43). The only adaptive part is the committed prefix pruning: as soon as a free
    layer's two dials are decided, a layer that does not light every target ends the branch (`violations`,
    `:491 … 497`). Adding a collision test would be a second judgement beside the sky (§Rejection as a duplicate).
  - **No tick-held predicate.** The archived win predicate "held for 8 fixed ticks" (round3.md line 23477) has no
    counterpart: the committed judgement is a pure function of the setting (`judge`, `:180`), so a solved setting
    stays solved and the replay needs no snapshot.
- **The search shape, made concrete.** Two variables per free layer, in free-layer order: its rotation (8 values) then
  its offset (p values) (`domainSizes`, `:244 … 255`); locked layers keep their stored dials and are decided at the
  root (`filled`, `:466 … 475`). The constraint form ends a branch on a proper prefix only through constraint 0 (a
  decided layer misses a target), and for any one target and rotation exactly one offset of 0 … p − 1 lights it (the
  residue a·x + b·y + o ≡ 0 mod p has one solution o). So at most 8^k prefixes survive k decided free layers, and the
  search visits at most 1 + Σ 8^k · 8 · (1 + p_(k+1)) nodes (k = 0 … F − 1). For the level limits (4 free layers of
  period 6) that is **32,761 nodes**, against an unpruned whole tree of 6,324,921 nodes (5,308,416 settings). The
  model attains the bound exactly on a 12 × 12 level with one target (`r03-g22-worst`, §Model predictions).
- **Why not a breadth-first walk, and why no `stranded` result.** An edit sets one dial of a free layer to any other
  value (`moves`, `:199 … 211`), so every setting of the free dials is reachable from every other (R03-G22-01: all 768
  settings of the fixture are reachable, `MoireObservatoryPuzzleTests.swift:3 … 12`). A breadth-first walk
  (`PuzzleShortestPath`) would store every setting for the same answer, and "solutions exist but none is reachable"
  cannot arise (§Impossible states, row 1).

## Lessons applied up front

Taken from R03-G21-02 (Phase Garden) and the prior solver gates, and from R03-G22-01's own record:

- **Predict from the committed code, not from a plan.** The model (§Model predictions) transcribes the committed
  `violations` (`MoireObservatorySky.swift:478 … 498`: a full prefix judged by the sky, a proper prefix by the decided
  layers' target test only), the moves, `applied`, the readout text, the judgement digest and the play. Before
  predicting anything it reproduces all 24 pinned values of `MoireObservatoryCoreTests`, read from the committed test
  files: the ten level fingerprints (`MoireObservatoryLevelTests.swift:33 … 44`), both readout hashes
  (`MoireObservatorySkyTests.swift:42 … 47`), the nine judgement digests (`:50 … 69`), the 91-action play-script chain
  (`MoireObservatoryPlayTests.swift:47 … 48`; 49 refusals, all 9 reasons) and the validator's explored counts 768 and
  768 (`MoireObservatoryPuzzleTests.swift:46`, `:50`).
- **A reason that cannot fire is recorded with its argument and asserted.** §Impossible states holds the table: each
  row names the reason, why it cannot fire on valid input and the test that will assert it.
- **The RECORD helper is non-failing.** R03-G22-01's `checkPin` records an Issue for a "RECORD" pin
  (`MoireObservatoryTestFixtures.swift:38 … 46`, `Issue.record` at `:42`), so it cannot serve a first run that must
  exit 0. The new replay tests get their own helper that, while the pin reads "RECORD", prints
  `PROBE replay-digest <hex>` and passes; the value is written in only after two agreeing exit-0 host runs, then
  compared on every run. The pin is checked set by `pin-set`: `git grep --no-index -L 'pinnedReplayDigest: String =
  "RECORD"' -- <MoireObservatoryReplayTests.swift>`, which lists the file and exits 0 exactly when no RECORD is left.
  Not `grep -L`: the run-check resolves `/usr/bin/grep` (BSD grep 2.6.0), whose exit status is inverted for this use
  (R03-G21-02, measured 2026-12-25).
- **The probe prints every promised field.** A separate non-failing suite prints `PROBE replay-digest <hex>`,
  `PROBE replay-digest-action7-r4 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`,
  `PROBE wide-ms <n>`, `PROBE wide-work <n>`, `PROBE worst-ms <n>` and `PROBE worst-work <n>` (FR-R03G2202-010); the
  record checks each line is present.
- **Run-check argv are argument lists only.** No `bash -c`, no `python3 -c`, no pipes (§Exit gates).
- **No VisualCore change, so no lift window.** The overload this feature needs is committed; the VisualCore modules
  this solver uses stay byte-identical (`vc-unchanged`) and the API baseline gains no line (`api`). Rule 13 asks no
  reference regression for a feature without a VisualCore change; the two chunks `reference-1` and `reference-2` still
  run as the round-three solver-gate standard (plan amendment 2026-12-26). The new files go into `MoireObservatory/Core`
  and `MoireObservatory/CoreTests` (existing target paths; `Package.swift` unchanged), and no R03-G22-01 file is edited
  (`isBoard` lives in an extension in the new solver file; `g2201-unchanged`).
- **Documented declarations, exact counts.** `check_public_api.py --packages`
  `Packages/ExperiencesRound03/MoireObservatory` reports `public declarations: 117; undocumented: 0` today (run
  2026-12-26 with a scratch baseline). The proposed public surface (clarify Q9) has 31 declarations; `public var
  reasonCode: String` and `public static let maxBudget: Int` already exist as baseline lines and collapse, so 29
  distinct lines are added and `documented-decls` expects **146** and 0 undocumented (the model's `api.py`, which
  re-implements the script's normalization; plan re-reads it). Every internal declaration carries `///` with its cost
  too.
- **No wall-clock assertion.** Times are printed as probes and measured locally; CI runners are slower.
- **Measured before choosing a test budget.** Every search of the tests is small: the largest fixed level,
  `r03-g22-wide`, is decided at the default budget in 1,345 nodes, and the extreme level `r03-g22-worst` in 32,761
  (the node bound). Their debug-build times are measured at implement (`PROBE wide-ms`, `PROBE worst-ms` and the worst
  test's printed duration), which decides the fallback of clarify Q3; a tasks-time trial (scratch, not evidence) took
  1,205 ms and 1,180 ms for the worst test's two searches, unloaded. No long or soak run exists.
- **CI group c.** `MoireObservatory` is in the `round03-host-tests` group c filter (`ci.yml:312`, job limit 45
  minutes). The local mirror of group c last took 382.19 s of its 540 s limit (`R03-G21-02.ci-mirror-c`) and at most
  414.83 s in the recent runs (`R03-G16-04.ci-mirror-c`). In R03-G21-02's mirror log the slowest Moire suite took
  1.37 s (`MoireObservatorySkyTests`). The mirror runs bundles one after another and the suites of one bundle in
  parallel, so the new suites add about the time of the slowest new suite, re-measured at implement
  (`ci-mirror-c`). R03-G17-04 (in progress) moves `PhotonOrchard` out of group c into group a, so the filter is
  re-read from `ci.yml:312` when `ci-mirror-c` runs and the committed filter wins. Above 432 s (80 %) the record
  notes a warning for the next group-c gate. One rule for `ci.yml`: no
  edit unless `ci-mirror-c` exceeds 459 s (85 %); then the heaviest stored-curriculum game of group c moves to group d
  rather than a test being shortened (own `ci.yml` hunk, dated comment naming the seconds, one writer of `ci.yml` at a
  time, then `ci-mirror-d` and the next free `ci-mirror-c-rN`).
- **Every test under 30 s.** Each test class runs in under 30 seconds locally (measured as a probe, not asserted).

## Product meaning

For any level, the solver answers whether the free gratings can be turned and slid so that the hidden constellation
appears: every target a star, no forbidden point a star, and no more stray stars than the allowance. If they can, it
returns:

- the setting a player reaches with the fewest dial edits, and the edits themselves;
- how many settings reveal the constellation, and whether the revealing setting is unique.

It also returns two things a checker can verify without trusting the solver. The first is a proof of the solution
count, including that no other setting reveals the constellation. The second is one tempting wrong edit from the
solution that the sky rejects, with its reason: a target goes dark, a forbidden point lights up, or too many strays
appear. Replaying any list of actions gives a hash that is the same in every process and on every platform.

## Clarifications

### Session 2026-12-26 (specify; decisions recorded autonomously)

- Q1: What are the search variables and their values? → A: `MoireObservatorySky.domainSizes(level)` (`:248`): per
  free layer in ascending order, its rotation (8 values) then its offset (p values, p its period 2 … 6). A level has
  2 … 4 layers and at least one free layer, so 2 … 8 variables. A full vector becomes a setting through
  `MoireObservatorySky.setting(level, values:)` (`:262`), locked layers at their stored dials. The start vector is
  read from a board: variable 2q is the start's rotation of free layer q and 2q + 1 its offset.
- Q2: What are the constraints, and how does a branch end? → A: The sky's own numbering (R03-G22-01, decision 8): 0
  a target is not a star, 1 a forbidden point is a star, 2 strays above the allowance (`constraintCount` 3). The
  committed form, called on every node including the root, decides the locked layers at the root and a free layer
  once both its dials are in the prefix; a proper prefix violates only constraint 0, when a decided layer does not
  light some target (`:491 … 497`); a full prefix is judged by the whole sky, 0, 1 or 2 exactly for `missing`,
  `forbidden` or `strays` and nil exactly when `physicalJudge` is `solved` (`:484 … 489`). So a dead end never cuts a
  solution (a star must be lit by every layer), and the judgement is the physical one (`certifiedImpossible` plays no
  part), so the search proves or disproves the flag.
- Q3: Which cost does the witness minimise? → A: The **edit count**: the number of dials (rotations and offsets of
  free layers) whose value differs from the start. The committed unit-cost `CheapestDialSearch.run` (`:106`) gives
  `CheapestSolution` the rows `costs[v][x]` = 0 for the start value, else 1, so the kept cost equals the changed count,
  and ties go to the first vector in odometer order. Rotation and offset are separate edits (R03-G22-01 clarify Q1),
  so the edit count is exactly what the play spends. The tests check it against an independent breadth-first count and
  a plain enumeration, and on small unique levels against `PuzzleValidator`.
- Q4: In which order are the witness edits listed? → A: Variable order: free layer ascending, rotation before offset;
  one `MoireDialEdit(layer:dial:value:)` per changed variable (the overload's steps in index order: index i becomes
  layer `freeLayers[i / 2]`, dial `.rotation` for even i and `.offset` for odd i, and value start + delta). The two
  dials are independent (a rotation edit keeps the offset, `:213 … 214`) and edits on different dials commute, so
  every order reaches the target; the fixed order makes witnesses compare byte for byte. On `r03-g22-fx-small` this is
  l1 rotation 0, l1 offset 1, l2 rotation 2, l2 offset 1 (target `2/1,0/1,2/1`), the same four edits in the same
  order as R03-G22-01's play witness (`MoireObservatoryPlayTests.swift` `witness(from:)`).
- Q5: What is the proof? → A: The shared `ProductRefutation` over the variable domains. The checker's judgements come
  from the sky's public rules only: "does this prefix violate constraint c" is `violates(level, prefix:, constraint:
  c)` (`:285`); "is this full vector solved" is `setting(level, values:)` existing and `physicalJudge` `solved`. The
  domain sizes must equal `domainSizes(level)`, checked before any entry. The certificate is kept up to 65,536
  entries; a finished search of a valid level never reaches that (at most 32,761 nodes, §Impossible states row 4),
  so `certificate: nil` arises only in a result that has no certificate field (`undecided`).
- Q6: Which wrong edit is the rejection case? → A: `PuzzleContrast.first(MoireObservatoryPuzzle(level:), from:
  target, reason:)` with the reason the physical judgement of the edited setting when it is not `solved`: the first
  move of the puzzle's fixed order (free layers ascending, rotations 0 … 7 then offsets 0 … p − 1, the current value
  skipped) whose setting is not solved, with that judgement (`missing:<x>.<y>`, `forbidden:<x>.<y>` or `strays:<k>`).
  A neighbouring setting may solve too, so the first listed move is not always the contrast (`r03-g22-sf-05` skips
  all seven rotations of l0; `r03-g22-sf-06` skips l0 rotation 0); the contrast is nil when every move from the
  target still solves (none of the 26 model levels).
- Q7: What are the results, the work and the budget? → A: Work is the search's visited nodes (the root and every single
  assignment), each one sky judgement. `undecided(work:)` when the search does not finish;
  `unsolvable(work:certificate:)` when it finishes with no solution; otherwise the kept setting is judged again by
  `physicalJudge` and the result is `trivial(witness)` with 0 edits or `solved(witness)`. The budget is 1 … 100,000,000
  nodes, default **40,000** (clarify Q1): the smallest round figure at or above the node bound 32,761 of the
  level limits, so a default solve is never `undecided`. There is no `stranded` result (§Impossible states, row 1).
- Q8: Which start settings does the solver accept? → A: Exactly the boards of the level, by a new public
  `MoireObservatoryPuzzle.isBoard(_:)` (proposal; in an extension in the new solver file, so R03-G22-01's files are not
  edited): exactly one rotation and one offset per layer, each rotation 0 … 7, each offset 0 … p − 1, and every locked
  layer at its stored dials. `MoireSetting` itself is unchecked (`MoireObservatoryLevel.swift:114 … 118`) and the sky
  tolerates malformed settings without trapping (`MoireObservatorySky.swift:18 … 21`), so the solver checks the board
  first. The budget is checked first (`.budget(n)`), then the board (`.start("board")`), both before any work.
  Verification always starts from the level's start setting; a solve from another start serves queries only, such as
  hints.
- Q9: What are the public names and errors? → A: Mirroring R03-G21-02 with R03-G22-01's `Moire` prefix (proposal;
  every name grepped across `Packages/` on 2026-12-26 with no match):
  - `MoireObservatorySolver.solve(_:start:budget:) throws(MoireSolverError) -> MoireSolverResult`, with
    `defaultBudget` 40,000, `maxBudget` 100,000,000 and `certificateLimit` 65,536;
  - `MoireSolverError.budget(Int)` and `.start(String)`, reason code `r3-g22.solver`, budget checked first;
  - `MoireSolverResult`: `solved(MoireWitness)`, `trivial(MoireWitness)`, `unsolvable(work:certificate:)`,
    `undecided(work:)`;
  - `MoireWitness` (`target`, `moves`, `changedEntries`, `solutionCount`, `work`, `contrast`, `certificate`,
    `contradictsFlag`, plus the computed `moveCount` and `isUnique`) and `MoireContrast(move:reason:)` (reason a
    `MoireJudgement`), with `contrast` nil when there is none;
  - `MoireObservatoryReplay`: `digest(_:actions:)`, `actions(for:in:)`, `verify(_:witness:)`,
    `verifyCertificate(_:_:)` and `pipelineParts(_:)`;
  - `MoireObservatoryPuzzle.isBoard(_:)`.
- Q10: How are witness edits played, given the edit budget and the impossibility flag? → A:
  `MoireObservatoryReplay.actions(for:in:)` turns edit i (0-based) into `.setRotation(layer: layerID, value: v, tick:
  i + 1)` or `.setOffset(...)` with `layerID` from `MoireObservatorySky.layerID` (`l<k>`, `:292`), then
  `.commit(tick: n + 1)`. The play ends `solved` exactly when n ≤ the level budget and the level is not
  `certifiedImpossible`; past the budget the play refuses edit n + 1 with `budgetExhausted`, and a
  `certifiedImpossible` level ends its commit `impossible` (`MoireObservatoryPlay.swift:297 … 304`). `verify` returns
  false in both cases, while the puzzle check (`PuzzleReplay.replayed` reaching the target, `physicalJudge` solved)
  still runs. `contradictsFlag` is true exactly for a solved or trivial result on a `certifiedImpossible` level.
- Q11: How is the replay digest formed, which actions are pinned, and what does the probe print? → A:
  `PuzzleReplay.digest(from: MoireObservatoryPlay(level:), actions:, apply:, fingerprint:)`, each action applied with
  its result ignored and the play's `fingerprint` (`MoireObservatoryPlay.swift:193 … 203`: `CanonicalJSON.fingerprint`
  of the level fingerprint, the setting line, the edits and the outcome text; never the tick or the undo and redo
  lists) hashed before the first action and after each one. The pinned list is the 22 actions of §Model predictions
  on `r03-g22-fx-small`, which show all 9 refusal reasons (fx-small locks l0, so `lockedLayer` is shown on it). The
  non-failing probe prints the fields of §Lessons; the pins follow the RECORD rule.
- Q12: Which budgets do the tests use for the large levels? → A: `r03-g22-wide` (the largest R03-G22-01 fixture,
  491,520 settings) is decided at the default budget in 1,345 nodes (model), so the tests search it at the default
  budget; no separate wide test budget is needed. `defaultBudget` itself is asserted cheaply: its value, the
  32,761-node bound computed from `MoireObservatoryLevel.maxLayers` (`:187`), `maxPeriod` (`:191`) and
  `rotationCount` (`:193`), and fx-small solved without a budget equal to fx-small solved with 40,000 (work 353). The
  extreme level `r03-g22-worst` (data-only; 32,761 nodes, `unsolvable`) runs in its own test at the default budget and
  at 32,760 (clarify Q3, with the fallback stated there).
- Q13: Is anything memoized beyond the product order? → A: No. Each node costs one call of the committed
  `firstViolation` (a proper prefix tests at most 4 layers against at most 8 targets; a full vector one sky of at most
  144 points and 4 layers), so the sky judgements equal the work. A judgement memo (`BlockJudgementMemo`) or a cache of
  lit points would be a second judgement path beside the committed constraint form, a duplicate under §Rejection as a
  duplicate, for a search that is already at most 32,761 nodes.
- Q14: Which categories of the prompt do not apply? → A: Camera and gesture timing, geometry, shading, persistence,
  the level catalog, renderer fallback paths and D3 resource caps belong to R03-G22-03 … 10 and the device campaign;
  this feature is pure CPU logic with no stored state. Its only resource bounds are the work budget and the
  certificate limit. The archived numeric risks (phase wrapping, singular derivative, grazing views; round3.md line
  23480) reduce to integer residues here: every offset and residue goes through `RingTurns.wrapped`, there is no
  derivative and no floating point.

### Session 2026-12-26 (clarify)

Five questions, the specify draft's open points, answered autonomously under the owner's standing delegation with the
recommended option. No answer changes a value the model predicts (prediction digest `f980bb4e…` stands).

- Q: What default work budget does the solver use? → A: 40,000 nodes, the smallest round figure at or above the node
  bound 32,761 of the level limits; every valid level is decided within it, and `r03-g22-worst` attains the bound.
  Rejected: 7,000,000 (above the unpruned tree, but the pruned bound is proven and attained, so it only hides a
  regression longer); 4,000,000 (the round's habit, with no meaning for this game).
- Q: Is the glue that turns a `CheapestDialOutcome` into the four results lifted into VisualCoreSimulation? → A: No.
  Every algorithmic step is already shared (`ProductSearch`, the unit-cost `CheapestDialSearch.run`, `PuzzleReplay`,
  `FingerprintChain`, `PuzzleContrast`); the remaining about 20 lines per game differ in their types (result, witness,
  move and reason types) and hold no logic a second game copies. Rejected: a generic verdict helper (a VisualCore
  change with an API line, a lift test, the reference regression and a lift window for a mapping of types).
- Q: Does the extreme level `r03-g22-worst` run in the tests? → A: Yes, at the default budget and at 32,760, in its
  own test, so SC-R03G2202-003 keeps 11 boundaries. Fallback, fixed now: if the plan's host debug measurement shows
  that test above 25 s, it runs at 32,760 only (still `undecided` with work 32,760) and the 32,761 row is bounded by
  arithmetic from the model, recorded as an amendment. Rejected: model-only from the start (loses the one level that
  attains the bound).
- Q: How many seeded levels does the test generate? → A: Twelve, under the quota 3 unsolvable / 3 unique / 6 several,
  with the live-root rule for unsolvable draws (seed 2202, 353 draws). Rejected: twenty (R03-G21-02's twelve is the
  latest precedent; twenty adds draws without a new case).
- Q: Are the archived "held for 8 fixed ticks" and "adaptive swept-segment collision" added as rules? → A: No. They are
  recorded as superseded by R03-G22-01's committed predicate, which has no ticks and no motion; the "bounded
  integer-frequency enumeration" maps onto the enumeration of the integer dials (period, rotation, offset), and the
  only adaptive part is the committed per-layer prefix pruning. Rejected: adding either as a rule (no committed state
  holds time or motion).

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Every solvable level has a minimal, checkable witness (Priority: P1)

The engineer asks the solver for a level's witness. Within a work budget, the solver searches the free dials and
returns the target setting, the edit list of minimal length from the start, and the number of revealing settings. A
checker replays the edits through the play, commits, and confirms `solved` without using the solver.

**Why this priority**: the curriculum (R03-G22-03) and the hints (R03-G22-07) need a proven solution for every level.

**Independent Test**: on every R03-G22-01 fixed level but `r03-g22-wide`, the three data-only levels and the 12 seeded
levels, every witness within the level budget replays to `solved`, and its edit count and solution count equal a plain
enumeration of every setting judged with the public judgement and an independent breadth-first count.

**Acceptance Scenarios**:

1. **Given** `r03-g22-fx-small` (768 settings, budget 6, start `2/1,7/0,5/3` `missing:5.2`), **When** the solver runs,
   **Then** the result is `solved` with target `2/1,0/1,2/1` (`solved:2`), the edits l1 rotation 0, l1 offset 1, l2
   rotation 2, l2 offset 1, 1 solution, work 353, and the edits, played and committed, end in `solved`.
2. **Given** `r03-g22-locked` (l0 and l1 locked; 40 settings), **When** the solver runs, **Then** it returns `solved`
   with 1 edit (l2 rotation 0; target `4/2,5/0,0/1`, `solved:0`), the locked layers untouched.
3. **Given** a level with no revealing setting (`r03-g22-cx-parity`, `r03-g22-cx-forbidden`, `r03-g22-cx-strays`),
   **Then** the solver returns `unsolvable` with the work spent and a certificate, never a wrong witness.

### User Story 2 - The search is bounded, prunes soundly and fails closed (Priority: P1)

The search never runs unbounded. Its work budget is counted in visited search nodes. A prefix whose decided layers
already miss a target ends its branch; every full setting that is visited is judged exactly. A search that would
exceed the budget returns `undecided` with the work spent; it is never reported as solvable or unsolvable on partial
evidence.

**Why this priority**: an unbounded or unsound search could ship an unsolvable level, hide a solution or hang the
compiler.

**Independent Test**: budget cases on the fixed levels; refusals of invalid input; the node bound.

**Acceptance Scenarios**:

1. **Given** `r03-g22-fx-small` and budget 352, **When** it is solved, **Then** the result is `undecided(work: 352)`;
   with budget 353 it is `solved` with work 353; with budget 1 `undecided(work: 1)`.
2. **Given** `r03-g22-trio` and budget 176, **Then** `undecided(work: 176)`; with 177 `solved` (4 edits, 3 solutions).
   `r03-g22-cx-forbidden` is `undecided` at 24 and `unsolvable` at 25; `r03-g22-wide` is `undecided` at 1,344 and
   `solved` at 1,345 (5 edits, 36 solutions).
3. **Given** budget 0, budget 100,000,001 or a start that is not a board, **When** the solver is called, **Then** it
   throws `MoireSolverError` with reason code `r3-g22.solver` before any work (budget checked first).
4. **Given** any test level, **Then** its work is at most the node bound 1 + Σ 8^k · 8 · (1 + p_(k+1)) of its free
   layers and at most the whole tree; the model predicts the work equal to the node bound on 17 of the 26 model levels
   and equal to the whole tree on 10 (exactly the levels with one free layer and a live root).
5. **Given** the level limits (4 free layers of period 6), **Then** the default budget, 40,000, is at least their node
   bound of 32,761, which `r03-g22-worst` attains (`undecided` at 32,760, `unsolvable` at 32,761).

### User Story 3 - Uniqueness and impossibility are proven, not asserted (Priority: P1)

Every decided level gets a refutation certificate in its result. The shared checker re-verifies it from the level alone
and confirms the solution count: 1 for a unique level, 0 for an unsolvable one.

**Why this priority**: a claimed unique or impossible level that is not is a defect a player can meet.

**Independent Test**: the checker accepts every certificate of the test levels and refuses tampered ones.

**Acceptance Scenarios**:

1. **Given** `r03-g22-cx-parity`, `r03-g22-cx-forbidden` and `r03-g22-cx-strays` (all `certifiedImpossible`), **When**
   they are solved, **Then** each is `unsolvable` and its certificate (1, 16 and 16 entries) proves count 0, so all
   three flags are honest.
2. **Given** `r03-g22-fx-small` (one revealing setting), **When** its certificate (272 entries) is checked, **Then** it
   proves 1; `r03-g22-wide`'s (1,066 entries) proves 36.
3. **Given** fx-small's certificate with entry 5 removed, the full-vector dead end at entry 1 relabelled a solution,
   solution entry 10 relabelled a dead end of constraint 1, or dead end 0 (constraint 0, prefix `0 0`) relabelled
   constraint 2, **Then** the checker refuses it (`gap(entry: 5)`, `notSolved(entry: 1)`, `notViolated(entry: 10)`,
   `notViolated(entry: 0)`).

### User Story 4 - Each level carries a rejection case (Priority: P1)

For a solvable level the solver returns one contrasting edit from the witness target. The sky judges it as not
revealing the constellation and the solver gives the reason a commit would report, so that tests and hints can show
"this nearly reveals the constellation, but…".

**Why this priority**: the feature contract asks for rejection cases next to every witness.

**Independent Test**: for each solvable fixture with witness edits + 1 ≤ budget that is not `certifiedImpossible`,
play the witness, then the contrast, then commit: the outcome is exactly the failed commit with the reported reason.
On every other fixture the reason equals the physical judgement of the contrast setting.

**Acceptance Scenarios**:

1. **Given** fx-small's witness, **When** the contrast is read, **Then** it is l1 rotation 1 with `missing:5.2`, and
   the play's commit after witness and contrast is `failedCommit:missing:5.2`.
2. **Given** `r03-g22-sf-05` (target `0/0,6/0,6/0`), **Then** the contrast skips l0 rotations 1 … 7 (each still
   `solved`) and is l0 offset 1 with `missing:0.0`; `r03-g22-tight`'s contrast is l1 rotation 0 with `strays:1`.
3. **Given** `r03-g22-fx-small` solved from the start `2/1,0/1,2/1` (its revealing setting), **Then** the result is
   `trivial` with 0 edits and work 353, and the contrast is l1 rotation 1 with `missing:5.2`.

### User Story 5 - Replays hash identically across launches and platforms (Priority: P2)

Any action list replayed on a level gives a replay digest: the shared fingerprint chain over the play state before the
first action and after each action, through `PuzzleReplay`. The digest is the same in every process launch and on every
platform, and a changed action changes it.

**Why this priority**: replays back the curriculum's witness files and the regression suites; P2 because the kernel's
fingerprints are already pinned.

**Independent Test**: a pinned digest of a fixed 22-action list on `r03-g22-fx-small`.

**Acceptance Scenarios**:

1. **Given** the 22-action list of §Model predictions, **When** it is replayed, **Then** each action's acceptance or
   refusal, setting, edits and outcome equal the list and the digest equals the pinned value on host, iOS 27.2 and iOS
   26.5; action 7 with rotation 4 instead of 0 changes it; the empty list gives the start fingerprint's chain.
2. **Given** the fx-small witness, **When** `actions(for:in:)` is replayed, **Then** its 5 actions (4 edits on ticks
   1 … 4, commit on tick 5) are all accepted, the play ends `solved`, and the digest equals the chain of its 6
   collected fingerprints (asserted); the model's value `e6b6ed95…` is printed beside it, not pinned (the 22-action
   digest stays the feature's only new pin).

### Edge Cases

- **The start already solves:** R03-G22-01 refuses such a level at load (`r3-g22.startSolved`,
  `MoireObservatoryLevel.swift:287 … 290`), so `trivial` arises only when the solver is given another start (a hint
  query from a revealing setting). The result then has 0 edits, the work of the whole search and a contrast when one
  exists (fx-small from `2/1,0/1,2/1`: l1 rotation 1, `missing:5.2`; `r03-g22-tight` from `1/0,2/3`: l1 rotation 0,
  `strays:1`; `r03-g22-pair` from `3/2,1/0`: l1 rotation 0, `missing:2.4`; `r03-g22-locked` from `4/2,5/0,0/1`: l2
  rotation 1, `missing:4.4`).
- **Ties:** every value costs 0 or 1, so the edit count is the changed count and ties go to the first vector in
  odometer order (`r03-g22-pair`: `3/2,1/0` and `3/2,7/0` are both 2 edits away; `3/2,1/0` is kept).
- **Pruning never cuts a solution:** a free layer counts as decided only when both its dials are in the prefix
  (counterexample 1).
- **A ring distance is not an edit count:** turning a rotation from 1 to 4 is one edit, not three ring steps
  (counterexample 3).
- **A locked layer:** it is decided at the root with its stored dials, never edited, and a start that changes it is
  not a board; a start that changes only free layers is (`r03-g22-locked` from `4/2,5/0,3/4` is accepted).
- **A dead root:** when a locked layer misses a target, the root is the only node (`r03-g22-cx-parity`: work 1, a
  certificate of one dead end `[]` by constraint 0).
- **A flagged but solvable level:** the loader does not check `certifiedImpossible`
  (`MoireObservatoryLevel.swift:17 … 18`); the solver searches anyway and returns the witness with `contradictsFlag`
  true (counterexample 2).
- **A witness longer than the level budget:** the solver reports the true minimum; the play refuses the edit after the
  budget with `budgetExhausted`, so the witness checker returns false and R03-G22-03 must give such a level a larger
  budget or refuse it. `r03-g22-fx-b3` (a data-only test literal: fx-small's data with budget 3) is such a level: its
  witness has 4 edits and the play refuses the fourth. `r03-g22-tight` (budget 1) is the opposite boundary: its 1-edit
  witness fits and its contrast is not playable after it.
- **A large level:** `r03-g22-wide` (4 free layers, 491,520 settings, whole tree 605,721 nodes) is decided at the
  default budget in 1,345 nodes because every layer decided must light all four targets.
- **Work budget limits:** a budget of 0 or below, or above 100,000,000, is refused.
- **A tampered witness:** `verify` checks in order (board, physical judgement, `moveCount == changedEntries`, the
  puzzle replay, the action count, the play) and is false at the first failing step. Three copies of fx-small's
  witness are refused: a dropped edit (the last edit, l2 offset 1, removed and `changedEntries` 3) at the puzzle
  replay, which reaches `2/1,0/1,2/3`, not the target; a target one edit off (`2/1,1/1,2/1`, the contrast setting) at
  the physical judgement, `missing:5.2`; a changed count (`changedEntries` 5 with the 4 edits) at the count step
  (`tamperedWitnessesDoNotVerify`).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-R03G2202-001**: The solver MUST search the variables of `domainSizes` depth first in variable order with values
  in ascending order (odometer order), through the committed unit-cost `CheapestDialSearch.run(sizes:start:budget:
  keepLimit:violated:)`, which runs the shared `ProductSearch.run` with the sky's `firstViolation` as the dead-end
  judge and records every solution into the shared `CheapestSolution` over 0/1 cost rows (clarify Q1, Q3). It MUST NOT
  compose `ProductSearch` and `CheapestSolution` by hand.
- **FR-R03G2202-002**: The search MUST be exact and sound: it ends a branch only where `firstViolation` of the prefix
  reports a failure, judges every full vector it reaches with the committed rule, and counts every revealing setting.
  It MUST call no second judgement, lighting test or collision test beside the sky's public rules, and keep no visited
  set or judgement memo (clarify Q2, Q13). Its work MUST be at most the node bound 1 + Σ 8^k · 8 · (1 + p_(k+1)) of
  the level's free layers.
- **FR-R03G2202-003**: The witness MUST minimise the edit count from the start (the number of free-layer dials whose
  value differs), with ties broken by the first vector in odometer order.
- **FR-R03G2202-004**: The witness MUST list its edits as puzzle moves in variable order (free layer ascending,
  rotation before offset), one `MoireDialEdit` per changed dial, and every edit MUST be accepted by
  `MoireObservatoryPuzzle.apply`, ending at the target.
- **FR-R03G2202-005**: The solver MUST be bounded by a work budget counted in visited search nodes (the root and every
  single assignment), and MUST return `undecided(work:)` with the work spent when the budget runs out first. The
  default budget MUST decide every valid level: it is at least the node bound of the level limits (32,761 nodes;
  default 40,000, clarify Q1).
- **FR-R03G2202-006**: Results MUST be `solved(witness)`, `trivial(witness)`, `unsolvable(work:certificate:)` or
  `undecided(work:)`; the witness carries the target, edits, changed entries, solution count, work, contrast,
  certificate and `contradictsFlag`, and the target is judged again by `physicalJudge` before it is returned.
- **FR-R03G2202-007**: The puzzle MUST expose the board rule of clarify Q8 (`MoireObservatoryPuzzle.isBoard`): exactly
  one rotation 0 … 7 and one offset 0 … p − 1 per layer, every locked layer at its stored dials; the solver MUST
  refuse a start that is not a board before any work, after the budget check.
- **FR-R03G2202-008**: For a solved or trivial witness the solver MUST report the contrast through the shared
  `PuzzleContrast` (the first move whose setting is not solved, with its physical judgement), or nil when every move
  still solves.
- **FR-R03G2202-009**: A witness checker MUST re-verify a witness from the level's start setting using only the public
  rules: the target is a board, the move count equals the changed entries, the puzzle lists and accepts every edit and
  reaches the target, `physicalJudge` is `solved`, and the play over the witness actions plus a commit ends `solved`
  exactly when the edits fit the level budget and the level is not `certifiedImpossible`. A certificate checker MUST
  re-verify a certificate from the level alone (domain sizes first, then the shared `RefutationChecker` with
  `violates` and the physical judgement) and return the proven count.
- **FR-R03G2202-010**: A replay digest MUST hash the play's fingerprint before the first action and after each action
  through the shared `PuzzleReplay` and `FingerprintChain`, refused actions included (their state is unchanged), so a
  list of n actions chains n + 1 fingerprints; a non-failing probe MUST print `PROBE replay-digest <hex>`,
  `PROBE replay-digest-action7-r4 <hex>`, `PROBE replay-digest-empty <hex>`, `PROBE fx-small-ms <n>`,
  `PROBE wide-ms <n>`, `PROBE wide-work <n>`, `PROBE worst-ms <n>` and `PROBE worst-work <n>`.
- **FR-R03G2202-011**: Every input MUST be validated before any work: a work budget outside 1 … 100,000,000 or a start
  that is not a board is refused with a typed `ReasonCodedError` (reason code `r3-g22.solver`); no input traps.
- **FR-R03G2202-012**: The witness MUST convert to the R03-F07 shape (solution moves, shortest, explored), and
  `PuzzleValidator.certify` MUST agree with it on the small unique levels of SC-R03G2202-007 (valid, shortest equal to
  the edit count, one solved state).
- **FR-R03G2202-013**: The feature MUST leave R03-G22-01's ten source and test files and the VisualCore modules it uses
  (VisualCoreMath, VisualCoreParameters, VisualCoreSimulation and their tests) byte-identical, and MUST keep all 24
  pinned values of `MoireObservatoryCoreTests` unchanged.

### Input schema (proposal)

| Field | Type | Rule |
|---|---|---|
| `level` | `MoireObservatoryLevel` | any valid level (R03-G22-01): sky 2 … 12 × 2 … 12, 2 … 4 layers of period 2 … 6, 1 … 4 free layers, 1 … 8 targets, 0 … 8 forbidden points, allowance 0 … 8, budget 1 … 40 |
| `start` | `MoireSetting?` | a board of the level (FR-R03G2202-007); nil means the level's start setting |
| `budget` | integer | work budget in nodes, 1 … 100,000,000; default 40,000 (proposal) |
| `actions` (replay) | `[MoireObservatoryAction]` | any list; refused actions are recorded as unchanged states |
| `witness` (checker) | `MoireWitness` | checked against the level's start setting only |
| `certificate` (checker) | `ProductRefutation` | checked against the level alone; domain sizes equal `domainSizes(level)` (8 and p per free layer) |

### Nonfunctional guardrails

- Integers only; no random source, no wall clock, no floating point; the solver is a pure function of level, start and
  budget, and the same inputs give the same result and the same certificate on every platform.
- Every public and internal declaration carries `///` documentation with its cost; `documented-decls` for the Moire
  Observatory module goes from 117 to 146 public declarations with 0 undocumented lines (§Lessons). The VisualCore API
  baseline is unchanged.
- Memory: one prefix of at most 8 entries, the kept solution and at most 32,761 certificate entries for a valid level
  (an entry holds at most 8 `Int`; by arithmetic at most about 5 MB with overhead, the largest model certificate being
  `r03-g22-worst`'s 27,496 entries); no state set and no judgement memo are stored. Measured on the host only; device
  memory waits for the device campaign after ImplementationLock-100.
- Privacy, money and provenance: no network, no stored data, no analytics, advertising or tracking code and no SDK;
  the entitlement stays the shared premium purchase (UA-F08) and no level is unlocked or gated here; original code
  over textbook depth-first enumeration with refutation, no third-party source or asset.
- Every test class runs in under 30 seconds locally (measured as a probe, not asserted); no soak, endurance or long
  replay run; a wide run is bounded by arithmetic (the node bound), not measured at length.

### Key Entities

- **Witness**: the target setting, the edits, the changed entries, the solution count, the work, the contrast, the
  certificate and the flag contradiction.
- **Contrast**: one puzzle edit from the target and the judgement it earns (`missing`, `forbidden` or `strays`).
- **Certificate**: the shared refutation over the dial domains (8 and p per free layer); its checker judges dead ends
  by `violates` and solutions by `physicalJudge`.
- **Replay digest**: the fingerprint chain over a play.

## Success Criteria *(mandatory)*

Each criterion is a measurable outcome; **Evidence** names the oracle or runtime that proves it.

- **SC-R03G2202-001**: On 24 of 24 small test levels (every R03-G22-01 fixed level but `r03-g22-wide`, the three
  data-only levels and the 12 seeded levels, each at most 4,096 settings) the verdict, edit count, solution count, work
  and certificate size equal the predicted values, and the edit count equals the fewest edits of an exhaustive reach
  from the start; the 12 seeded levels split 3 with no revealing setting, 3 with exactly one and 6 with more; `wide`
  and `worst` match their predicted rows. **Evidence:** the independent model (§Model predictions and its prediction
  digest); a breadth-first count in the tests (`host-core`).
- **SC-R03G2202-002**: On 24 of 24 of those levels the solution count equals the number of revealing settings.
  **Evidence:** a plain enumeration of every setting with the physical judgement, in the tests and in the model.
- **SC-R03G2202-003**: The work budget is honoured at 11 of 11 boundaries (fx-small 1, 352 and 353; trio 176 and 177;
  cx-forbidden 24 and 25; wide 1,344 and 1,345; worst 32,760 and 32,761) with the reported work equal to the counted
  nodes; 9 of 9 invalid requests are refused before any work, the budget first (budgets 0 and 100,000,001; budget 0 with
  a non-board start, refused for its budget; 6 non-board starts of fx-small: 2 layers, 4 rotations, rotation 8, offset 3
  on period 3, offset −1, locked l0 changed); `4/2,5/0,3/4` on `r03-g22-locked` is accepted; a solve without a budget
  equals one with 40,000 on fx-small (work 353); the work never exceeds the node bound on the 26 model levels (in the
  tests) and on the 298 valid levels of the model's sweep (model only: the tests do not run the sweep). Under the
  clarify fallback (the worst test above 25 s or `PROBE worst-ms` above 12,500) 10 boundaries are tested and the 32,761
  row is bounded by arithmetic from the model, recorded as an amendment. **Evidence:** the solver tests (`host-core`);
  the `no-hand-composition` run-check; the model.
- **SC-R03G2202-004**: 100% of the certificates of the 24 small levels and of `r03-g22-wide` are accepted and prove
  the predicted count; 6 of 6 corrupted certificates are refused with the stated reason (the 4 tampered certificates
  of User Story 3; entry 0 relabelled a solution, `.size`; domain sizes 8 per variable instead of 8, 3, 8, 4, `.size`,
  before any entry). `r03-g22-worst`'s certificate (27,496 entries) is not run through `verifyCertificate`: its test
  counts the entries and the dead ends per constraint (0: 23,400, 2: 4,096) only, because a check would repeat its
  24,576 whole-sky judgements inside the one test the clarify fallback watches; the model's checker proves it 0.
  **Evidence:** the shared certificate checker judging with the sky's public rules only; the model's checker.
- **SC-R03G2202-005**: 100% of the reported contrasts carry the reason the physical sky gives their settings; on 12 of
  12 eligible levels (fx-small, pair, trio, quad, locked, wide, sf-02, sf-03, sf-04, sf-06, sf-10, sf-12) a commit
  after the witness and the contrast reports exactly that reason; 2 of 2 skip cases (sf-05, sf-06) skip their
  still-solving first moves (sf-05: each of the seven l0 rotations 1 … 7 asserted `solved`; sf-06: l0 rotation 0
  asserted `solved:2`). **Evidence:** the play in the tests; the model.
- **SC-R03G2202-006**: The replay digest of the fixed 22-action list is identical on 3 of 3 runtimes and equals the
  pinned value, written in only after two agreeing exit-0 host runs (RECORD rule); 1 changed action changes it; the
  probe prints all 8 promised fields; all 9 refusal reasons appear in the list with their cues. **Evidence:** the host
  (`host-core`, `probe`), the iOS 27.2 simulator (`core-27`) and the iOS 26.5 simulator (`core-26`).
- **SC-R03G2202-007**: On 5 of 5 small unique levels whose witness fits the budget and that are not flagged
  (`r03-g22-fx-small`, `r03-g22-locked`, `r03-g22-sf-10`, `r03-g22-sf-11`, `r03-g22-sf-12`) an independent exhaustive
  check agrees with the solver: valid, shortest equal to the edit count, one solved state. **Evidence:**
  `PuzzleValidator.certify` (uniqueness `.goal`, `maxLength` the level budget).
- **SC-R03G2202-008**: 3 of 3 counterexamples are reported exactly as written; 24 of 24 R03-G22-01 pinned values (ten
  level fingerprints, two readout hashes, nine judgement digests, the play-script chain and the two validator explored
  counts) are unchanged; R03-G22-01's 10 source and test files are byte-identical and VisualCore is unchanged.
  **Evidence:** the counterexample tests, the 24 values that the `checkPin` call sites of `MoireObservatoryCoreTests`
  evaluate (`host-core`), `g2201-unchanged`, `vc-unchanged` and `api`.
- **SC-R03G2202-009**: The documented-declarations count of the module goes from 117 to exactly 146 with 0
  undocumented, and `check_documented_api.py` passes on the module. **Evidence:** `documented-decls-before`,
  `documented-decls`, `documented-api`; the model's `api.py`.

## Model predictions

An independent Python model was built on 2026-12-26 for this specify step (`run_all.py` with `rules.py`, `levels.py`,
`pins.py`, `search.py`, `solver.py`, `gen.py`, `cx.py`, `replay.py`, `report.py` and `api.py`; runnable as
`VC_REPO=<repo> python3 run_all.py` from any directory in a few seconds; kept with the lead's private scripts, never
committed). It never imports repository code: its rules were written from the rule text of R03-G22-01 (decisions
1 … 8) and the committed `violations`, `moves`, `applied`, readout text, judgement digest and play; only `pins.py` and
`api.py` read committed files (the pinned literals and the declaration lines). Before use it reproduces all 24 pinned
values of `MoireObservatoryCoreTests`: the ten level fingerprints (`09694b5c…` for fx-small), both readout hashes
(`f2ef54a9…`, `299b1590…`), the nine judgement digests, the 91-action play-script chain `14526eac…` and the validator's
explored counts 768 and 768. Its constraint form agrees with the physical judgement on all 11,896 full vectors of the
24 small levels (the violated constraint equals the judgement's kind) and is sound on all 3,456 of their proper
prefixes; all 11,896 settings are reachable from the starts. The solver model transcribes `ProductSearch.run` (the
budget checked, the work counted and the prefix judged on every node, the root included), the unit-cost overload
(`CheapestSolution`'s keep rule over 0/1 rows, one step per changed entry), the contrast order and
`RefutationChecker.verify` (size pass, tiling, judgements); its counts agree with a plain enumeration and with a
breadth-first walk on all 24 small levels, and its certificates prove their counts. Edits are written `l<k> r<v>`
(rotation) and `l<k> o<v>` (offset); settings as lines `r/o,r/o,…`; dead ends by constraint (0 missing, 1 forbidden,
2 strays). Prediction digest of the whole model output:
`f980bb4e28a0dd794d6975cf0a364118fa0b5e57c2179eade43b9b6122316193`
(two agreeing runs).

| Level | Verdict | Edits / budget | Solutions | Work / node bound / whole tree | Certificate entries (dead ends) | Target (judgement) | Witness edits | Contrast |
|---|---|---|---|---|---|---|---|---|
| `r03-g22-fx-small` | solved | 4 / 6 | 1 | 353 / 353 / 993 | 272 (0: 264, 1: 1, 2: 6) | `2/1,0/1,2/1` (`solved:2`) | l1 r0, l1 o1, l2 r2, l2 o1 | l1 r1, `missing:5.2` |
| `r03-g22-cx-parity` | unsolvable | — / 3 | 0 | 1 / 25 / 25 | 1 (0: 1) | — | — | — |
| `r03-g22-cx-forbidden` | unsolvable | — / 3 | 0 | 25 / 25 / 25 | 16 (0: 8, 1: 8) | — | — | — |
| `r03-g22-cx-strays` | unsolvable | — / 3 | 0 | 25 / 25 / 25 | 16 (0: 8, 2: 8) | — | — | — |
| `r03-g22-pair` | solved | 2 / 4 | 2 | 41 / 41 / 41 | 32 (0: 29, 2: 1) | `3/2,1/0` (`solved:1`) | l1 r1, l1 o0 | l1 r0, `missing:2.4` |
| `r03-g22-trio` | solved | 4 / 8 | 3 | 177 / 417 / 1,185 | 141 (0: 138) | `2/0,2/2,6/1` (`solved:0`) | l1 r2, l1 o2, l2 r6, l2 o1 | l1 r0, `missing:8.2` |
| `r03-g22-quad` | solved | 3 / 8 | 2 | 73 / 353 / 993 | 55 (0: 52, 2: 1) | `5/0,0/2,0/0,3/0` (`solved:2`) | l1 r0, l3 r3, l3 o0 | l1 r1, `missing:4.0` |
| `r03-g22-locked` | solved | 1 / 3 | 1 | 49 / 49 / 49 | 40 (0: 39) | `4/2,5/0,0/1` (`solved:0`) | l2 r0 | l2 r1, `missing:4.4` |
| `r03-g22-wide` | solved | 5 / 40 | 36 | 1,345 / 27,417 / 605,721 | 1,066 (0: 1,030) | `1/1,3/1,7/1,1/3` (`solved:0`) | l0 r1, l0 o1, l2 o1, l3 r1, l3 o3 | l0 r0, `missing:2.3` |
| `r03-g22-tight` | solved | 1 / 1 | 2 | 41 / 41 / 41 | 32 (0: 24, 1: 1, 2: 5) | `1/0,2/3` (`solved:0`) | l1 o3 | l1 r0, `strays:1` |
| `r03-g22-fx-b3` (data-only) | solved | 4 / 3 | 1 | 353 / 353 / 993 | as fx-small | as fx-small | as fx-small | as fx-small |
| `r03-g22-cx-flag` (data-only) | solved | 1 / 3 | 1 | 49 / 49 / 49 | 40 (0: 39) | `4/2,5/0,0/1` (`solved:0`) | l2 r0 | l2 r1, `missing:4.4` |
| `r03-g22-cx-ring` (data-only) | solved | 1 / 1 | 5 | 33 / 33 / 33 | 24 (0: 16, 1: 3) | `4/0,4/0` (`solved:3`) | l0 r4 | l0 r0, `missing:1.0` |
| `r03-g22-worst` (data-only) | unsolvable | — / 40 | 0 | 32,761 / 32,761 / 6,324,921 | 27,496 (0: 23,400, 2: 4,096) | — | — | — |

Every witness within its budget replays through the play to `solved`; `r03-g22-fx-b3`'s fourth edit is refused
(`budgetExhausted`) and `r03-g22-cx-flag`'s commit ends `impossible`. On every fixture with witness + 1 ≤ budget that
is not flagged the play's commit after the contrast reports the contrast's reason. All three flagged R03-G22-01
fixtures are proven honest (count 0). Budget boundaries pinned by the tests: fx-small 352 / 353 and 1, trio 176 / 177,
cx-forbidden 24 / 25, wide 1,344 / 1,345 (`solved` at 1,345), worst 32,760 / 32,761 (`unsolvable` at 32,761). The work
equals the node bound on 17 of the 26 levels above and the seeded levels (fx-small, cx-forbidden, cx-strays, pair,
locked, tight, fx-b3, cx-flag, cx-ring, worst, sf-01, sf-03, sf-04, sf-05, sf-06, sf-08, sf-11) and equals the whole
tree on 10 (cx-forbidden, cx-strays, pair, locked, tight, cx-flag, cx-ring, sf-01, sf-08, sf-11: one free layer and a
live root). "Work equals whole tree" therefore does **not** hold in general: with two or more free layers, p − 1 of the
p offsets of every decided layer are dead ends. A sweep of 300 random draws (seed 22020: sky 2 … 12, 2 … 4 layers of
period 2 … 6, 1 … 3 targets; 298 valid) never exceeds the node bound (largest work 30,697; equal to the bound on 57).
Data-only fingerprints (model): fx-b3 `1652acc2d12fa385a2e853f548f66c62292177d5979a2305c4bb8888fb8d671a`, cx-flag
`ffed223fd1ba7784d01da36211c6aca2b4877708ed4b5ad9e21dc0fdd791c00c` (flag true), cx-ring
`d9cbf271e3441d8a2bc0d030e11d85c9a501a87138cd6fa879a90cf85f7c7f7b`, worst
`01dd7b1ca367548d39188c29f151951e47538701167e1068ccc9e0eb4def5581`. `r03-g22-worst`: sky 12 × 12, layers (6, 0, 0)
(6, 1, 0) (6, 2, 0) (6, 3, 0) as (period, rotation, offset), none locked, target 6.6, no forbidden point, allowance
0, budget 40; start `strays:3`.

**Budget versus tree (the level limits).** 4 free layers of period 6: 5,308,416 settings, an unpruned whole tree of
6,324,921 nodes, a node bound of 32,761 under the committed constraint form; the proposed default 40,000 is 1.22 times
the bound; the certificate limit 65,536 exceeds every finished search's entries (at most the work).

**Tampered certificates (fx-small, 272 entries; entry 0 is the dead end `0 0` by constraint 0 (l1 rotation 0, offset
0 misses a target); entry 1 is the first full-vector dead end; the first solution is entry 10):** entry 5 removed →
`gap(entry: 5)`; entry 1 relabelled a solution → `notSolved(entry: 1)`; solution 10 relabelled a dead end of
constraint 1 → `notViolated(entry: 10)`; entry 0 relabelled constraint 2 → `notViolated(entry: 0)` (a proper prefix
never violates constraint 2); entry 0 relabelled a solution → `.size` (`size("setting")`, the size pass runs before
the judgements); domain sizes 8 per variable → `.size`, before any entry.

**Seeded small levels** `r03-g22-sf-01` … `-12` (seed 2202, R03-G22-01's test LCG; sky 3 … 8 × 3 … 8, 2 … 3 layers of
period 2 … 5, rotations and offsets drawn, each layer locked with chance 1/3 (never all), 1 … 3 targets and 0 … 2
forbidden points drawn and kept distinct, allowance 0 … 3; drawn in order and kept while valid under R03-G22-01, at
most 4,096 settings and their kind under the quota 3 unsolvable, 3 unique, 6 several; an unsolvable draw counts only
when its root is live, so a search refutes it rather than a locked layer alone; 353 draws; budget = witness edits +
0 … 2, or 1 … 6 for an unsolvable level, which is flagged `certifiedImpossible`). Data: sky W × H, periods p, start
setting, locked layers, targets T, forbidden F, allowance a, budget b. The tests hold the literals.

| Level | Data | Result |
|---|---|---|
| `r03-g22-sf-01` | 3x5 p 3,3,2 start 5/0,4/2,3/1 lock 1,2 T 1.1 F - a0 b1 flagged | unsolvable; work 33; 24 entries (0: 16, 2: 8); proves 0 |
| `r03-g22-sf-02` | 5x5 p 3,4 start 5/2,1/0 lock - T 2.2 4.2 F 0.4 a1 b5 | solved 3 (l0 r4, l0 o1, l1 o2); 2 sol; work 73; 55 entries; `solved:1`; contrast l0 r0 `missing:4.2` |
| `r03-g22-sf-03` | 4x3 p 2,4,5 start 7/1,5/2,1/2 lock 0 T 1.1 F - a0 b2 | solved 1 (l1 r2); 61 sol; work 425; 344 entries; `solved:0`; contrast l1 r0 `missing:1.1` |
| `r03-g22-sf-04` | 6x4 p 3,4 start 2/1,1/0 lock - T 4.1 F 2.0 5.2 a3 b2 | solved 1 (l1 r0); 54 sol; work 353; 272 entries; `solved:1`; contrast l0 r0 `missing:4.1` |
| `r03-g22-sf-05` | 3x4 p 2,5,3 start 0/1,6/1,6/0 lock 2 T 0.0 F - a3 b2 | solved 2 (l0 o0, l1 o0); 64 sol; work 409; 328 entries; `solved:1`; contrast l0 o1 `missing:0.0` (skips l0 r1 … r7) |
| `r03-g22-sf-06` | 6x3 p 4,3 start 3/0,0/0 lock - T 4.2 F - a2 b2 | solved 1 (l1 o2); 63 sol; work 297; 216 entries; `solved:1`; contrast l0 r1 `missing:4.2` (skips l0 r0, `solved:2`) |
| `r03-g22-sf-07` | 8x6 p 4,5 start 4/0,0/2 lock - T 1.0 5.4 7.5 F 6.0 a2 b5 flagged | unsolvable; work 137; 110 entries (0: 110); proves 0 |
| `r03-g22-sf-08` | 5x8 p 4,3 start 5/3,7/0 lock 1 T 3.3 F 2.4 2.6 a1 b1 | solved 1 (l0 r3); 2 sol; work 41; 32 entries; `solved:1`; contrast l0 r0 `missing:3.3` |
| `r03-g22-sf-09` | 8x4 p 4,3 start 1/1,5/2 lock - T 5.0 7.0 7.1 F 2.1 a0 b5 flagged | unsolvable; work 41; 32 entries (0: 32); proves 0 |
| `r03-g22-sf-10` | 7x8 p 5,4 start 3/2,0/1 lock - T 4.1 3.6 F 4.2 2.3 a1 b6 | solved 4 (l0 r4, l0 o4, l1 r2, l1 o3); 1 sol; work 89; 71 entries; `solved:1`; contrast l0 r0 `missing:4.1` |
| `r03-g22-sf-11` | 4x3 p 2,5 start 5/0,3/0 lock 0 T 0.0 2.2 F - a1 b1 | solved 1 (l1 r6); 1 sol; work 49; 40 entries; `solved:0`; contrast l1 r0 `missing:2.2` |
| `r03-g22-sf-12` | 4x3 p 4,3 start 7/0,7/2 lock - T 3.0 0.1 F 2.0 1.2 a0 b6 | solved 4 (l0 r6, l0 o3, l1 r0, l1 o0); 1 sol; work 73; 55 entries; `solved:0`; contrast l0 r0 `missing:3.0` |

Explored counts an exhaustive validator would report within the level budget (model): fx-small 768, locked 40, sf-10
1,280, sf-11 12, sf-12 768.

**Replay list on fx-small** (budget 6, start `2/1,7/0,5/3`; the model's digest
`12dd59bc88311f93ea731626db0b3416653ae08fe5d29d2e5d91b13cf7b490b0` is pinned only after two agreeing host runs; action 7
with rotation 4 gives `52409c877f477b164bb2dfc8faba768f771afd101ac77bc6df3766275317d43c`; the empty list gives the
start fingerprint's chain `1fb6443b34a1bf02e28922b0666ecc9a2da87496abfc1bfb4b297a24797ecc2b`; the witness's own 5
actions give `e6b6ed959c02deb18b9049f3e88d3215fbca09a6bfa24bcf6e46c60074b65170`):

| # | Action | Expected |
|---|---|---|
| 1 | undo t0 | nothingToUndo |
| 2 | redo t0 | nothingToRedo |
| 3 | setRotation l3 0 t1 | unknownLayer (cue shakeDial) |
| 4 | setOffset l1 3 t1 | valueOutOfRange (cue shakeDial) |
| 5 | setRotation l0 0 t1 | lockedLayer (cue lockDial) |
| 6 | setRotation l1 7 t1 | unchanged |
| 7 | setRotation l1 0 t1 | accepted, 1 edit (`2/1,0/0,5/3`) |
| 8 | setOffset l1 1 t1 | staleTick |
| 9 | commit t2 | failedCommit `missing:5.2`, 1 edit |
| 10 – 12 | setOffset l1 1 t3, setRotation l2 2 t4, setOffset l2 1 t5 | accepted, 2, 3, 4 edits: the witness target (`2/1,0/1,2/1`, `solved:2`), not committed |
| 13 | setRotation l1 1 t6 | accepted, 5 edits: the contrast setting `2/1,1/1,2/1` |
| 14 | commit t7 | failedCommit `missing:5.2` (the contrast's reason) |
| 15 | undo t8 | 4 edits, the target |
| 16 | redo t9 | 5 edits, the contrast setting |
| 17 | setRotation l1 0 t10 | accepted, 6 edits, the target again |
| 18 | setRotation l1 1 t11 | budgetExhausted (cue flashBudget) |
| 19 | restart t12 | 0 edits, the start |
| 20 | undo t13 | 6 edits, the target |
| 21 | commit t14 | solved |
| 22 | setRotation l1 1 t15 | levelEnded |

## Replay, invalid actions, UI and limits

- **Replay strategy:** the solver is a pure function of level, start and budget. The replay digest is the shared chain
  of the play's fingerprints (the setting line, the edits, the outcome and the level fingerprint; not the tick), pinned
  on the host and both simulators under the RECORD rule, so it is equal across process launches. Tests are short:
  every replay is at most 22 actions, and no replay or search runs longer than the node bound allows; any wider claim
  (every valid level decided within 40,000 nodes) is bounded by arithmetic, not by a long run.
- **Invalid input:** an invalid request is refused with a typed error and nothing is computed: `MoireSolverError.budget`
  (budget outside 1 … 100,000,000; checked first) and `.start("board")` (a start that is not a board), reason code
  `r3-g22.solver`. The certificate checker refuses with the shared `RefutationError` (`.size` for domain sizes that
  differ from the level's, before any entry; then `gap`, `overlap`, `incomplete`, `notViolated`, `notSolved`). Invalid
  play actions keep R03-G22-01's nine typed rejections and cues (`levelEnded`, `staleTick`, `unknownLayer`,
  `valueOutOfRange`, `lockedLayer`, `unchanged`, `budgetExhausted`, `nothingToUndo`, `nothingToRedo`;
  `MoireObservatoryPlay.swift:56 … 98`); the replay digest records the unchanged state after each one.
- **Impossible states:** a start that is not a board is refused before any work. The following cannot occur on valid
  input; each row gives its argument and the test that will assert it (names proposed):

| # | Cannot occur | Argument | Asserting test |
|---|---|---|---|
| 1 | a `stranded` solver result (solutions exist, none reachable) | an edit sets any free dial to any other value, so every board reaches every other | `everySettingIsReachableSoNoStrandedResult`: breadth-first reach of all settings of the 24 small levels (11,896) |
| 2 | a kept target that `physicalJudge` does not solve | `firstViolation` on a full vector is nil exactly when `physicalJudge` is `solved` (R03-G22-01); if it failed, the answer is `undecided(work: 0)`, never a wrong witness | `fullVectorJudgementAgreesWithThePhysicalSky` (11,896 vectors; the violated constraint equals the judgement's kind) |
| 3 | a nil outcome of the unit-cost search, or a refusal of the shared search other than its budget (`domain`, `variables`, `keepLimit`) | sizes are 8 and p ≥ 2, the start is a board (values inside their domains), at most 8 ≤ 64 variables, keep limit 65,536 ≥ 0 | `sharedSearchNeverRefusesBeyondTheBudget` (all 26 model levels; nothing but `.budget` reaches the error mapping and no outcome is nil) |
| 4 | `undecided` at the default budget, or a finished search without its certificate | work ≤ node bound ≤ 32,761 < 40,000 ≤ 65,536 (one offset per rotation lights a target) | `workNeverExceedsTheNodeBound` (every test level; `worst` attains 32,761) |
| 5 | a solution the keeper refuses, so a solvable level has no best | every solution is a full vector inside its domains and the unit rows have one entry per value | the same test as row 3: `best` is non-nil exactly when the solution count is above 0 |
| 6 | a contrast reason `solved` or `impossible` | `PuzzleContrast` takes only non-nil reasons and the reason is `physicalJudge`, which never says `impossible` | `contrastCommitGivesTheContrastReason` over every contrast |
| 7 | a witness edit of a locked layer, or more edits than changed dials | locked layers are not variables; one edit per changed variable | `witnessesNeverEditALockedLayerAndCountTheirChanges` |
| 8 | `layerID` nil in `actions(for:in:)` | the target is a board: layers 0 … n − 1 | `everyWitnessListsItsActionsAndVerifies` (n + 1 actions per witness) |
| 9 | the no-violation branch of `violations` for a prefix longer than the variables or with a value outside its domain (`:481 … 482`) | `ProductSearch` builds only prefixes of at most 8 entries inside their domains | `certificateEntriesStayInsideTheDomains` (every entry of every kept certificate) |
| 10 | constraint 1 or 2 on a proper prefix | the committed form sets only flag 0 below a full prefix (`:491 … 497`) | the same test: every proper-prefix dead end carries constraint 0 |
| 11 | `trivial` from a level's own start | the loader refuses a solving start (`startSolved`) | `levelStartsAreNeverTrivial` (all 26 model levels) |

- **UI behaviour:** none in this feature. Hints (R03-G22-07) will use the witness and the contrast; the tutorial's
  "solver witness at quarter speed" (round3.md storyboard) will replay `actions(for:in:)`. No shader, touch or
  accessibility surface exists here: geometry belongs to R03-G22-04, the GLSL signature to R03-G22-05, touch to
  R03-G22-06, VoiceOver, Dynamic Type and Reduce Motion to R03-G22-07, the shader regression to R03-G22-09, and the
  system accessibility audits to the device campaign.
- **Code-only art acceptance:** this feature adds no renderer or UI change and draws nothing. Actual screenshots
  captured from the GL renderer, never mockups, start with the game's visual gates, the scene compiler and the GLSL
  look (R03-G22-04 and R03-G22-05), as code-only procedural art (the archived "shimmering 3D grid volumes and projected
  moiré fringes", round3.md line 23491); the solver only supplies their witnesses.
- **Limits:** default work budget 40,000 nodes (proposal), maximum 100,000,000; certificates up to 65,536 entries; at
  most 8 variables per search; at most 32,761 nodes for any valid level; every test class runs in under 30 seconds
  locally (measured, not asserted).

## Counterexamples (real cases the solver must catch)

All three were checked by the independent model's enumeration of every setting on 2026-12-26; the tests repeat them.

1. **A layer is decided only when both its dials are.** `r03-g22-fx-small` (R03-G22-01's certified fixture; 768
   settings): the committed form leaves the prefix `0` (l1 rotation 0, offset undecided) undecided and violates
   nothing, because only locked l0 is decided and it lights both targets. A judge that called a free layer decided
   once its rotation was set, reading its offset from the stored start (0), would cut `0` as a dead end (l1 with
   rotation 0 and offset 0 misses 5.2), and with it the only solution: it reports `unsolvable` after 42 nodes. Of the
   six solvable small fixed levels it gets 5 wrong (all but `r03-g22-locked`). A judge that read every undecided dial
   from the start and judged the whole sky ends at the root (`unsolvable`, work 1) on all nine; a judge that also
   reported a forbidden point lit by every decided layer on a proper prefix ends fx-small, quad and tight at the root.
   The solver must return `solved` in 4 edits (l1 r0, l1 o1, l2 r2, l2 o1; 1 solution, work 353, 272 certificate
   entries) with contrast l1 rotation 1, `missing:5.2`.
2. **A dishonest impossibility flag.** `r03-g22-cx-flag` (data-only; 40 settings): the data of `r03-g22-locked` with
   `certifiedImpossible` true (model fingerprint `ffed223f…`). The play's commit after the witness says `impossible`,
   but the physical search must return `solved` in 1 edit (l2 rotation 0, `solved:0`; 1 solution, work 49, 40
   certificate entries proving 1) with `contradictsFlag` true and `verify` false, so that R03-G22-03 refuses the level.
   A solver that judged full vectors with `judge` instead of `physicalJudge` would report `unsolvable`. Its honest
   twins `r03-g22-cx-parity` (every setting `missing:2.2`; the root is a dead end), `r03-g22-cx-forbidden` (8
   `forbidden:0.1`, 8 `missing:2.3`) and `r03-g22-cx-strays` (8 `missing:3.1`, 6 `strays:1`, 2 `strays:5`) return
   `unsolvable` with 1-, 16- and 16-entry certificates that the checker accepts with count 0.
3. **An edit is one dial change, not a number of ring steps.** `r03-g22-cx-ring` (data-only, a model draw: seed 4,
   draw 156 of the seeded generator; sky 4 × 6, layers (3, 1, 0) (2, 4, 0), l1 locked, target 1.0, forbidden 3.2,
   allowance 3, budget 1; 24 settings, 5 solving; start `1/0,4/0` `missing:1.0`; valid under R03-G22-01, fingerprint
   `d9cbf271…`). The solver must return `solved` in 1 edit (l0 rotation 4, target `4/0,4/0`, `solved:3`; work 33, 24
   certificate entries) with contrast l0 rotation 0, `missing:1.0`. The ring-and-line `CheapestDialSearch.run` with
   rings prices rotation 1 → 4 as 3 steps and keeps `0/2,4/0` instead (l0 rotation 0 and l0 offset 2, ring cost 2, 2
   edits), a witness one edit longer than the minimum that the play refuses at its second edit (`budgetExhausted`,
   budget 1). The fewest edits equal the breadth-first count (1) only with 0/1 rows.

## Rejection as a duplicate

The feature is rejected in any of these cases:

- `MoireObservatoryCore` already has a solver;
- it would add a second search, certificate, cheapest-solution keeper, contrast loop, fingerprint chain, replay loop or
  breadth-first loop beside the shared pieces, a hand composition of `ProductSearch` and `CheapestSolution` beside the
  committed unit-cost overload, or a private copy of `CheapestDialSearch.run`;
- it would add a second judgement, lighting rule, decided-layer rule, collision or swept-segment test beside the sky's
  `firstViolation`, `violates`, `physicalJudge`, `moves` and `applied`, or a judgement memo beside the committed
  constraint form;
- it would copy Phase Garden's solver or replay bodies instead of composing the shared steps (both games call the
  same overload; only the typed glue differs, clarify Q2).

None of these holds (checked 2026-12-26: `MoireObservatoryCore` holds the level, sky, play and puzzle only; no type
named `MoireObservatorySolver`, `MoireSolverError`, `MoireSolverResult`, `MoireWitness`, `MoireContrast` or
`MoireObservatoryReplay` exists under `Packages/`, and no `isBoard` exists in the module; the unit-cost overload is
committed and called by Phase Garden only).

## Exit gates

- Specify, clarify, plan, checklist, tasks, analyze, implement and converge run with their skills.
- Run-checks of the gate (argument lists only, each through `python3 scripts/migration_ledger.py run-check --gate
  R03-G22-02 --name <name> -- <argv>`; plan.md gives the final argv; the table names every one of them):

| Check | Command (argv) | Expected |
|---|---|---|
| `baseline` | `git diff --exit-code --stat 2234da195 -- Packages/ExperiencesRound03/MoireObservatory` | before any edit: the module unchanged since its last commit |
| `baseline-head` | `git diff --exit-code --stat 27c0aa878 HEAD -- Packages/ExperiencesRound03/MoireObservatory Packages/VisualCore/Sources/VisualCoreSimulation` | inputs unchanged since the clarify commit (moved at plan from the specify commit `a3b068ee9`) |
| `documented-decls-before` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2202-mo-api.txt --update` (before any edit) | `public declarations: 117; undocumented: 0` |
| `build` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests` | exit 0 |
| `host-core`, `host-core-r2`, `host-core-r3` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatoryCoreTests` | runs 1 and 2 print the RECORD digest and exit 0; the pin only if both agree; run 3 passes with it |
| `probe` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySolverProbeTests` | the eight `PROBE` lines of FR-R03G2202-010 |
| `pin-set` | `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' -- Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryReplayTests.swift` | exit 0 and the file listed (no RECORD left) |
| `g2201-unchanged` | `git diff --exit-code --stat 2234da195 -- Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryLevel.swift Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPlay.swift Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryPuzzle.swift Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySky.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryCounterexampleTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryLevelTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPlayTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryPuzzleTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySkyTests.swift Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryTestFixtures.swift` | byte-identical |
| `no-hand-composition` | `git grep --no-index -L 'CheapestSolution(' -- Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift` | exit 0 and the file listed (the solver builds no keeper of its own; FR-R03G2202-001) |
| `documented-decls` | `python3 scripts/check_public_api.py --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2202-mo-api.txt --update` | `public declarations: 146; undocumented: 0` |
| `documented-api` | `python3 scripts/check_documented_api.py --sources Packages/ExperiencesRound03/MoireObservatory` | exit 0 |
| `api` | `python3 scripts/check_public_api.py` | PASS; the rule: this gate adds or removes no baseline line ("public declarations: 6512" today; 6513 once R03-G17-04's `MeshOutline.hueGlyph` lift lands; the tick names it) |
| `vc-unchanged` | `git diff --exit-code --stat 27c0aa878 --` the VisualCoreMath, VisualCoreParameters and VisualCoreSimulation sources and their three test targets (plan row 17; narrowed at plan 2026-12-26 because R03-G17-04 may land a VisualCoreScenes lift meanwhile; `VisualCoreParametersTests` added at analyze) | byte-identical |
| `no-judgement-memo` | `git grep --no-index -L BlockJudgementMemo -- Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift` | exit 0, file listed (clarify Q13; added at plan) |
| `type-check-scan` | `timeout 540 swift build --package-path Packages/ExperiencesRound03 --build-tests --scratch-path .build-typecheck -Xswiftc -Xfrontend -Xswiftc -warn-long-expression-type-checking=100` | no warning in a new file |
| `core-27`, `core-26` | `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryCoreTests --result-name r03-g22-02-core-27` (and `sim-26.5`, `r03-g22-02-core-26`) | pass, with the pinned replay digest; run as a parallel pair |
| `reference-1` | `python3 scripts/release_check.py --only reference-engine-xcframework reference-build-projectm-ios-sim reference-clean` | exit 0; the round-three solver-gate standard (§Lessons), alone |
| `reference-2` | `python3 scripts/release_check.py --only reference-test-anglerendering-ios27 reference-test-anglerendering-ios26 projectm-reference-ios27 projectm-reference-ios26` | exit 0; alone |
| `docs` | `python3 scripts/validate_docs.py` | exit 0 |
| `script-tests-a`, `script-tests-b`, `script-tests-c` | `python3 scripts/test_scripts.py -k '__main__.[A-L]*'` (and `'__main__.[M-Z]*'`, `'tool_tests_*'`) | exit 0 |
| `ci-read` | `gh run list --workflow ci.yml --branch main --limit 3` | after the pushes; never `gh run watch` on a queued run; a failure is fixed before the next gate |
| `ci-mirror-c` | `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter` with group c's committed filter as one argument, read from `ci.yml` at run time (13 names at `ci.yml:312` today; 12 once R03-G17-04 moves `PhotonOrchard` to group a) | within 540 s; a warning above 432 s; `ci.yml` is edited only past 459 s, then by the group move of §Lessons, followed by `ci-mirror-d` and the next free `ci-mirror-c-rN` |
| `catalog` | `python3 scripts/build_catalog.py --check` | last |

- Every R03-G22-01 pin is unchanged and its files are byte-identical; the new suites pass on the host and both
  simulators.
- The gate is sealed and recorded, README.md and `docs/automatedtesting.md` updated with the record.

## Proposed files (not yet built)

- `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift`: the search over the committed
  unit-cost `CheapestDialSearch.run`, the witness, the contrast, the results, the errors, and
  `MoireObservatoryPuzzle.isBoard(_:)` in an additive extension (FR-R03G2202-007), so R03-G22-01's files stay unedited.
- `Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatoryReplay.swift`: the replay digest, the witness
  actions, the witness and certificate checkers, and the R03-F07 parts.
- `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySolverTests.swift`: the level table, budget
  boundaries, refusals, certificates and tampering, contrasts, counterexamples, validator agreement, the node bound
  and the cannot-fire table (the data-only levels and the 12 seeded levels as literals).
- `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryReplayTests.swift`: the 22-action list, its
  pinned digest with the non-failing RECORD helper, the variant, empty and witness digests, witness actions and
  verification.
- `Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatorySolverProbeTests.swift`: the non-failing
  probe suite `MoireObservatorySolverProbeTests` (FR-R03G2202-010).
- No edit to any `Package.swift` (the targets exist), to any VisualCore file or to any R03-G22-01 file.
  `.github/workflows/ci.yml` is not edited (Moire Observatory is in group c) unless `ci-mirror-c` exceeds 459 s, and
  then only by the group move of §Lessons (CI group c).
- `README.md` and `docs/automatedtesting.md`: the new files and tests, updated with the gate record.

## Assumptions

- Every decision of §Clarifications is an autonomous assumption under the owner's standing delegation (the safest
  well-supported option, recorded); the clarify session of 2026-12-26 answered the five open points.
- Curriculum caps, such as the solver depth per world (the source caps it at 14 … 50 moves, round3.md lines
  23495 … 23504, above the level budget's 40) and the budget slack, are R03-G22-03's rules, not solver limits.
- The model values above are predictions; the tests that pin them are written in this feature and are the only
  evidence. While a pin reads "RECORD", a non-failing helper prints its value (`PROBE replay-digest <hex>`) and the test
  passes; the value is written in after two agreeing exit-0 host runs, then compared on every run, and a sealed gate
  never holds "RECORD" (`pin-set`).
- **Traceability to R03-G22-01** (pass; ledger revision `2ba888512`, recorded by `329a7ab61`, module last changed in
  `2234da195`):

| R03-G22-01 item | Used here as |
|---|---|
| decision 8, constraint form (`MoireObservatorySky.swift:27 … 33`, `firstViolation` `:275`, `violates` `:285`) | the search's dead-end judge and the certificate checker's dead-end test |
| `domainSizes` `:248`, `setting(_:values:)` `:262` | the variables and the full-vector setting |
| `physicalJudge` `:189`, `judge` `:180` | the target re-judgement and contrast reason; `judge` only through the play's commit |
| `moves` `:199`, `applied` `:219`, `MoireObservatoryPuzzle` (`MoireObservatoryPuzzle.swift:17`) | the contrast order, the puzzle replay of a witness, `PuzzleValidator` agreement |
| `layerID` `:292`, `MoireObservatoryAction` (`MoireObservatoryPlay.swift:30`) | the witness actions |
| `MoireObservatoryPlay.apply` `:209`, `fingerprint` `:193` | the witness play and the replay digest |
| `ActionRejected` (`:54 … 110`) | the nine refusal reasons of the replay list |
| `certifiedImpossible` (not checked at load, `MoireObservatoryLevel.swift:17 … 18`) | proven or contradicted by the search (`contradictsFlag`) |
| the ten fixed levels and 24 pins (`MoireObservatoryTestFixtures.swift`, the four pinned test files) | the model's reproduction and SC-R03G2202-008 |
| FR-R03G2201-010 (the puzzle contract for R03-G22-02 … 03, `MoireObservatoryPuzzle.swift:1 … 4`) | fulfilled: the solver certifies levels through it |

  It builds also on R03-G03-02 (the shared search, certificate and chain), R03-G06-02 (the shared replay loop),
  R03-G07-02 (the shared keeper and contrast search), R03-G11-02 and R03-G21-02 (the unit-cost search-and-keep step),
  R03-F07 and R02-F23 (witness shape and validator), all pass. Its shape follows the prior two completions of this
  phase: R03-G21-02 (Phase Garden) and R03-G20-02 (Time-Lock Labyrinth).
- **Source provenance:** `docs/archive/planning/rounds/round3.md` lines 23468–24532 (the Moire Observatory design from
  line 23468, "Rotate layered lattices until interference reveals hidden constellation points"; the state model at
  line 23475; the win predicate at 23477; the solver basis "bounded integer-frequency enumeration + adaptive
  swept-segment collision" at 23479; the R03-G22-02 prompt at line 23623) and line 1089 (the cross-round notes);
  `docs/catalog/experience-catalog.json` (R03-G22); Auto-Creator.md §9.1, the R03-G22 card (line 1908).

## Open points for clarify

None. The five open points of the specify draft were answered in the clarify session of 2026-12-26.
