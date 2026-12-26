# Requirements Quality Checklist: R03-G22-02 — Moire Observatory solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G22-02: completeness, clarity and consistency of the search over
the committed unit-cost `CheapestDialSearch.run` (no VisualCore change, no lift, no install window for VisualCore);
two variables per free layer with the committed constraint form, the node bound 32,761 against the whole tree of
6,324,921 and the default budget 40,000; soundness of pruning; witness minimality and order; the certificate and its
independent checker (the worst level's 27,496-entry certificate counted, not checked); the contrast and its skip rule;
board and refusal order; `undecided` and the absent `stranded` result; the replay digest under the RECORD rule and its
`pin-set` absence check; the three counterexamples; `r03-g22-fx-b3`, `r03-g22-wide` and `r03-g22-worst` with the
clarify fallback; trivial starts; reasons that cannot fire; determinism, memory, performance, the 30 s test bound, the
probe's worst search in every run and the CI group c budget; runs on iOS 27.2 and 26.5; documented-decls 117 → 146;
GLSL ES 3.00, UI, UX and accessibility (out of scope); licensing, originality, paid content, privacy and no
advertising; testing and evidence.

**Created**: 2026-12-26
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-26
under the owner's standing delegation; where an item failed, the specification, plan, research, data model, contract
or quickstart was corrected first and the correction is named in the item. A checked box is never evidence of a
property: each property is proven by an exact command exit in quickstart.md and its run-check record. Evidence types of
this gate: command exit (host `swift test`, the scans, the `git diff` and `git grep` checks, the simulator package runs
`core-27` and `core-26`, counted by their run-check exit); independent replay proof (the g2202 model and its
prediction digest, the plain enumeration and breadth-first reach through R03-G22-01's `IndependentSky`, the shared
certificate checker, `PuzzleValidator`); source hash (`baseline`, `baseline-head`, `g2201-unchanged`, `vc-unchanged`);
simulator xcresult bundles of the two package runs (`r03-g22-02-core-27`, `-core-26`; never committed). Later-gate
evidence, named and not claimed here: app or UI xcresult bundles (X-R03-G22 and the scene gates), final render
screenshots (R03-G22-04/05) and signed device samples (the device campaign after ImplementationLock-100).

## Requirement Completeness

- [x] CHK001 Are the search variables and values named exactly (`domainSizes`: per free layer ascending its rotation,
  8 values, then its offset, p values; 2 … 8 variables; locked layers at their stored dials and never variables;
  variable 2q the start's rotation of free layer q and 2q + 1 its offset, read from a board)? [Completeness, Spec Q1,
  data-model.md Search entry vector] Evidence: command exit (`host-core`, `workNeverExceedsTheNodeBound` reads
  `sizes` = `domainSizes`).
- [x] CHK002 Is the constraint form stated as committed: `firstViolation` on every node, the root included; a free
  layer decided only when both its dials are in the prefix; a proper prefix violates only constraint 0; a full prefix
  judged by the whole sky, nil exactly when `physicalJudge` is `solved`? [Completeness, Spec Q2, FR-R03G2202-002,
  Counterexample 1] Evidence: independent replay proof (the model agrees on 11,896 full vectors and is sound on 3,456
  proper prefixes; `fullVectorJudgementAgreesWithThePhysicalSky`).
- [x] CHK003 Is the node bound argued, not asserted: one offset of 0 … p − 1 lights a given target for a given
  rotation, so at most 8^k prefixes survive k decided free layers, giving 1 + Σ 8^k · 8 · (1 + p_(k+1)) = 32,761 at
  the level limits against an unpruned tree of 6,324,921, attained by `r03-g22-worst`? [Completeness, Spec Canonical
  overrides Search shape, FR-R03G2202-002, research S2] Pass: 1 + 8·7 + 64·8·7 + 512·8·7 = 32,761 recomputed
  2026-12-26. Evidence: command exit (`defaultsCoverTheNodeBound`, `worstLevelAttainsTheNodeBound`).
- [x] CHK004 Is every result kind defined with its order (shared refusal → `.budget` or `undecided(work: 0)`; nil
  outcome → `undecided(work: 0)`; unfinished → `undecided`; no best → `unsolvable`; failed re-judgement, nil `steps`
  or a step index ≥ 2F → `undecided`; cost 0 → `trivial`; else `solved`), and is the absence of `stranded` argued?
  [Completeness, Spec Q7, FR-R03G2202-006, §Why not a breadth-first walk; data-model.md validation order] Evidence:
  independent replay proof (breadth-first reach of 11,896 settings).
- [x] CHK005 Is the content of a witness fully listed (target, moves, changed entries, solution count, work, contrast,
  certificate, flag contradiction) with `moveCount` and `isUnique`? [Completeness, Spec Q9, FR-R03G2202-006, Key
  Entities] Pass: the eight fields and two computed values agree in spec, data-model.md and contracts/solver.md.
- [x] CHK006 Is the certificate fully specified: the shared `ProductRefutation` over 8 and p per free layer, domain
  sizes checked before any entry, dead ends judged by `violates` and solutions by `setting` plus `physicalJudge`,
  never the solver, `judge` or `firstViolation`, kept up to 65,536 entries? [Completeness, Spec Q5, FR-R03G2202-009,
  research S7] Evidence: independent replay proof (the shared checker; the model's checker).
- [x] CHK007 Are the replay digest's inputs (level fingerprint, setting line, edits, outcome; never the tick or the
  undo and redo lists), its form (n + 1 fingerprints through `PuzzleReplay` and `FingerprintChain`, refused actions
  included) and the 22 pinned actions with each expected outcome specified, all 9 refusal reasons among them?
  [Completeness, Spec Q11, FR-R03G2202-010, §Model predictions replay list] Pass: rows 1, 2, 3, 4, 5, 6, 8, 18 and
  22 carry the nine reasons (counted 2026-12-26). Evidence: command exit (`host-core`, `core-27`, `core-26`).
- [x] CHK008 Are the witness actions (edit i at tick i + 1, `.setRotation` or `.setOffset` by dial with `layerID`,
  then commit at n + 1, `[]` for a nil id) and the R03-F07 parts (moves, move count, work) named? [Completeness, Spec
  Q10, FR-R03G2202-009, FR-R03G2202-012; research S10] Evidence: independent replay proof (every witness within its
  budget replays to `solved`).
- [x] CHK009 Is the probe's output complete (eight `PROBE` lines: replay digest, action-7 `r4` digest, empty digest,
  `fx-small-ms`, `wide-ms`, `wide-work`, `worst-ms`, `worst-work`), each checked present by the record, and a thrown
  error printed rather than failing? [Completeness, Spec §Lessons probe, FR-R03G2202-010; plan row 14; contract
  probe suite] Evidence: command exit (`probe`).
- [x] CHK010 Is the archived basis mapped onto the committed kernel with each disagreement recorded (no sinusoid,
  amplitude, time or 3D path; "bounded integer-frequency enumeration" = the integer dials; "adaptive swept-segment
  collision" and "held for 8 fixed ticks" superseded, with the per-layer prefix pruning as the only adaptive part)?
  [Completeness, Spec Canonical overrides archived basis, clarify answer 5]
- [x] CHK011 Are all reused shared pieces named with their originating gates and line references, and is "no
  VisualCore change" justified (the unit-cost overload is exactly the edit-count step; the about 20 lines of typed glue
  stay per game)? [Completeness, Spec Canonical overrides Reuse, clarify answer 2, research S1; plan Module
  ownership] Pass: the unit-cost overload is at `CheapestDialSearch.swift:106` and the file has 133 lines (re-read
  2026-12-26). Evidence: command exit (`baseline-head`, `vc-unchanged`, `api`).
- [x] CHK012 Is a compile of the uncompiled contract required before agents write against it? [Completeness, plan
  Input, research §1, contract header] Corrected at checklist: research §1 said the lead "may compile" the contract
  before tasks; it now requires the compile at tasks, as a task of its own ahead of the agents' drafts and no later
  than the first implement step, reproducing fx-small and 117 → 146, with a failing signature corrected in
  contracts/solver.md first. Evidence: the compile's record in research §1 (at tasks or implement), then `build`.

## Requirement Clarity

- [x] CHK013 Is "minimal" defined as the edit count (free-layer dials whose value differs from the start, rotation and
  offset separate edits), with ties to the first vector in odometer order and a worked tie (`r03-g22-pair`: `3/2,1/0`
  kept over `3/2,7/0`)? [Clarity, Spec Q3, FR-R03G2202-003, Edge Cases] Evidence: independent replay proof
  (`editCountEqualsThePlainReach`, `tiesKeepTheFirstVectorInOdometerOrder`).
- [x] CHK014 Is the edit listing order defined (free layer ascending, rotation before offset; step (i, d) becomes
  layer `freeLayers[i / 2]`, `.rotation` for even i, value start + d), with fx-small's l1 r0, l1 o1, l2 r2, l2 o1 equal
  to R03-G22-01's play witness? [Clarity, Spec Q4, FR-R03G2202-004, research S4] Evidence: command exit.
- [x] CHK015 Is the contrast defined by the puzzle's fixed move order (free layers ascending, rotations 0 … 7 then
  offsets 0 … p − 1, the current value skipped) and `physicalJudge` (`missing`, `forbidden` or `strays`), with nil
  given one meaning, at most 48 judgements and its cost not counted as work? [Clarity, Spec Q6, FR-R03G2202-008,
  research S6; plan Call and data flow step 7]
- [x] CHK016 Are the board rule (exactly `layerCount` rotations and offsets, each in range, every locked layer at its
  stored dials) and the refusal order (budget, then board, both before any node; budget 0 with a non-board start gives
  `.budget(0)`) written out with `.budget(Int)`, `.start("board")`, reason code `r3-g22.solver`, and is "no input
  traps" grounded in the unchecked `MoireSetting` and the tolerant sky? [Clarity, Spec Q8, Q9, FR-R03G2202-007,
  FR-R03G2202-011; plan §Fail-closed paths] Evidence: command exit (`refusalsCarryTheSolverReason`,
  `boardRuleAcceptsBoardsAndRefusesTheRest`).
- [x] CHK017 Is work defined (the root and every single assignment, one sky judgement each), with the budget range
  1 … 100,000,000, the default 40,000 argued as the smallest round figure at or above 32,761, and the contrast and
  re-judgement outside it? [Clarity, Spec Q7, clarify answer 1, FR-R03G2202-005]
- [x] CHK018 Is the rejection of a judgement memo argued (each node one committed `firstViolation`; a memo or lit-point
  cache would be a second judgement path for a search of at most 32,761 nodes) and made checkable? [Clarity, Spec Q13,
  FR-R03G2202-002, §Rejection as a duplicate] Evidence: command exit (`no-judgement-memo`).
- [x] CHK019 Is the RECORD rule unambiguous: the replay tests' own non-failing helper (never `checkPin`, which records
  an Issue at `MoireObservatoryTestFixtures.swift:42`), the pin line text fixed as `static let pinnedReplayDigest:
  String = "RECORD"`, the value written only after two agreeing exit-0 host runs matched by `^PROBE replay-digest
  [0-9a-f]{64}$`, then compared on every run? [Clarity, Spec §Lessons, §Assumptions; plan rows 11 … 13; research S8;
  contract §Tests] Pass: `checkPin` re-read 2026-12-26 (Issue on "RECORD"). Evidence: command exit (`host-core`,
  `host-core-r2`, `host-core-r3`).
- [x] CHK020 Are the absence checks executable with the right exit status: `pin-set`, `no-hand-composition` and
  `no-judgement-memo` as `git grep --no-index -L <pattern> -- <file>`, exit 0 with the file listed exactly when the
  pattern is absent, and the BSD `grep -L` inversion named? [Clarity, Spec §Lessons, §Exit gates; plan §Absence
  checks, rows 6, 7, 15; quickstart steps 2 and 5] Evidence: command exit (`pin-set`, `no-hand-composition`,
  `no-judgement-memo`).
- [x] CHK021 Is a trivial start defined, and is the reach limitation stated (`IndependentSky.reachable` and
  `shortestCount` start from the stored start only, and `variant(_:start:)` refuses a solving start)? [Clarity, Spec
  Edge Cases, User Story 4 scenario 3; contract `trivialStartsKeepTheTree`; data-model.md Plain reach] Corrected at
  checklist: the contract and data model now say a trivial start's 0 edits are checked as target == start (minimal by
  definition) with the work of the level's own search, and no second breadth-first walk from another start is
  written. Evidence: command exit (`trivialStartsKeepTheTree`).

## Requirement Consistency

- [x] CHK022 Do the default (40,000) and maximum (100,000,000) budgets, the certificate limit (65,536) and the variable
  bound (8) agree across spec, plan, data model, research and contract? [Consistency, Spec Q9, §Limits, research S5]
  Pass.
- [x] CHK023 Are the model rows internally consistent: certificate entries = dead ends + solutions on every row
  (fx-small 264 + 1 + 6 + 1 = 272; pair 29 + 1 + 2; trio 138 + 3; quad 52 + 1 + 2; locked 39 + 1; wide 1,030 + 36;
  tight 24 + 1 + 5 + 2; cx-ring 16 + 3 + 5; cx-forbidden 8 + 8; worst 23,400 + 4,096; sf-03 280 + 3 + 61; sf-04
  208 + 9 + 1 + 54), fx-b3 equal to fx-small? [Consistency, Spec §Model predictions] Checked by arithmetic on
  2026-12-26 against the model's reference output.
- [x] CHK024 Do the decidable set and the seeded totals recount: 24 small levels (9 fixed + 3 data-only + 12 seeded),
  26 model levels with wide and worst, the seeded quota 3 unsolvable (sf-01, -07, -09) / 3 unique (sf-10, -11, -12) /
  6 several, and the 12 seeded works summing to 2,020 as plan §Performance Goals states? [Consistency, Spec clarify
  answer 4, SC-R03G2202-001; plan Technical Context] Pass: 33 + 73 + 425 + 353 + 409 + 297 + 137 + 41 + 41 + 89 +
  49 + 73 = 2,020 (2026-12-26).
- [x] CHK025 Do the 12 eligible contrast-commit fixtures of SC-R03G2202-005 recount from the rule (witness edits + 1 ≤
  budget, not flagged): fx-small, pair, trio, quad, locked, wide, sf-02, sf-03, sf-04, sf-06, sf-10, sf-12, with tight,
  fx-b3, cx-flag, cx-ring, sf-05, sf-08 and sf-11 excluded? [Consistency, User Story 4, SC-R03G2202-005; contract
  `contrastCommitGivesTheContrastReason`] Checked on 2026-12-26.
- [x] CHK026 Is the `PuzzleValidator` agreement scoped the same in Q3, FR-R03G2202-012 and SC-R03G2202-007 (fx-small,
  locked, sf-10, sf-11, sf-12; cx-flag excluded as flagged, fx-b3 as over budget), with explored counts 768, 40,
  1,280, 12, 768 in spec, contract and quickstart? [Consistency] Pass: sf-11's 12 = 1 + 7 + 4 settings within one
  edit.
- [x] CHK027 Do the work-equals-bound (17 of 26) and work-equals-tree (10) lists agree between spec User Story 2
  scenario 4, §Model predictions, contract `workNeverExceedsTheNodeBound` (16 of 25 plus worst in its own test) and
  quickstart? [Consistency] Pass: the same 17 names as the model's reference output.
- [x] CHK028 Is documented-decls one number everywhere: 117 → 146 public declarations, 0 undocumented (31
  declarations, 29 new lines, `reasonCode` and `maxBudget` collapsing), kept apart from the VisualCore baseline?
  [Consistency, Spec §Lessons, §Nonfunctional guardrails, SC-R03G2202-009; contract; plan rows 3, 8] Pass: 31
  public declarations counted in the contract block. Evidence: command exit (`documented-decls-before`,
  `documented-decls`).
- [x] CHK029 Do the spec's §Exit gates and plan §Compile and test plan name the same 28 checks with the same argv?
  [Consistency, Spec §Exit gates, plan rows 1 … 28] Corrected at checklist: the spec table lacked `reference-1` and
  `reference-2` while claiming to name every check (both rows added); its `baseline-head` still named the specify
  commit `a3b068ee9` (now `27c0aa878`, as plan row 2 and quickstart step 1); its `api` row said "the VisualCore
  baseline unchanged", which a foreign lift could falsify (now "this gate adds or removes no baseline line", as plan
  row 16).
- [x] CHK030 Do the plan and research notes agree with the spec as amended at plan? [Consistency, plan rows 7 and 17,
  Constitution Check II-a; research S16] Corrected at checklist: plan row 7 said `no-judgement-memo` was "not in the
  spec's table"; plan row 17 said the spec's form was all of `Packages/VisualCore`; the II-a row and research S16 said
  spec §Lessons calls no reference run due and left the wording to analyze. All now record the amended spec (rule 13
  asks none, both chunks run as the round standard and are listed in §Exit gates).
- [x] CHK031 Are `g2201-unchanged` (the ten R03-G22-01 files at `2234da195`) and the narrowed `vc-unchanged`
  (VisualCoreMath, VisualCoreParameters, VisualCoreSimulation and their tests at `27c0aa878`, so R03-G17-04's
  VisualCoreScenes lift cannot fail it) written with the same paths in spec, plan and quickstart? [Consistency,
  FR-R03G2202-013, SC-R03G2202-008; plan rows 5, 17; research S15] Evidence: source hash (`g2201-unchanged`,
  `vc-unchanged`).
- [x] CHK032 Do the witness-digest statements agree? [Consistency, Spec User Story 5 scenario 2; contract
  `witnessActionsAreEditsThenCommit`] Corrected at checklist: the spec said the witness digest "equals the model's
  value", while the contract asserts it equal to the chain of the 6 collected fingerprints and only prints the model's
  `e6b6ed95…`; the spec now says the same and that the 22-action digest stays the only new pin.
- [x] CHK033 Do §Proposed files and the plan's source tree list the same five files with one writer each, and do the
  test counts agree (R03-G22-01's 69 tests in 5 suites; new 28 + 16 + 4; 117 in 8)? [Consistency, Spec §Proposed
  files; plan Project Structure, File ownership; contract Suites] Pass: 14 + 14 + 18 + 7 + 16 = 69 `@Test` re-counted
  in the committed files 2026-12-26.

## Acceptance Criteria Quality

- [x] CHK034 Is every success criterion a countable outcome with its **Evidence** named? [Measurability,
  SC-R03G2202-001 … 009] Pass.
- [x] CHK035 Are the 11 budget boundaries exact (fx-small 1, 352, 353; trio 176, 177; cx-forbidden 24, 25; wide 1,344,
  1,345; worst 32,760, 32,761) and the 9 refusals counted (budgets 0 and 100,000,001; budget 0 with a non-board
  start; six non-board starts of fx-small) with one accepted board (`4/2,5/0,3/4` on locked), and does the criterion
  say what the clarify fallback changes? [Measurability, SC-R03G2202-003, User Story 2] Corrected at checklist:
  SC-R03G2202-003 now states that under the fallback 10 boundaries are tested and the 32,761 row is bounded by
  arithmetic from the model, recorded as an amendment. Evidence: command exit (`budgetBoundaries`,
  `worstLevelAttainsTheNodeBound`, `refusalsCarryTheSolverReason`).
- [x] CHK036 Are the six corrupted certificates tied to exact errors (`gap(entry: 5)`, `notSolved(entry: 1)`,
  `notViolated(entry: 10)`, `notViolated(entry: 0)`, entry 0 as a solution `.size`, domain sizes 8 per variable
  `.size` before any entry)? [Measurability, SC-R03G2202-004, User Story 3] Evidence: independent replay proof (the
  shared checker; the model's tampering).
- [x] CHK037 Does the certificate criterion say which certificates the checker runs on, and that the worst level's is
  not run through `verifyCertificate`? [Measurability, SC-R03G2202-004; contract `worstLevelAttainsTheNodeBound`,
  `certificatesProveTheModelAndPlainCounts`, `namedCertificates`] Corrected at checklist: SC-R03G2202-004 read "the
  certificates of those levels"; it now names the 24 small levels and wide, and states that `r03-g22-worst`'s 27,496
  entries are counted (0: 23,400, 2: 4,096) but not checked, because a check would repeat its 24,576 whole-sky
  judgements inside the test the fallback watches; the model's checker proves it 0. The contract's worst test says
  the same.
- [x] CHK038 Is the replay criterion tied to a pinned value on 3 runtimes, written only after two agreeing exit-0 host
  runs, with one changed action (action 7 with rotation 4 → `52409c87…`, a `!=` check), the empty-list chain
  (`1fb6443b…`, compared with the start fingerprint's chain) and a `pin-set` check that exits 0 once no "RECORD" is
  left? [Measurability, SC-R03G2202-006, Spec Q11] Evidence: command exit (`host-core`, `-r2`, `-r3`, `core-27`,
  `core-26`, `pin-set`).
- [x] CHK039 Are the R03-G22-01 pins counted (24 values at 9 `checkPin` call sites: Level 1, Sky 3, Play 1, Puzzle 4)
  and the 10 files required byte-identical? [Measurability, SC-R03G2202-008, FR-R03G2202-013] Verified 2026-12-26
  against the committed tests (call sites 1 + 3 + 1 + 4; values 10 + 2 + 9 + 1 + 2). Evidence: source hash
  (`g2201-unchanged`); command exit (`host-core`).
- [x] CHK040 Are the bound criteria measurable: work ≤ node bound ≤ whole tree on every test level and on the 298
  valid draws of the model's sweep (largest 30,697), and `defaultBudget` ≥ the bound computed in a loop from
  `maxLayers`, `maxPeriod` and `rotationCount`, so a raised limit fails `defaultsCoverTheNodeBound`? [Measurability,
  SC-R03G2202-003, User Story 2 scenarios 4 and 5; plan Pre-mortem residual risk] Evidence: command exit.

## Scenario and Edge Case Coverage

- [x] CHK041 Counterexample 1 (fx-small): is the exact output given (4 edits, 1 solution, work 353, 272 entries,
  contrast l1 r1 `missing:5.2`) and are the three wrong judges it catches named with their numbers (half-decided
  `unsolvable` after 42 nodes and 5 of 6 solvable levels wrong; start-read at the root on all nine; forbidden-on-prefix
  at the root on fx-small, quad and tight)? [Coverage, Spec §Counterexamples 1; contract test list]
- [x] CHK042 Counterexample 2 (cx-flag): is it given with its fingerprint `ffed223f…`, 1-edit witness,
  `contradictsFlag` true, `verify` false, the commit `impossible`, the `judge`-based failure, and its honest twins
  proven at count 0 (1-, 16- and 16-entry certificates)? [Coverage, Spec §Counterexamples 2, User Story 3]
- [x] CHK043 Counterexample 3 (cx-ring): is it given with its full data, fingerprint `d9cbf271…`, the 1-edit witness
  against the ring-and-line overload's 2-edit `0/2,4/0`, which the play refuses at budget 1? [Coverage, Spec
  §Counterexamples 3, Canonical overrides Reuse]
- [x] CHK044 Is the contrast skip rule shown with full data and asserted completely: sf-05 skipping all seven l0
  rotations 1 … 7, each still `solved`, before l0 o1 `missing:0.0`, and sf-06 skipping l0 r0 (`solved:2`)?
  [Coverage, Spec Q6, User Story 4 scenario 2, SC-R03G2202-005; contract `contrastSkipsASolvingNeighbour`] Corrected
  at checklist: the contract named only "(sf-05, sf-06)" and SC-R03G2202-005 only "skip their still-solving first
  moves"; both now require each of the seven rotations asserted `solved` (the model prints only the first skip, l0
  r1; the contrast l0 o1 implies the other six).
- [x] CHK045 Are the witness-versus-budget boundaries specified: `r03-g22-fx-b3` (data-only, budget 3) whose 4-edit
  witness the play refuses at its fourth edit with `budgetExhausted` and `verify` false, and `tight` (budget 1) as the
  opposite boundary? [Coverage, Spec Edge Cases; contract `witnessBeyondTheBudgetDoesNotVerify`]
- [x] CHK046 Is `r03-g22-wide` searched at the default budget (1,345 nodes, 5 edits, 36 solutions, 1,066 entries) with
  no separate test budget or lazy static, and the default parameter asserted cheaply (fx-small without a budget equals
  40,000, work 353)? [Coverage, Spec Q12, Edge Cases; research S13] Evidence: command exit (`probe`: `wide-work
  1345`).
- [x] CHK047 Is `r03-g22-worst` run in its own test at the default budget and at 32,760, with the fallback fixed in
  advance (the test above 25 s in a host-core log or `PROBE worst-ms` above 12,500 → 32,760 only, the 32,761 row by
  arithmetic, an amendment in tasks.md and research §Tuning)? [Coverage, Spec clarify answer 3; plan §The worst
  level; research S12] Evidence: command exit (`probe`: `worst-ms`, `worst-work 32761`; the test's printed time).
- [x] CHK048 Is every reason that cannot fire recorded with its argument and an asserting test? [Coverage, Spec
  §Impossible states, plan §Reasons that cannot fire] Pass: both tables hold the same 11 rows and test names; the plan
  adds the owning agent and scopes rows 3, 4 and 11 to the 24 and wide with worst in its own test.
- [x] CHK049 Are the fail-closed paths and the remaining edge cases specified: re-judgement disagreement, nil `steps`
  or a step index ≥ 2F → `undecided(work:)`; a non-budget refusal or nil outcome → `undecided(work: 0)`; a nil layer
  id → `[]`; a domain size mismatch → `.size` before any entry; a locked layer decided at the root and never edited; a
  dead root (cx-parity, work 1, one entry); a flagged but solvable level? [Coverage, plan §Fail-closed paths, Spec
  Edge Cases, data model, contract]

## Non-Functional Requirements

- [x] CHK050 Determinism and pseudorandom input: are clocks, random sources and floating point excluded, the solver a
  pure function of level, start and budget, the seeded levels drawn only by the model (seed 2202, R03-G22-01's LCG,
  353 draws) and held as literals in the tests, and `ContinuousClock` confined to the probe's printed times?
  [Non-functional, Spec §Nonfunctional guardrails, §Model predictions seeded; contract probe suite] Evidence: command
  exit on the host and both simulators (one pinned digest).
- [x] CHK051 Memory: is the bound measurable (a prefix of at most 8 entries, 0/1 rows of at most 8 × 8, one sky
  judgement of at most 144 points released per node, at most 32,761 certificate entries for a valid level, under
  about 5 MB; worst's 27,496 entries about 3.3 … 4.1 MB; under about 10 MB with the probe's overlapping search; no
  state set or memo)? [Non-functional, Spec §Nonfunctional guardrails, plan §Memory budget] Evidence: arithmetic now;
  signed device samples later, after ImplementationLock-100.
- [x] CHK052 Performance and the 30 s bound: is every test class under 30 s locally, printed and never asserted, with
  the worst test estimated (about 3.5 s unloaded, 11.3 s loaded, ceiling 41 s) and the probe's worst search counted in
  every run of the target? [Non-functional, Spec §Lessons, plan §The worst level, §Context lifecycle; research S12]
  Corrected at checklist: the plan said the probe searches worst "once" but not that the probe suite, living in the
  `MoireObservatoryCoreTests` target, runs in every `host-core`, `core-27`, `core-26` and `ci-mirror-c` run; it now
  says three worst searches per run (98,282 nodes), the probe's in parallel, and what the probe does under the
  fallback (keeps its one search unless `worst-ms` exceeds 25,000, then 32,760 and `PROBE worst-work 32760`).
- [x] CHK053 Is the CI group c budget phrased against a current measurement and the coming filter change: 382.19 s of
  `R03-G21-02.ci-mirror-c`, the estimate 386 … 395 s, a warning above 432 s, a group move only past 459 s, and
  R03-G17-04 moving `PhotonOrchard` from group c to group a, so the filter is re-read at run time? [Non-functional,
  Spec §Lessons CI group c; plan CI group timing; research S14; quickstart step 8] Corrected at checklist: the spec
  did not mention the `PhotonOrchard` move (now in §Lessons), and quickstart step 8 read "today 13 games, without
  `PhotonOrchard`" (now "13 games today, 12 once R03-G17-04 moves `PhotonOrchard` to group a"). Evidence: command
  exit (`ci-mirror-c`, `timeout 540`) with its measured time.
- [x] CHK054 GLSL ES 3.00 portability: is its absence stated with the reason and the owning gates? [Non-functional,
  Spec §Replay … UI behaviour, Code-only art acceptance; plan Constitution Check I, XIII] Pass: not applicable, the
  solver is CPU-only integer Swift with no shader, renderer, GL or GLSL change (plan §Context lifecycle); the GLSL
  signature is R03-G22-05's and the shader regression R03-G22-09's.
- [x] CHK055 UX clarity and accessibility: is their absence stated with the gates that own them and the data this
  feature hands them (the witness and contrast with a player-readable reason for hints at R03-G22-07; touch
  R03-G22-06; VoiceOver, Dynamic Type and Reduce Motion R03-G22-07; system audits the device campaign; the pre-mortem's
  rule that the drawn star set equals `stars`)? [Non-functional, Spec Product meaning, §UI behaviour, Q14; plan
  Constitution Check VII, Pre-mortem]
- [x] CHK056 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (no
  network, stored data, analytics, advertising, tracking or SDK; entitlement UA-F08, nothing unlocked or gated;
  original code over textbook depth-first enumeration with refutation, no third-party source or asset; provenance
  `round3.md` lines 23468–24532)? [Non-functional, Spec §Nonfunctional guardrails, Canonical overrides Packaging,
  §Assumptions; plan Constitution Check VIII, X, XII]
- [x] CHK057 Are the runtimes specified: `sim-27.2` (the interface evidence runtime) and `sim-26.5`, chosen by
  runtime, as a parallel pair after `pgrep -fl xcodebuild` prints nothing, with no app test, UI test or audit
  (`VC_RUN_AUDITS` unset) and no XcodeGen change? [Non-functional, SC-R03G2202-006, §Exit gates; plan Simulator
  matrix, XcodeGen] Evidence: simulator xcresult (`r03-g22-02-core-27`, `-core-26`) and run-check exits.

## Dependencies, Assumptions and Evidence

- [x] CHK058 Are the duplicate-rejection conditions stated (a second search, keeper, contrast, chain or replay loop, a
  hand composition, a private copy of either overload, a second judgement or collision test, a judgement memo, a copy
  of Phase Garden's bodies) and checked against the committed tree? [Dependencies, Spec §Rejection as a duplicate,
  research §0] Re-checked 2026-12-26: none of the nine proposed Moire type names occurs under `Packages/`, and
  `isBoard`, `pinnedReplayDigest`, `BlockJudgementMemo` and `CheapestSolution` do not occur in `MoireObservatory/`.
  Evidence: command exit (`no-hand-composition`, `no-judgement-memo`).
- [x] CHK059 Is each evidence type tied to its properties: command exit, independent replay proof, source hash and
  simulator xcresult now, signed device samples only after ImplementationLock-100 (`guard-device`), simulator results
  never device evidence; and is the source of the predictions stated (a model that reproduced all 24 R03-G22-01 pins,
  prediction digest `f980bb4e…`, values marked as predictions, a disagreement traced to its cause and never
  re-pinned)? [Assumptions, Spec Canonical overrides Device-only items, §Model predictions, §Assumptions; plan
  Deterministic fixture format, Device automation]
- [x] CHK060 Are the inputs still those the plan read? [Dependencies, plan rows 1 and 2] Re-checked 2026-12-26: `git
  diff --stat 27c0aa878 HEAD -- Packages .github` is empty, nothing under `Packages/` or `.github/` is modified in the
  working tree, and `check_public_api.py` still prints "public declarations: 6512" with PASS. Evidence: command exit
  (`baseline`, `baseline-head`, `api`).

## Notes

- Ten items name corrections (CHK012, CHK021, CHK029, CHK030, CHK032, CHK035, CHK037, CHK044, CHK052, CHK053):
  research §1 (compile required at tasks), contracts/solver.md and data-model.md
  (trivial-start reach; sf-05's seven rotations; worst certificate counted only), spec §Exit gates (reference chunks,
  `baseline-head`, `api`), plan rows 7 and 17, the II-a row and research S16 (amended spec), spec User Story 5
  (witness digest), SC-R03G2202-003 (fallback), SC-R03G2202-004 (certificate scope), SC-R03G2202-005 (sf-05), plan
  §Context lifecycle and §The worst level (the probe in every run), spec §Lessons and quickstart step 8 (Photon
  Orchard's move). No model value changed; the prediction digest stays `f980bb4e…`.
- `/speckit-implement` reads this checklist's state and does not modify its markers.
