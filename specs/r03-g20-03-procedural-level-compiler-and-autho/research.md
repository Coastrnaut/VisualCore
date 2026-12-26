# Research: R03-G20-03 — Time-Lock Labyrinth level compiler and authored curriculum

Plan-time measurements were made in a scratch copy of 52381eece (never in the repository) and on the lead's model
(`.autonomy/private/lead-scripts/g2003/`; prediction digest
a2d5719905c2c37b8bd3da907197defbb0880e2ead974f0cfe292baf87297995, catalog digest
1923e77fed8cc8b13b18881d0f712b0bb7f80a44ebbc16be9da8e65ce551d4f1; a rerun gave the same catalog digest in 8.2 s and
certified). Every figure below is a host simulation or model figure, not device evidence.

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

## D6 — Counter against solver samples

Model (`probelevels`): the first 60 probe-level counter calls per band; counter and model solver agree on all
(0 disagreements). Work per 40: band 1 344, band 2 600, band 3 1,632, band 4 15,338; band 5 283,930 (first 20) and
308,150 (next 20); max 61,567. At 19 µs per node (D5: 6,690 ms / 351,964) band 5 costs about 5.4 s and 5.9 s per
case of 20. Decision: 40 per band, band 5 in two cases of 20.

## D7 — CI

Group c (`ci.yml:316`) already names `TimeLockLabyrinth`; latest mirrors c 374.927 s (`R03-G18-04.ci-mirror-c`,
after 350.204 s at `R03-G23-02.ci-mirror-c`), a 344.125 s (`R03-G24-02.ci-mirror-a`), d 442.825 s
(`R03-G16-05.ci-mirror-d`). The bundle took 20.2 s for 113 tests at R03-G20-02. Added: proofs about 52 s serial,
compiler and probe cases measured at `probe`. Fallback group a, else group e, else a new group f (analyze A8).

## D8 — Probe

CI mode compiles the first 4 generated slots per band (positions 2 … 5) through `compileSlot`, each with the seen
keys of the band's stored slots before it, and compares each with its stored entry (model: CI probe 0.01 … 4.72 s
per band; Swift factor unknown, measured at `probe`); `VC_PROBE_FULL=1` 1,000 attempts per band (model probe-full
0.15 … 4.56 s per band), split into attempt ranges of 250 if a band case nears 30 s. `writeCurriculum` behind
`VC_WRITE_CURRICULUM=1` is the only whole-catalog compile and the one case exempt from the 30 s rule (spec
§Nonfunctional guardrails; corrected at checklist, F8, F9).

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

Recorded at implement: Swift compile time per band, attempts and rejections per band, resource bytes, the mirror
time, and whether the Swift digest equals the model's.
