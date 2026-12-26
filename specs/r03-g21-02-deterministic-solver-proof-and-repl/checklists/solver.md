# Requirements Quality Checklist: R03-G21-02 — Phase Garden solver, proof and replay

**Purpose**: Unit tests for the requirements of R03-G21-02: completeness, clarity and consistency of the unit-cost
`CheapestDialSearch.run` lift into VisualCoreSimulation (existing overload lines 45 … 82 byte-identical, its tests and
8 call sites unchanged, API baseline +1 by landing order); the slot search with one decision per loop slot and no
judgement memo; soundness of pruning; witness minimality and order; the certificate and its independent checker; the
contrast and its skip rule; board and refusal order; budgets (500,000 ≥ the whole tree of 488,281), `undecided` and
the absent `stranded` result; the replay digest under the RECORD rule and its `pin-set` absence check; the cx-flag,
cx-line and fx-small counterexamples; `r03-g21-fx-b2` and `r03-g21-wide`; reasons that cannot fire; determinism,
memory, performance, the 30 s test bound and the CI group c budget; runs on iOS 27.2 and 26.5; documented-decls 113 →
142; GLSL3, UI, UX and accessibility (out of scope); licensing, originality, paid content, privacy and no advertising;
testing and evidence.

**Created**: 2026-12-25
**Feature**: [spec.md](../spec.md)

Ownership: `[x]` means the reviewer judged the requirement text adequate. The lead evaluated these items on 2026-12-25
under the owner's standing delegation; where an item failed, the specification or plan was corrected first and the
correction is named in the item. A checked box is never evidence of a property: each property is proven by an exact
command exit in quickstart.md and its run-check record. Evidence types of this gate: command exit (host `swift test`,
the scans, the `git diff` and `git grep` checks, the simulator package runs `core-27`, `core-26`, `vc-27`, `vc-26`,
counted by their run-check exit); independent replay proof (the g2102 model and its prediction digest, the plain
enumeration of every loop, the independent breadth-first reach, the shared certificate checker, `PuzzleValidator`,
the lift's hand composition); source hash (`g2101-unchanged`, `dial-lines`, `dial-tests-unchanged`); simulator
xcresult bundles of the four package runs (`r03-g21-02-core-27`, `-core-26`, `-vc-27`, `-vc-26`; never committed).
Later-gate evidence, named and not claimed here: app or UI xcresult bundles (X-R03-G21 and the scene gates), final
render screenshots (R03-G21-04/05) and signed device samples (the device campaign after ImplementationLock-100).

## Requirement Completeness

- [x] CHK001 Is the unit-cost overload's contract complete: the signature, nil before any work without calling
  `violated` (unequal lengths, a size below 1, a start index outside 0 ..< size), the shared refusals rethrown
  unchanged in their order (domain, variables, budget, keep limit), 0/1 rows, `bestCost` equal to `bestChanged`, one
  step per changed entry in index order with delta `best − start`, `steps` nil exactly when `best` is nil, and the
  existing `CheapestDialOutcome` reused? [Completeness, Spec C1, FR-R03G2102-013, contracts/solver.md §Behaviour]
  Evidence: command exit (`host-vc`, `vc-27`, `vc-26`).
- [x] CHK002 Are the lift's boundary and rejected alternatives recorded (a cost-mode enum, a `costs:` overload, a
  sibling type with its own outcome, the deferral to R03-G22-02, bending the ring-and-line overload), with Moire
  Observatory as the second user and Snowflake Foundry argued as needing none? [Completeness, Spec C1, §Assumptions
  Second user, research S1]
- [x] CHK003 Is the unchanged surface of the ring-and-line overload specified exactly: lines 45 … 82 byte-identical
  at the same numbers, doc edits only in place at lines 10 … 11, 22 … 23 and 27 … 28 (optionally 1 … 7, 42 … 43) with
  the same line count, the new overload appended after line 82, `CheapestDialSearchTests.swift` and
  `BinaryBlockSearchTests.swift` byte-identical, and its 8 call sites named? [Completeness, Spec §Lessons Install
  windows, C1, FR-R03G2102-013; contract item 1] Pass: the 8 call sites recounted 2026-12-25 (seven round-three
  solvers and `BinaryBlockSearch.swift:87`); the file has 83 lines. Evidence: source hash (`dial-lines`,
  `dial-tests-unchanged`).
- [x] CHK004 Are the install windows complete, with the landing order against R03-G16-04's lift settled? [Corrected
  2026-12-25: spec §Lessons Install windows, plan §Install windows step 3 and research S2 had left the order open
  ("whichever lands second", "expected second", staging only an own hunk); R03-G16-04's `Mesh.sectorRing` lift was
  committed in `90691537f`, so the text now says this lift lands second, its window is closed and `--update` adds only
  this gate's line] Evidence: process list empty at install; command exit (`api`; `git diff --numstat` 1 / 0).
- [x] CHK005 Are the search variables and values named exactly (one per free slot ascending from `domainSizes`, n + 1
  values each, 1 … 8 variables of 3 … 5 values, locked slots at their stored values and never variables, the start
  read from a board)? [Completeness, Spec Q1, data-model.md Search entry vector] Evidence: command exit
  (`host-core`, `searchBranchesOncePerLoopSlot`).
- [x] CHK006 Is the prefix rule stated: `firstViolation` on every node, the root included; undecided free slots read
  calm; the scan through t*, the first undecided tick; a full vector nil exactly when `physicalJudge` is `synced`?
  [Completeness, Spec Q2, FR-R03G2102-002, Counterexample 1] Evidence: independent replay proof (the model agrees on
  11,088 full vectors and is sound on 3,681 prefixes; the tests' plain enumeration).
- [x] CHK007 Is every result kind defined with its order (shared refusal → `.budget` or `undecided(work: 0)`, nil
  outcome → `undecided(work: 0)`, unfinished → `undecided`, no best → `unsolvable`, failed re-judgement or a step
  index ≥ F → `undecided`, cost 0 → `trivial`, else `solved`), and is the absence of a `stranded` result argued?
  [Completeness, Spec Q7, FR-R03G2102-006, §Why not a breadth-first walk; data-model.md validation order]
  Evidence: command exit; independent replay proof (breadth-first reach of 11,088 loops).
- [x] CHK008 Is the content of a witness fully listed (target, moves, changed entries, solution count, work,
  contrast, certificate, flag contradiction) with `moveCount` and `isUnique`? [Completeness, Spec Q9,
  FR-R03G2102-006, Key Entities] Pass: the eight fields and two computed values agree with data-model.md and
  contracts/solver.md.
- [x] CHK009 Is the certificate fully specified: the shared `ProductRefutation` over n + 1 per free slot, domain sizes
  checked before any entry, dead ends judged by `violates` and solutions by `gusts` plus `physicalJudge`, never the
  solver, `judge` or `firstViolation`, kept up to 65,536 entries and nil past it? [Completeness, Spec Q5,
  FR-R03G2102-009, research S8] Evidence: independent replay proof (the shared checker; the model's checker).
- [x] CHK010 Are the replay digest's inputs (the play's fingerprint: level fingerprint, loop line, edits, outcome; not
  the tick), its form (n + 1 fingerprints through `PuzzleReplay` and `FingerprintChain`, SHA-256 lowercase hex,
  refused actions included) and the 22 pinned actions with each expected outcome specified? [Completeness, Spec Q11,
  FR-R03G2102-010, §Model predictions replay list] Evidence: command exit (`host-core`, `core-27`, `core-26`).
- [x] CHK011 Is `lockedSlot`, which fx-small cannot show, covered by its own check (`r03-g21-locked`, s1 to `f0` at
  tick 0, cue `lockSlot`, fingerprint unchanged), so the replay reaches all 9 refusal reasons? [Coverage, Spec Q11,
  SC-R03G2102-006, §Impossible states row 8] Pass: the list shows 8 of 9 (counted 2026-12-25). Evidence: command
  exit.
- [x] CHK012 Are the witness actions (edit i at tick i + 1, then commit at n + 1) and the R03-F07 parts (moves, move
  count, work) named? [Completeness, Spec Q10, FR-R03G2102-009, FR-R03G2102-012; research S11] Evidence:
  independent replay proof (the play replays every witness within its budget to `solved`).
- [x] CHK013 Is the probe's output complete (six `PROBE` lines: replay digest, action-5 `f2` digest, empty digest,
  `fx-small-ms`, `wide-20k-ms`, `wide-20k-work`), each checked present by the record? [Completeness, Spec §Lessons
  probe, FR-R03G2102-010; plan row 14] Evidence: command exit (`probe`).

## Requirement Clarity

- [x] CHK014 Is "minimal" defined as the edit count (free slots whose value differs from the start), with ties to the
  first vector in odometer order and a worked tie (`r03-g21-tight`: `100` and `101` are 1 edit away, `100` kept)?
  [Clarity, Spec Q3, FR-R03G2102-003, Edge Cases] Evidence: independent replay proof (breadth-first count).
- [x] CHK015 Is the edit listing order defined (free slot ascending; step (p, d) becomes `GustEdit(slot:
  freeSlots[p], value: start[p] + d)`), with fx-small's s1, s3, s5 to `f1` equal to R03-G21-01's play witness?
  [Clarity, Spec Q4, FR-R03G2102-004, research S5] Evidence: command exit.
- [x] CHK016 Is the contrast defined by the puzzle's fixed move order (free slots ascending, values 0 … n ascending,
  the current value skipped) and `physicalJudge` (reason `wilted:<t>:<i>` or `unsynced`), with nil given one meaning,
  at most 32 judgements and the cost not counted as work? [Clarity, Spec Q6, FR-R03G2102-008, research S7]
- [x] CHK017 Are the board rule (exactly `loop` values, each 0 … n, every locked slot its stored value) and the
  refusal order (budget, then board, both before any node; budget 0 with a non-board start gives `.budget(0)`)
  written out with `.budget(Int)`, `.start("board")` and reason code `r3-g21.solver`? [Clarity, Spec Q8, Q9,
  FR-R03G2102-007, FR-R03G2102-011; plan §Fail-closed paths] Evidence: command exit.
- [x] CHK018 Is work defined (the root and every single assignment; here equal to timeline runs), with the budget
  range 1 … 100,000,000, the default 500,000, and the contrast and re-judgement outside it? [Clarity, Spec Q7,
  FR-R03G2102-005]
- [x] CHK019 Is the archived "cycle memoization" made concrete and testable: one decision per loop slot (a gust at
  tick t is slot t mod loop), (n + 1)^F loops instead of (n + 1)^horizon sequences, each loop visited at most once in
  odometer order, no visited set, run-state cache or judgement memo? [Clarity, Spec C5, Canonical overrides archived
  basis, FR-R03G2102-002] Evidence: command exit (`searchBranchesOncePerLoopSlot` in `host-core`;
  `no-judgement-memo`).
- [x] CHK020 Is the rejection of a judgement memo argued from the committed code: `BlockJudgementMemo` is sound only
  at block size 1 because t* advances with every assigned variable (`:497 … 500`), with 0 hits in 13,166 nodes, and
  a run-state memo is a second run under §Rejection as a duplicate? [Clarity, Spec Q13, C5]
- [x] CHK021 Is the lift's synthetic judge defined exactly enough to reproduce every predicted value (constraint 0
  first: a full vector whose sum is not a multiple of 5; then constraint 1: two equal neighbouring decided entries),
  with the default keep limit and budget, and the model-to-spec case letters mapped? [Clarity, Spec §Model predictions
  Unit-cost lift, data-model.md, research §Model] Evidence: independent replay proof (`lift.py`).
- [x] CHK022 Is the overload's `violated` closure stated as non-escaping and called once per visited node, and is it
  stated that the overload never traps (malformed dials nil, deltas inside −4 … 4 here)? [Clarity, Spec C1, plan
  §Numeric stability, §Fail-closed paths]
- [x] CHK023 Is the RECORD rule unambiguous: the replay tests' own non-failing helper (never `checkPin`, which records
  an Issue), the pin line text fixed as `static let pinnedReplayDigest: String = "RECORD"`, the value written only
  after two agreeing exit-0 host runs matched by `^PROBE replay-digest [0-9a-f]{64}$`, then compared on every run?
  [Clarity, Spec §Lessons, §Assumptions; plan rows 11 … 13; contract §Tests]

## Requirement Consistency

- [x] CHK024 Do the default (500,000) and maximum (100,000,000) budgets, the certificate limit (65,536) and the
  variable bound (8) agree across spec, plan, data model, research and contract? [Consistency, Spec Q9, §Limits,
  research S6] Pass.
- [x] CHK025 Are the model rows internally consistent: certificate entries = dead ends + solutions on every row
  (fx-small 3,707 + 68 = 3,775; cx-cascade 8 + 1; cx-wilt 3 + 0; cx-late 3 + 6 + 0; pair 25 + 2; trio 250 + 3;
  quad 616 + 9; locked 3 + 16; tight 6 + 16 + 5 = 27; cx-line 211 + 45 = 256), fx-b2 equal to fx-small? [Consistency,
  Spec §Model predictions] Checked by arithmetic on 2026-12-25.
- [x] CHK026 Do the seeded totals recount to the quota (3 unsolvable: sf-03, -04, -05; 3 unique: sf-01, -10, -12;
  6 several) and the decidable set to 24 (9 fixed + 3 data-only + 12 seeded)? [Consistency, Spec C3,
  SC-R03G2102-001] Checked by count on 2026-12-25.
- [x] CHK027 Do the 10 eligible fixtures of SC-R03G2102-005 recount from the rule (witness edits + 1 ≤ budget, not
  flagged): fx-small, cx-cascade, pair, trio, quad, locked, cx-line, sf-06, sf-08, sf-10, with tight, fx-b2, cx-flag
  and sf-01, -02, -07, -09, -11, -12 excluded? [Consistency, User Story 4, SC-R03G2102-005] Checked on 2026-12-25.
- [x] CHK028 Is the `PuzzleValidator` agreement scoped the same in Q3, FR-R03G2102-012 and SC-R03G2102-007 (cx-cascade,
  sf-01, sf-10, sf-12; cx-flag excluded as flagged), with the explored counts 9, 7, 4, 7 in contract and quickstart?
  [Consistency] Pass.
- [x] CHK029 Is the judgement the same physical one in the search's full vectors, the re-judgement, the checker and
  the plain enumeration, with `judge` and `certifiedImpossible` used only by the play? [Consistency, Spec Q2, Q5, Q10,
  Counterexample 2]
- [x] CHK030 Is the API baseline growth one number everywhere, by landing order? [Corrected 2026-12-25: spec §Lessons
  (two paragraphs) and C1, plan row 7 and §Rollback, quickstart step 3 and research S2 gave conditional counts
  (6,511 or 6,512); R03-G16-04's line is committed (`90691537f`), `check_public_api.py` reads "public declarations:
  6511" today, so all now say 6,511 → 6,512 declarations and 6,512 → 6,513 file lines, and the spec's `api` row names
  6512] Evidence: command exit (`api`; `git diff --numstat` 1 / 0).
- [x] CHK031 Is documented-decls one number everywhere: 113 → 142 public declarations, 0 undocumented (29 distinct
  lines from 31 declarations, `reasonCode` and `maxBudget` collapsing), kept apart from the VisualCore baseline?
  [Consistency, Spec §Lessons, §Nonfunctional guardrails; contract; plan rows 3, 18] Re-read 2026-12-25:
  "public declarations: 113; undocumented: 0". Evidence: command exit (`documented-decls-before`,
  `documented-decls`).
- [x] CHK032 Do the spec's §Exit gates and plan §Compile and test plan name the same checks? [Corrected 2026-12-25:
  the spec table named 29 of the plan's 33; it gains `baseline-head`, `documented-decls-before`, `type-check-scan-vc`
  and `ci-read`, and now says it names all 33]
- [x] CHK033 Do §Proposed files and the plan's source tree list the same files (the lift source and its new test
  file, the baseline and VisualCore README row, two Phase Garden sources, three test files)? [Consistency] Pass.
- [x] CHK034 Are the wide figures consistent across Q12, C4, Edge Cases, plan and research (5⁸ = 390,625 loops,
  Σ 5^k = 488,281 nodes, 2,480 solutions and best `00000001` at 20,000, the default result model-only, about 24.4
  times the probe's 20,000-node time)? [Consistency] Pass.

## Acceptance Criteria Quality

- [x] CHK035 Is every success criterion a countable outcome with its **Evidence** named? [Measurability,
  SC-R03G2102-001 … 009] Pass.
- [x] CHK036 Are the budget boundaries exact (12: fx-small 1, 5,032, 5,033; quad 780, 781; trio 336, 337; cx-late 12,
  13; cx-wilt 3, 4; wide 20,000) and the refusals counted (7: budgets 0 and 100,000,001, five non-board starts) with
  one accepted board (`02300` on locked)? [Measurability, SC-R03G2102-003, User Story 2] Evidence: command exit.
- [x] CHK037 Are the six corrupted certificates tied to exact errors (`gap(entry: 5)`, `notSolved(entry: 3)`,
  `notViolated(entry: 170)`, `notViolated(entry: 0)`, entry 252 as a solution `.size`, domain sizes 5 `.size`)?
  [Measurability, SC-R03G2102-004, User Story 3] Evidence: independent replay proof (the shared checker).
- [x] CHK038 Is the replay criterion tied to a pinned value on 3 runtimes, written only after two agreeing exit-0 host
  runs, with one changed action (action 5 `f2` → `8af9bbfa…`), the empty-list chain `c72331ba…` and a `pin-set`
  check that exits 0 once no "RECORD" is left? [Measurability, SC-R03G2102-006, Spec Q11] Evidence: command exit
  (`host-core`, `-r2`, `-r3`, `core-27`, `core-26`, `pin-set`).
- [x] CHK039 Is the lift criterion quantified (9 cases A … H with A-line, 4 malformed dials nil with 0 judge calls, 3
  refusals, a sweep of 1,111 shape-start pairs equal to the hand composition, small budgets 1 … 8, agreement on 24 of
  24 levels)? [Measurability, SC-R03G2102-009, contract §Tests] Evidence: command exit (`host-vc`).
- [x] CHK040 Are the R03-G21-01 pins counted (26 values at 9 `checkPin` call sites, two of them loops over 10
  fingerprints and 9 digests) and the 10 files required byte-identical? [Measurability, SC-R03G2102-008] Verified
  2026-12-25 against the committed tests: 9 call sites (2 + 1 + 1 + 2 + 3). Evidence: source hash (`g2101-unchanged`);
  command exit (`host-core`).
- [x] CHK041 Are the slot and tree criteria measurable: on 25 of 25 levels the variables equal the free slots (1 … 6,
  8 on wide), work ≤ Σ (n + 1)^k with equality on 14 of 24, and `defaultBudget` ≥ the bound computed from `maxLoop`
  and `maxFlowers` (Σ 5^k, k = 0 … 8 = 488,281, checked by arithmetic)? [Measurability, SC-R03G2102-003, User Story 2
  scenarios 5 and 6, C2, C5] Evidence: command exit.

## Scenario and Edge Case Coverage

- [x] CHK042 Counterexample 1 (fx-small): is the exact output given (solved in 3 edits, 68 solutions, work 5,033,
  3,775 entries, contrast s0 `f0` `wilted:8:2`) and are both wrong judges it catches named (start-read on 9 of 9 and
  calm-read on 8 of 9 small fixed levels report `unsolvable` after one node)? [Coverage, Spec §Counterexamples 1]
- [x] CHK043 Counterexample 2 (cx-flag): is it given with its fingerprint `23528a0f…`, 2-edit witness, `contradictsFlag`
  true, `verify` false, the commit `impossible`, and its honest twins proven at count 0 (3- and 9-entry
  certificates)? [Coverage, Spec §Counterexamples 2, User Story 3]
- [x] CHK044 Counterexample 3 (cx-line): is it given with its full data literal, fingerprint `b3c0ab02…`, the 1-edit
  witness against the line rows' `2011` (2 edits), and backed by the lift table's A-line case? [Coverage, Spec
  §Counterexamples 3, C1 Rejected, §Model predictions Unit-cost lift]
- [x] CHK045 Is the contrast skip rule shown with full data (sf-06 skips s0 `f0` and gives s0 `f1` `wilted:3:0`; tight
  from `011` skips `111` and gives s0 `f1` `wilted:7:1`)? [Coverage, User Story 4, SC-R03G2102-005]
- [x] CHK046 Is `r03-g21-fx-b2` specified as a data-only literal (never a curriculum level) whose 3-edit witness
  exceeds budget 2, the play refusing the third edit with `budgetExhausted` and `verify` false, with `tight` as the
  opposite boundary? [Coverage, Spec Edge Cases]
- [x] CHK047 Is `r03-g21-wide` searched only at 20,000 nodes (`undecided(work: 20,000)`, 2,480 met, best `00000001`),
  its default-budget figures model-only and bounded by arithmetic, and the default parameter asserted cheaply
  (fx-small without a budget equals 500,000, work 5,033)? [Coverage, Spec C4, Q12, Edge Cases] Evidence: command exit
  (`probe`: `wide-20k-ms`, `wide-20k-work 20000`).
- [x] CHK048 Is every reason that cannot fire recorded with its argument and an asserting test? [Coverage, Spec
  §Impossible states, plan §Reasons that cannot fire] Pass: both tables hold the same ten rows and test names; the
  plan adds the owning agent.
- [x] CHK049 Are the fail-closed paths specified (re-judgement disagreement or a step index ≥ F → `undecided(work:)`;
  a non-budget refusal or nil outcome → `undecided(work: 0)`; a nil slot or flower id → an empty action list, so
  `verify` false; a domain size mismatch → `.size` before any entry)? [Coverage, plan §Fail-closed paths, data
  model, contract]
- [x] CHK050 Are a start that already syncs (refused at load; `trivial` only from another start: tight from `011` and
  `100`, locked from `02102`), a locked slot (decided at the root, never edited) and a start that changes a locked
  slot (not a board) covered? [Coverage, Spec Edge Cases, §Impossible states row 10]

## Non-Functional Requirements

- [x] CHK051 Determinism and pseudorandom input: are clocks, random sources and floating point excluded, the solver a
  pure function of level, start and budget, and the seeded levels drawn only by the model (seed 2102, R03-G21-01's
  LCG) and held as literals in the tests? [Non-functional, Spec §Nonfunctional guardrails, §Model predictions seeded]
  Evidence: command exit on the host and both simulators.
- [x] CHK052 Memory: is the bound measurable (a prefix of at most 8 entries, keeper rows of at most 8 × 5, one
  timeline of about 30 KB released per node, at most 65,536 certificate entries of about 150 bytes, so under about
  10 MB; fx-small's 3,775 entries the largest tested; no state set or memo)? [Non-functional, Spec §Nonfunctional
  guardrails, plan §Memory budget] Evidence: arithmetic now; signed device samples later, after
  ImplementationLock-100.
- [x] CHK053 Performance and the 30 s bound: is every test class under 30 s locally, measured as a probe and never
  asserted, wide searched once per suite at 20,000 (solver suite about 7 … 9 s, probe about 4 … 5 s, replay under
  1 s) and the default-budget cost bounded by arithmetic (about 90 s debug)? [Non-functional, Spec §Nonfunctional
  guardrails, C4, research S12] Evidence: command exit (`probe` prints).
- [x] CHK054 Is the CI group c budget phrased against a current measurement: 383.97 s of `R03-G20-02.ci-mirror-c`
  (still the latest group c mirror on 2026-12-25), the Phase Garden bundle at 2.8 s, the estimate 388 … 395 s, a
  warning above 432 s (80 %), the group-d move past 459 s (85 %), and the filter re-read at run time since
  R03-G16-04's `ColorVaults` move (T-022) is not yet committed? [Non-functional, Spec §Lessons CI group c, plan CI
  group timing] Evidence: command exit (`ci-mirror-c`, `timeout 540`) with its measured time.
- [x] CHK055 Licensing, originality, paid content, privacy and no advertising: are they stated as unaffected (no
  network, stored data, analytics, advertising, tracking or SDK; entitlement UA-F08, nothing unlocked or gated;
  original code over textbook enumeration, no third-party source or asset; source provenance by archive line)?
  [Non-functional, Spec §Nonfunctional guardrails, Canonical overrides Packaging, §Assumptions; plan Constitution
  Check VIII, X, XII]
- [x] CHK056 GLSL3 portability, UI, UX and accessibility: is their absence stated with reasons and the gates that own
  them (no shader or renderer change: GLSL3 R03-G21-05, shader regression R03-G21-09; touch R03-G21-06; VoiceOver,
  Dynamic Type and Reduce Motion R03-G21-07; system audits the device campaign; code-only screenshots from
  R03-G21-04/05; hints R03-G21-07 consume the witness and contrast)? [Non-functional, Spec §Replay … UI behaviour,
  Code-only art acceptance, Q14; plan Constitution Check I, VII, XIII]
- [x] CHK057 Are the runtimes specified: `sim-27.2` (the interface evidence runtime) and `sim-26.5`, chosen by
  runtime, for both the Phase Garden and the VisualCoreSimulation runs, as parallel pairs, with no app test, UI test
  or audit (`VC_RUN_AUDITS` unset)? [Non-functional, SC-R03G2102-006, SC-R03G2102-009, §Exit gates; plan Simulator
  matrix] Evidence: simulator xcresult (`r03-g21-02-core-27`, `-core-26`, `-vc-27`, `-vc-26`) and run-check exits.

## Dependencies, Assumptions and Evidence

- [x] CHK058 Are all reused shared pieces named with their originating gates, line references and pass dates, with
  the unit-cost overload as the only shared change? [Dependencies, Spec Canonical overrides, §Assumptions
  Traceability] Evidence: command exit (`baseline-head`, `documented-api-sim`, `reference-1`, `reference-2`).
- [x] CHK059 Are the duplicate-rejection conditions stated (including a private copy of `CheapestDialSearch.run` or
  `BinaryBlockSearch.run`, or a judgement memo) and checked against the committed tree? [Dependencies, Spec
  §Rejection as a duplicate, research §0] Re-checked 2026-12-25: none of the ten proposed names occurs under
  `Packages/`, and the baseline holds only the ring-and-line `run(sizes:start:wraps:…)` line.
- [x] CHK060 Are the absence checks executable as argument lists with the right exit status? [Corrected 2026-12-25:
  `pin-set` and `no-judgement-memo` used `grep -L`; the run-check resolves `/usr/bin/grep` (BSD grep 2.6.0), which
  exits 1 when it lists a file and 0 when it lists none (measured 2026-12-25), so a correct tree would record a
  failing check. Spec §Lessons, C5 and §Exit gates, plan rows 15 and 17 with a new §Absence checks note, and
  quickstart step 6 now use `git grep --no-index -L <pattern> -- <file>`, measured to list the file and exit 0
  exactly when the pattern is absent and exit 1 when present] Evidence: command exit (`pin-set`,
  `no-judgement-memo`).
- [x] CHK061 Is each evidence type tied to its properties: command exit, independent replay proof, source hash and
  simulator xcresult now, signed device samples only after ImplementationLock-100 (`guard-device`), simulator results
  never device evidence? [Assumptions, Spec Canonical overrides Device-only items, §Exit gates; plan Device
  automation, Constitution Check V, VI]
- [x] CHK062 Is the source of the predictions stated (an independent model that reproduced all 26 R03-G21-01 pins,
  prediction digest `f346dcd0…`), with model values marked as predictions, the tests as the only evidence, and a
  disagreement traced to its cause rather than re-pinned? [Assumptions, Spec §Model predictions, §Assumptions; plan
  Deterministic fixture format]
- [x] CHK063 Are the inputs still those the plan read? [Dependencies, plan rows 1 and 2] Re-checked 2026-12-25: `git
  diff --stat 0cd2857a6 HEAD` over the Phase Garden module and the VisualCoreSimulation sources and tests is empty,
  the last commit under `PhaseGarden/` is still `9f8ebf63c`, and `CheapestDialSearch.swift` was last changed in
  `0368d5544`. Evidence: command exit (`baseline`, `baseline-head`).

## Notes

- Three corrections were made, named by four items: the API baseline landing order settled as second after
  R03-G16-04's committed `Mesh.sectorRing` line, 6,511 → 6,512 declarations and 6,512 → 6,513 file lines (spec
  §Lessons and C1, plan §Install windows, row 7 and §Rollback, quickstart step 3, research S2; CHK004, CHK030); the
  spec's §Exit gates aligned with the plan's 33 run-checks (CHK032); the absence checks moved from `grep -L` to `git
  grep --no-index -L` because BSD grep inverts the exit status (spec, plan, quickstart; CHK060). No model value
  changed; the prediction digest stays `f346dcd0…`.
- `/speckit-implement` reads this checklist's state and does not modify its markers.
