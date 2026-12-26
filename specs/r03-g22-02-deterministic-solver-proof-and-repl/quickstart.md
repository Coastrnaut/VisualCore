# Quickstart: R03-G22-02 validation

Every expected value below is a model prediction from spec §Model predictions (g2202 model, `VC_REPO=<repo> python3
run_all.py` from a copy, prediction digest `f980bb4e…`); the tests that pin them are the only evidence. The one new
pin, the replay digest, read "RECORD" (printed and passing) until `host-core` and `host-core-r2` agreed; since
2026-12-26 it holds the agreed value `12dd59bc…` (equal to the model) and is compared on every run. All commands run
from the repository root, each as a `run-check` of plan.md §Compile and test plan (argument lists only).

1. Baselines before any edit: `git diff --exit-code --stat 2234da195 -- Packages/ExperiencesRound03/MoireObservatory`
   (`baseline`); `git diff --exit-code --stat 27c0aa878 HEAD -- Packages/ExperiencesRound03/MoireObservatory
   Packages/VisualCore/Sources/VisualCoreSimulation` (`baseline-head`); `python3 scripts/check_public_api.py
   --packages Packages/ExperiencesRound03/MoireObservatory --baseline .build/r03g2202-mo-api.txt --update`
   (`documented-decls-before`, "public declarations: 117; undocumented: 0").
2. Build and working-tree guards after the install (T-015): `timeout 540 swift build --package-path
   Packages/ExperiencesRound03 --build-tests` (`build`); `g2201-unchanged` (plan row 5, the ten R03-G22-01 files at
   `2234da195`); `git grep --no-index -L 'CheapestSolution(' --
   Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift` (`no-hand-composition`) and `git
   grep --no-index -L BlockJudgementMemo --
   Packages/ExperiencesRound03/MoireObservatory/Core/MoireObservatorySolver.swift` (`no-judgement-memo`), each exit 0
   with the file listed; `documented-decls` ("public declarations: 146; undocumented: 0"), `documented-api`,
   `type-check-scan`.
3. Moire Observatory on the host: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter
   MoireObservatoryCoreTests` (`host-core`, then `host-core-r2`, `host-core-r3`) — every R03-G22-01 test unchanged
   (69 tests, 24 pins); 117 tests in 8 suites (solver 28, replay 16, probe 4; logged so by all three runs on
   2026-12-26), and:
   - fx-small solved in 4 edits (l1 r0, l1 o1, l2 r2, l2 o1; target `2/1,0/1,2/1`, `solved:2`), 1 solution, work
     353 (= node bound; tree 993), 272 certificate entries (0: 264, 1: 1, 2: 6) proving 1, contrast l1 r1
     `missing:5.2`; the commit after witness and contrast `failedCommit:missing:5.2`;
   - pair 2 edits (l1 r1, l1 o0; keeps `3/2,1/0` over `3/2,7/0`), 2 solutions, work 41; trio 4 edits, 3 solutions,
     work 177 (bound 417); quad 3 edits, 2 solutions, work 73; locked 1 edit (l2 r0, target `4/2,5/0,0/1`), 1
     solution, work 49; tight 1 edit (l1 o3), 2 solutions, work 41, contrast l1 r0 `strays:1`; wide 5 edits, 36
     solutions, work 1,345 (bound 27,417; tree 605,721), 1,066 entries proving 36;
   - cx-parity `unsolvable`, work 1, 1 entry `[]` by constraint 0; cx-forbidden and cx-strays `unsolvable`, work 25,
     16 entries each (0: 8 with 1: 8, and 0: 8 with 2: 8), all proving 0;
   - cx-flag (`ffed223f…`) solved in 1 edit with `contradictsFlag` true, play `impossible`, `verify` false; fx-b3
     (`1652acc2…`) refused at its fourth edit (`budgetExhausted`), `verify` false; cx-ring (`d9cbf271…`) 1 edit (l0
     r4, target `4/0,4/0`, `solved:3`), 5 solutions, work 33, contrast l0 r0 `missing:1.0`, while ring rows keep
     `0/2,4/0` (2 edits, cost 2); the half-decided judge reports fx-small `unsolvable` after 42 nodes;
   - trivial: fx-small from `2/1,0/1,2/1` (contrast l1 r1 `missing:5.2`), tight from `1/0,2/3` (l1 r0 `strays:1`), pair
     from `3/2,1/0` (l1 r0 `missing:2.4`), locked from `4/2,5/0,0/1` (l2 r1 `missing:4.4`), each with its level's work;
     skips: sf-05 contrast l0 o1 `missing:0.0` after l0 r1 … r7, sf-06 contrast l0 r1 `missing:4.2` after l0 r0;
   - budgets: fx-small 1 and 352 undecided, 353 solved; trio 176 / 177; cx-forbidden 24 undecided, 25 unsolvable; wide
     1,344 / 1,345; worst 32,760 undecided, 32,761 (the default) unsolvable with 27,496 entries (0: 23,400, 2: 4,096);
     no budget equals 40,000 on fx-small (work 353); `defaultBudget` ≥ the node bound 32,761;
   - refusals: budgets 0 and 100,000,001; budget 0 with a non-board start `.budget(0)`; six non-board starts of
     fx-small (2 layers, 4 rotations, rotation 8, offset 3 on period 3, offset −1, l0 changed) `.start("board")`;
     `4/2,5/0,3/4` on locked accepted;
   - node bound: work ≤ bound ≤ tree on the 26 model levels; equal to the bound on 17 (16 counted in
     `workNeverExceedsTheNodeBound`, worst in its own test) and to the tree on 10;
   - tampered fx-small certificates: `gap(entry: 5)`, `notSolved(entry: 1)`, `notViolated(entry: 10)`,
     `notViolated(entry: 0)`, entry 0 as a solution `.size`, domain sizes 8 per variable `.size`; tampered fx-small
     witnesses, each `verify` false: a dropped edit (replays to `2/1,0/1,2/3`), a target one edit off
     (`2/1,1/1,2/1`, `missing:5.2`), a changed count (5 against 4 edits);
   - 12 seeded levels: 3 unsolvable (sf-01, sf-07, sf-09), 3 unique (sf-10, sf-11, sf-12), 6 several;
     `PuzzleValidator` agrees on fx-small, locked, sf-10, sf-11, sf-12 (explored 768, 40, 1,280, 12, 768);
   - replay: the 22-action list with all 9 refusal reasons; digest `12dd59bc…` (the model's, pinned after the two
     agreeing runs), action 7 with rotation 4 `52409c87…`, empty list `1fb6443b…`, the fx-small witness's 5 actions
     `e6b6ed95…`.
4. Probe: `timeout 540 swift test --package-path Packages/ExperiencesRound03 --filter MoireObservatorySolverProbeTests`
   (`probe`) — `PROBE replay-digest <hex>`, `PROBE replay-digest-action7-r4 <hex>`, `PROBE replay-digest-empty <hex>`,
   `PROBE fx-small-ms <n>`, `PROBE wide-ms <n>`, `PROBE wide-work 1345`, `PROBE worst-ms <n>`, `PROBE worst-work
   32761`. If `worst-ms` exceeds 12,500 or `worstLevelAttainsTheNodeBound` takes more than 25 s in a host-core log,
   the clarify fallback applies (plan §The worst level). On 2026-12-26: `fx-small-ms 10`, `wide-ms 65`, `worst-ms
   1693`, `worst-work 32761`; the test printed 7,095 / 6,530 / 4,048 ms; no fallback.
5. Pin: `git grep --no-index -L 'pinnedReplayDigest: String = "RECORD"' --
   Packages/ExperiencesRound03/MoireObservatory/CoreTests/MoireObservatoryReplayTests.swift` (`pin-set`, lists the file
   and exits 0 once pinned; pinned 2026-12-26 at the solver commit `a6597104c`). Not `grep -L`, which exits 1 when it
   lists a file (plan §Absence checks).
6. VisualCore untouched: `python3 scripts/check_public_api.py` (`api`, PASS; the rule is that this gate adds no line:
   6512 on 2026-12-26, R03-G17-04's lift not landed; 6513 once it lands); `git diff --exit-code --stat 27c0aa878 --
   Packages/VisualCore/Sources/VisualCoreMath Packages/VisualCore/Sources/VisualCoreParameters
   Packages/VisualCore/Sources/VisualCoreSimulation Packages/VisualCore/Tests/VisualCoreMathTests
   Packages/VisualCore/Tests/VisualCoreParametersTests Packages/VisualCore/Tests/VisualCoreSimulationTests`
   (`vc-unchanged`).
7. Simulators: `python3 scripts/xcodebuild_package.py --package Packages/ExperiencesRound03 --scheme
   ExperiencesRound03-Package --destination sim-27.2 --action test --only-testing MoireObservatoryCoreTests
   --result-name r03-g22-02-core-27` (and `sim-26.5`, `r03-g22-02-core-26`), a parallel pair, each with non-zero
   counts of the three new suites and the pinned digest.
8. Closing checks: the group c mirror (the rule: its `--filter` value is group c's committed filter, read from
   `.github/workflows/ci.yml` at run time and copied as one argument; 13 games at line 312 on 2026-12-26, 12 once
   R03-G17-04 moves `PhotonOrchard` to group a; a warning above 432 s; `ci.yml` edited only past 459 s; run on
   2026-12-26 with `PhotonOrchard` in it: 455.12 s against 382.19 s last, the warning recorded, no edit), `reference-1`
   and `reference-2` (each alone), `script-tests-a`, `-b` and `-c` (alone), `docs`, `ci-read`, then `catalog` last.
