# Research: R03-G20-03 — Time-Lock Labyrinth level compiler and authored curriculum

Plan-time measurements were made in a scratch copy of 52381eece (never in the repository) and on the lead's model
(`.autonomy/private/lead-scripts/g2003/`; prediction digest
a2d5719905c2c37b8bd3da907197defbb0880e2ead974f0cfe292baf87297995, catalog digest
1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1; a rerun gave the same catalog digest in 8.2 s and
certified). The implement measurements (2026-12-26) are in §Tuning, copied from the run-check logs
`.autonomy/logs/migration/R03-G20-03.<name>.log`, and the "At implement" notes below. Every figure is a host,
simulator or model figure, not device evidence.

## D1 — The lift (L1, L2)

- **Decision.** L1: `extension CellGrid { public func stepImage(axis: Int, sign: Int, under symmetry: GridSymmetry)
  -> (axis: Int, sign: Int)? }` in `GridSymmetry+Step.swift`. L2: `extension ShuttleStep { public static func
  starts(amplitude: Int, standingAt offset: Int, afterTicks ticks: Int) -> [ShuttleStep] }` in
  `ShuttleStep+Starts.swift`. Contract `contracts/lifts.md`.
- **Rationale.** The compiler keys a level by its images under the grid's symmetries (`CellGrid.symmetries`, 8 on a
  square and 4 otherwise, `GridSymmetry.swift:15-79`; the four row-column swaps on a rectangle via
  `transposedImage`, `CellGrid+Transpose.swift:30`): a sentinel's axis and sign must follow its pivot cell. L2 times
  a catcher sentinel to stand on a traveler cell at a tick; it is the inverse of `ShuttleStep.stepped()`
  (`ShuttleStep.swift:14-44`). Both are game-free and a second user (any shuttle or rail game) would copy them.
- **Measured (scratch).** Both files compiled with `///` docs; `check_documented_api.py --sources
  Packages/VisualCore/Sources/VisualCoreMath` PASS; `check_public_api.py` reported exactly two ADDED lines,
  "public declarations: 6521; undocumented: 0" (baseline 6,519 at 52381eece). Scratch tests: commuting check over
  grids 2…5 × 2…5, every symmetry, cell, axis and sign (4,480 checks); brute force of `starts` against stepping every
  valid start for amplitude 1 … 5, ticks 0 … 12A (1,535 checks); refusals; total 0.06 s. That scratch suite held 4
  tests; the planned suites hold 6 (contract `lifts.md` §Tests), so `host-vc` expects 6 tests in 2 suites (analyze
  A5). At implement the base is 6,520 declarations (R03-G19-04's `glyphShape`, 64756e575), so `api-lift` expects
  6522 (analyze A2).
- **At implement.** Installed in its own window and committed in b7ab43820: `host-vc` "Test run with 6 tests in 2
  suites passed" (counts 4,480 and 1,535 as at plan), `api-lift` "public declarations: 6522; undocumented: 0" with
  exactly the two contract lines added, `host-vc-math` 512 tests in 67 suites; `reference-1` (3 of 3) and
  `reference-2` (4 of 4) exit 0 after the commit. The installed bodies equal the contract; only the first header
  line also names the task and FR ids.
- **Overflow finding.** A first draft wrote `(phase - back + period) % period`, which traps for amplitude
  `Int.max / 4` (signal 5 in the scratch run). The contract uses `difference < 0 ? difference + period : difference`;
  the extreme test stays in the planned suite.
- **Alternatives rejected.** Keeping both internal (spec Q12); a `GridSymmetry.mapsStep` on the enum (the image of an
  axis does not depend on the grid, but `CellGrid` is where `image(of:under:)` lives and callers hold a grid).

## D2 — RECORD helper and pin set

- `TimeLockLabyrinthCurriculumTests.checkDigestPin(_:pinned:model:)` prints `PROBE curriculum-digest <hex>` and
  `PROBE curriculum-model-digest equal|differ`, compares only when the pin is not "RECORD", and never records an
  Issue on RECORD (unlike `LabyrinthFixtures.checkPin`, `TimeLockLabyrinthTestFixtures.swift:48`, which does). Same
  rule as `PendulumTimeglassCurriculumTests.swift:817`.
- **RECORD rule.** The digest is pinned only after `host-core` and `host-core-r2`, two exit-0 runs on the same
  tree (the same commit and the same uncommitted files), print the same digest; both skip
  `TimeLockLabyrinthCurriculumPinSetTests`, which fails by design while the pin reads "RECORD" (corrected at
  checklist, F1). The model digest is a labelled comparison constant, never the pin.
- **Pin set.** `TimeLockLabyrinthCurriculumPinSetTests.noDigestIsRecord` fails while any pin of this game's curriculum
  (`pinnedDigest`) is "RECORD" (R03-G18-04, R03-G19-04 precedent: a separate suite, run-check `pin-set`).

## D3 — The closed level (planning finding)

- **Problem.** `TimeLockLabyrinthLevel.init` refuses an escaping start (`startSolved`), so the hidden patterns can
  never be a level's start, and no level exists before sentinels are placed (1 … 3 required).
- **Decision.** `closedLevel(recipe)`: the recipe built at `closedStart` (every free gate closed in every slot, locked
  gates at their patterns), id "tl-closed", budget `maxBudget`. `physicalJudge(closed, p)` and `steps(closed, p)`
  judge and run any `p` (`TimeLockLabyrinthRun.swift:142`, `:180`). Uses: the probe's competitor judgement, the
  catcher's "hidden still escapes" check on the repaired recipe, and the pre-check.
- **Before sentinels.** `travel(recipe, p, through:)` gives the traveler's route index per tick by the run's step rule
  (`TimeLockLabyrinthRun.swift:12-21`, `:385-420`); test: equal to column 0 of `steps(closed, p)` on every draft
  with sentinels.
- **Model check.** 2,017 closed levels (drafts and repaired recipes over 400 seeds per band): all valid, none
  escaping. A refused closed level rejects the candidate with reason `closed` (never seen).
- **At implement.** `draftsTravelAndCloseAsTheRun(band:)` checks the closed level and `travel` on the drafts of
  the first 40 probe seeds per band and on their repaired recipes: 176 drafts (40, 34, 40, 29, 33; the rest
  `blocked`) and 122 repaired recipes (14, 5, 43, 25, 35), every closed level built and none escaping
  (`PROBE compiler-closed`, `host-core-r3`); `storedCatalogMeetsNoGuardedReason` and
  `guardedReasonsNeverOccurOverSampledDrafts(band:)` never meet `closed`.
- **Alternative rejected.** R03-G19-03's level-free `draftJudge` (research D3 there): a second judgement to keep
  equal to the run; here the committed judgement runs on a real level.

## D4 — Draw order and helpers

The draft follows the spec's normative draw order exactly; the placement filter uses `ShuttleStep.stepped()`, the
internal `TimeLockLabyrinthLevel.cell(in:pivot:axis:offset:)` and `BodyContact.first`; the catcher candidates come
in L2 order (offset ascending, +1 before −1), as the model's `shuttle_states`. Probe seeds `derive(0x2003 ^ b, k)`,
b 0-based. The key image's sentinel axis and sign come from L1 applied to a +1 step.

## D5 — Proof sizes (Swift, scratch, host, serial)

| Level set | solve | verifyCertificate | plainCount | plainNearestDepth | certify |
|---|---|---|---|---|---|
| band 5, 20 levels | 6,690 ms | 6,821 ms | 12,198 ms | 17,870 ms | 8,193 ms |
| level 98 (n 15) | 1,298 ms | 1,311 ms | 1,330 ms | 1,954 ms | 1,448 ms (27,824 explored) |
| level 97 (n 15) | 1,213 ms | 1,234 ms | 1,393 ms | 2,035 ms | 1,207 ms |

All 20: count 1, plain count 1, depth = model moves (6×8, 7×8, 8×2, 9×2), `certify` valid, `verify` true, work and
certificate sizes equal to the model (for example 61,567 / 30,784). Band n by slot: 12, 15, 10, 12, 10, 15, 15, 12,
12, 15, 12, 12, 10, 15, 10, 15, 12, 15, 15, 15. Ranges of four slots: worst 16…19, about 13 s (oracles) and 8 s
(proof). Bands 1 … 4 total model work 3,982; one case each.

At implement (the stored catalog, whose digest equals the model's): every one of the 100 levels is re-solved with work
equal to its stored entry and prints its work and certificate size (`PROBE curriculum-proof`). Measured inside each case
with its own clock while the other suites ran in parallel (`PROBE oracle-seconds`, `host-core-r3`): bands 0 … 3 0.13 …
0.65 s; band 4 ranges 0…3 14.8 s, 4…7 20.9 s, 8…11 16.1 s, 12…15 22.5 s and 16…19 34.3 s (32.3 … 34.7 s in `host-core`,
`host-core-r2` and `host-core-r3`, 34.0 s in `ci-mirror-c`, 39.0 s and 35.5 s on the iOS 27.2 and 26.5 simulators;
largest explored state count 27,824, as at plan). Serially (`oracle-serial`, `--no-parallel`) it took 12.8 s, as the
plan's "about 13 s"; under the parallel runs it was above 30 s, so at reconcile the range was split into 16…17 and 18…19
(11c2e23bf): `host-core-r6` printed 18.7 s and 26.3 s for them, 24.9 s for 12…15. Whole parameterized tests in
`host-core-r3` ("passed after", wall time from the start of the run): `plainOraclesAndCertifyAgree(range:)` 34.8 s,
`rangeIsUniqueAndProven(range:)` 32.6 s.

## D6 — Counter against solver samples

Model (`probelevels`): the first 60 probe-level counter calls per band; counter and model solver agree on all
(0 disagreements). Work per 40: band 1 344, band 2 600, band 3 1,632, band 4 15,338; band 5 283,930 (first 20) and
308,150 (next 20); max 61,567. At 19 µs per node (D5: 6,690 ms / 351,964) band 5 costs about 5.4 s and 5.9 s per
case of 20. Decision: 40 per band, band 5 in two cases of 20.

At implement: `TimeLockLabyrinthCompilerTests.counterEqualsTheSolver(range:)` (6 `LabyrinthCounterRange` cases,
"band b probe levels x…y") found 0 disagreements in count or competitor over the 200 probe levels; settled
(count 1) 17, 8, 0, 3 and 0 + 0, largest timeline count 3, 3, 9, 64 and 125 (band 4 reaches the ``maxTimelines``
cap of 125 without passing it); the whole test 30.4 s in `host-core-r3`. The counter against the solver on every
stored level is part of `rangeIsUniqueAndProven(range:)`; agent G's duplicate in `TimeLockLabyrinthOracleTests` was
removed at integration (one owner, T-019).

## D7 — CI

Group c (`ci.yml:316`) already names `TimeLockLabyrinth`; latest mirrors c 374.927 s (`R03-G18-04.ci-mirror-c`,
after 350.204 s at `R03-G23-02.ci-mirror-c`), a 344.125 s (`R03-G24-02.ci-mirror-a`), d 442.825 s
(`R03-G16-05.ci-mirror-d`). The bundle took 20.2 s for 113 tests at R03-G20-02. Added: proofs about 52 s serial,
compiler and probe cases measured at `probe`. Fallback group a, else group e, else a new group f (analyze A8).

At implement: before this gate's mirror, R03-G19-04 moved Pendulum Timeglass out of group c to a new group e
(1c6db33e2; its `ci-mirror-c` with Pendulum Timeglass's scene suites took 465.4 s; group c without it 331.6 s,
`R03-G19-04.ci-mirror-c-r2`; group e 143.3 s). The filter re-read at `ci.yml:316` names 8 games with
`TimeLockLabyrinth`; this gate's `ci-mirror-c` took 350.2 s (exit 0, at most 459 s), so `TimeLockLabyrinth` stays
in group c and no fallback ran. The latest group a mirror is 335.4 s (`R03-G25-02.ci-mirror-a`).

## D8 — Probe

CI mode compiles the first 4 generated slots per band (positions 2 … 5) through `compileSlot`, each with the seen
keys of the band's stored slots before it, and compares each with its stored entry (model: CI probe 0.01 … 4.72 s
per band; Swift factor unknown, measured at `probe`); `VC_PROBE_FULL=1` 1,000 attempts per band (model probe-full
0.15 … 4.56 s per band), split into attempt ranges of 250 if a band case nears 30 s. `writeCurriculum` behind
`VC_WRITE_CURRICULUM=1` is the only whole-catalog compile and the one case exempt from the 30 s rule (spec
§Nonfunctional guardrails; corrected at checklist, F8, F9).

As installed, every `probeBand(probe:)` case prints `PROBE band <b> mode ci|full part <x>…<y> attempts <a>
accepted <n> rejections …` with the case's slot positions (CI) or attempt range (full) as `part`. CI mode prints its
rejections as one total (`rejections total=<n>`): `compileSlot` does not report reasons, so the total is the sum of
the accepted attempt indices. Full mode splits band index 4 into four ranges of 250 (8 cases); CI mode has 6 cases.

## Contract compile (scratch)

Stubs of the three Core files and the curriculum test helpers compiled: `swift build --package-path
Packages/ExperiencesRound03 --build-tests` complete (warnings only in other games' existing tests);
`check_public_api.py --packages Packages/ExperiencesRound03/TimeLockLabyrinth` 149 → 223 public declarations
(+74), undocumented 0; `check_documented_api.py` PASS. VisualCore +2 (D1).

## Spec amendments at plan (A1 … A6; commit 81978d9a9)

Recorded at checklist (F6) from the lead's plan notes, so that each amendment is traceable in the feature
directory (the plan commit's spec diff holds the text):

- A1 FR-R03G2003-006 and A2 the SC evidence oracles: the plain depth helper is
  `TimeLockLabyrinthSolverTests.plainNearestDepth` (TimeLockLabyrinthSolverTests.swift:423, a static of the suite
  struct that begins at :295), not `LabyrinthSolverFixtures`; a scratch call by the old name did not compile.
- A3 clarify Q12: the API baseline lines are 2 (measured, D1), not "about 4".
- A4 §Exit gates: the lift's checks (`host-vc`, `documented-api-vc`, `type-check-scan-vc`, `api-lift`,
  `host-vc-math`), `pin-set`, `script-tests-a`, `-b`, `-c` and `catalog`, named as in plan §Run-checks.
- A5 §Proposed files: `TimeLockLabyrinthOracleTests.swift` and `TimeLockLabyrinthCurriculumPinSetTests.swift`
  (two suites keep each under 60 s in the mirror log; the pin set follows R03-G18-04 and R03-G19-04).
- A6 §Assumptions: the closed level (D3) and its reason `closed` (listed among the reasons by F5).

The checklist's corrections F1 … F17 are named in `checklists/curriculum.md` with old and new text in the gate's
fix list.

## Tuning

Recorded at implement (2026-12-26) from the run-check logs; host figures from the parallel Swift Testing runner,
seconds printed and never asserted. Band numbers are band indices 0 … 4 (spec bands 1 … 5).

**Write path (`resource-write`, exit 0, `writeCurriculum` 22.4 s).** Swift compile seconds and attempts per band
beside the model's seconds; attempts and rejections equal to the model's in every band:

| Band | Seconds (model) | Attempts | Rejections |
|---|---|---|---|
| 0 | 0.06 (0.02) | 111 | ambiguous 92, duplicate 1 |
| 1 | 0.28 (0.13) | 488 | ambiguous 413, blocked 47, invalidLevel 2, outOfBand 8 |
| 2 | 0.28 (0.13) | 163 | ambiguous 136, outOfBand 9 |
| 3 | 1.55 (0.60) | 599 | ambiguous 384, blocked 136, invalidLevel 3, outOfBand 58 |
| 4 | 20.13 (7.19) | 1,220 | ambiguous 844, blocked 293, invalidLevel 1, outOfBand 64 |

Whole compile 22.37 s for 100 entries. `PROBE curriculum-digest
1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1`, `curriculum-model-digest equal`; tl-001, tl-003
and tl-100 lines equal to the model; rejection totals ambiguous 1,869, blocked 476, outOfBand 139, invalidLevel 6,
duplicate 1, equal to the model. The resource is 75,751 bytes (estimate under 100 KB). Band 4 took 20.13 s, not
under 20 s, so T-016 keeps the default: bands 0 … 3 through `bandEqualsFreshCompile(band:)` and band 4 through
`lastBandSlotsEqualFreshCompile(range:)` over the five `ProofRange` slices (whole test 29.1 s in `host-core-r3`).

**Grounding (`probe-full`, exit 0, 5.8 s for 8 cases).** 1,000 attempts per band, equal to the model's table in
every count:

| Band | Accepted | Rejections | Moves | Rounds | Kinds | Seconds |
|---|---|---|---|---|---|---|
| 0 | 143 | ambiguous 857 | 1×65, 2×78 | 0×143 | none | 0.98 |
| 1 | 38 | ambiguous 823, blocked 122, invalidLevel 9, outOfBand 8 | 2×29, 3×9 | 0×38 | none | 1.09 |
| 2 | 93 | ambiguous 816, invalidLevel 7, outOfBand 84 | 3×80, 4×13 | 0×5, 1×88 | catcher 88 | 2.60 |
| 3 | 36 | ambiguous 661, blocked 202, invalidLevel 5, outOfBand 96 | 4×26, 5×6, 6×4 | 0×12, 1×20, 2×4 | catcher 22, lock 6 | 4.00 |
| 4 | 18 | ambiguous 715, blocked 214, invalidLevel 1, outOfBand 52 | 6×10, 7×7, 8×1 | 0×1, 1×8, 2×8, 3×1 | catcher 24, lock 3 | 20.03 |

Band 4 is the sum of four ranges of 250 (5.80, 5.39, 4.41 and 4.43 s; work maximum 41,479, certificate maximum
20,740). Every band accepts; no reason outside the construction's four and no guard reason. No tuning was needed
(T-034): no band exhausts and no probe case nears 30 s; `probe-full-r2` was not run.

**CI probe (`probe`, exit 0, 4.2 s for 6 cases).** Each band's generated positions 2 … 5 equal their stored entries
(0 differ): attempts 26, 85, 11, 111 and 129 + 58; seconds 0.02, 0.08, 0.03, 0.39 and 3.00 + 0.80.

**Pin.** `host-core` and `host-core-r2` (RECORD, pin set skipped): exit 0, "172 tests in 12 suites" each (36.97 s
and 36.57 s) and the same digest 1923e77f…; pinned in `pinnedDigest`; `pin` 24 tests in 1 suite, `pin-set` "1 test
in 1 suite"; curriculum commit 093c2787a.

**Host target (`host-core-r3`).** "Test run with 173 tests in 13 suites passed after 36.777 seconds": the 113 tests
in 8 suites of R03-G20-02 plus 60 new tests in 5 suites (`TimeLockLabyrinthCompilerTests` 30,
`TimeLockLabyrinthCurriculumTests` 24, `TimeLockLabyrinthProbeTests` 3, `TimeLockLabyrinthOracleTests` 2,
`TimeLockLabyrinthCurriculumPinSetTests` 1); every R03-G20-01/02 pin unchanged. Recompile seconds of bands 0 … 3 in
`bandEqualsFreshCompile` 0.20, 1.05, 1.06 and 5.34 s. Medians of the generated moves 1.5, 2, 3, 4, 7 and idea use
(wait 98 … reach 10) equal to the model; the P1 tamper entry is tl-021 (model tl-021).

**Simulators (`core-27`, `core-26`, in parallel).** "Test run with 173 tests in 13 suites passed" on iOS 27.2
(57.9 s) and 26.5 (40.7 s), the pinned digest loaded (`PROBE curriculum-digest 1923e77f…`); run-checks 160.8 s and
161.5 s. Simulator results, not device evidence.

**CI mirror (`ci-mirror-c`).** 350.2 s, exit 0, alone, with the group c filter of `ci.yml:316` (8 games; Pendulum
Timeglass moved to group e by R03-G19-04, D7). New suites "passed after" 31.4 s (Compiler), 32.2 s (Curriculum) and
34.6 s (Oracle), each at most 60 s. No group move. The hosted `ci` run (T-044) is recorded here when it completes.

**Thirty-second rule (resolved).** The oracle case `band 4 slots 16…19` printed 32.3 … 34.7 s on its own clock in
the parallel host runs (D5) and 12.8 s serially (`oracle-serial`); the range was split into 16…17 and 18…19 as spec
§Nonfunctional guardrails allows (11c2e23bf), and the parallel `host-core-r6` and `host-core-r7` print at most 26.3 s
per case; 173 tests in 13 suites, `pin-set-r4` exit 0.
