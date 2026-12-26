# Data model: R03-G24-02 — Snowflake Foundry solver, proof and replay

As installed (reconciled 2026-12-26, T-R03G2402-031): every entity below is declared in the solver commit `485d89b14`
at the file and line given (`Solver` = `Core/SnowflakeFoundrySolver.swift`, `Replay` =
`Core/SnowflakeFoundryReplay.swift`, `SolverTests` and `ReplayTests` the two test files in `CoreTests`);
contracts/solver.md lists every declaration. No VisualCore entity is added or changed (`vc-unchanged` exit 0, empty
stat). Values are the g2402 model's (spec §Model predictions; prediction digest `a24fe8e1…`), each one reproduced by
the plan-time scratch compile (research §1) and asserted by the installed suites, which passed in `host-core`,
`host-core-r2`, `host-core-r3`, `core-27` and `core-26` ("119 tests in 8 suites" in each).

## SnowflakeFoundryCore

| Entity | Fields | Rules |
|---|---|---|
| `SnowflakeFoundrySolverError` (`Solver:21`) | `budget(Int)`, `start(String)` | `ReasonCodedError`, reason code `r3-g24.solver`; budget (1 … 100,000,000) before the board; `start` carries `"board"` |
| `SnowflakeFoundryContrast` (`Solver:34`) | `move: SnowflakeFoundryEdit`, `reason: SnowflakeFoundryJudgement` | the first move of `SnowflakeFoundryPuzzle.moves(in: target)` whose rule does not solve; `reason` = `physicalJudge` (`missing` or `excess`), never `solved` or `impossible`; on the 19 solvable model levels the first listed move |
| `SnowflakeFoundryWitness` (`Solver:53`) | `target: SnowflakeFoundryRule`, `moves: [SnowflakeFoundryEdit]`, `changedEntries: Int`, `solutionCount: Int`, `work: Int`, `contrast: SnowflakeFoundryContrast?`, `certificate: ProductRefutation?`, `contradictsFlag: Bool` | public init of all eight fields (`Solver:72`; tests build tampered copies); `moveCount = moves.count` (= `changedEntries`, 0 … 6); `isUnique = solutionCount == 1` (1 … 729); `target` a board with `physicalJudge` `solved`; `moves` in ascending dial order, one per changed free dial, no locked dial; `work` 1 … 1,093 for a valid level; `certificate` never nil for a valid level (at most 729 entries); `contradictsFlag = level.certifiedImpossible` |
| `SnowflakeFoundrySolverResult` (`Solver:95`) | `solved(SnowflakeFoundryWitness)`, `trivial(SnowflakeFoundryWitness)`, `unsolvable(work:certificate:)`, `undecided(work:)` | `trivial` exactly when the kept cost is 0 (never from a level's own start); no `stranded` case |
| Search entry vector (`startValues`, `Solver:196`) | `[Int]`, length F (free dials, 1 … 6), each 0 … 2 | variable i ↔ dial `freeDials[i]`, ascending; locked dials are not variables |
| Board (`SnowflakeFoundryPuzzle.isBoard`, `Solver:236`) | `SnowflakeFoundryRule` | `isBoard`: exactly 6 dials, each 0 … 2, every locked dial at its stored value (a locked index outside the level gives false, never a trap); 3^F boards (729 for fx-small, 81 for locked, 243 for cx-pinned, 9 for sf-12) |
| Certificate (checked by `verifyCertificate`, `Replay:96`) | `ProductRefutation` (`domainSizes`, entries `deadEnd(prefix:constraint:)` / `solution(_:)`) | `domainSizes == domainSizes(level)` (3 per free dial); constraint 0 (a target cell surely empty) or 1 (a cell outside the target surely ice) on any prefix; entries = dead ends + solutions; checked from the level alone |
| Node bound (arithmetic, tests: `wholeTree`, `SolverTests:231`; test 20 `workNeverExceedsTheNodeBound`, `SolverTests:939`) | F free dials | work = 1 + 3 · L (L the live proper prefixes) ≤ 1 + Σ_(k = 1 … F) 3^k (the whole tree) ≤ 1,093; largest found 898 (`r03-g24-worst`) |
| Replay digest (`digest`, `Replay:27`) | `String`, 64 lowercase hex | `FingerprintChain` over the play's `fingerprint` before the first action and after each: actions + 1 fingerprints; model `b014f566…` for the 22-action list on `r03-g24-locked`; `host-core` and `host-core-r2` printed `b014f566e4dfbe6b9a68155316b2d72e718daf9516c33d4f8d09ebbdb306f106` identically and it is pinned (`pinnedReplayDigest`, `ReplayTests:187`), compared in `host-core-r3`, `core-27` and `core-26`; action 7 set to k3→2 `00b2a043…`; empty list `3b2e75fd…`; locked's witness (3 actions) `425de14c…`; the last three printed equal to the model in every log of the target |
| R03-F07 parts (`pipelineParts`, `Replay:114`) | `(solution: [SnowflakeFoundryEdit], shortest: Int, explored: Int)` | (moves, move count, work) |
| Search shape (internal; `searched`, `Solver:141`) | `sizes: [Int]` from `searched` | equal to `domainSizes(level)`: F entries of 3, 1 … 6 entries |

## Model levels (26; spec §Model predictions)

| Group | Levels | Results |
|---|---|---|
| R03-G24-01 fixed | fx-small, cx-symmetry, cx-reach, cx-twins, solo, locked, plain, thaw, wide, tight | 7 solved, 3 unsolvable; works 25, 10, 1, 25, 25, 13, 91, 49, 79, 37 |
| Data-only | cx-pinned, cx-short, cx-flag, worst | unsolvable (19); solved, `verify` false (25); solved, `contradictsFlag` (13); solved, 486 solutions (898) |
| Seeded (seed 2402) | sf-01 … sf-12 | 3 unsolvable (sf-02, -07, -09), 3 unique (sf-10, -11, -12), 6 several; works together 360 |

All 26: 19 solvable, 7 unsolvable, 628 solving rules, 10,620 rules over the free dials, works 1,670 together (as
asserted by `modelTableHoldsOnEveryLevel`, `SolverTests:544`, which passed in every log).

## Test fixtures (format)

| Item | Format |
|---|---|
| Fixed levels | `SnowflakeFoundryFixtures.fxSmall()` … `tight()`, `all()` (R03-G24-01, read-only; `SnowflakeFoundryTestFixtures.swift:86 … 162`) |
| Data-only levels | `SnowflakeFoundrySolverFixtures` (`SolverTests:93`): `cxPinned()` (`:100`; tight's data with dial 5 locked at 2, flagged; `95faa7f6da886ae09f4c971c757fcde8ed9ccea118140fd41668040bbdb6a289`), `cxShort()` (`:108`; fx-small's data with budget 3; `1fad8986f727e49b3c73c6221137ea8c4c235f78167d5e8d8825189954fd3749`), `cxFlag()` (`:115`; locked's data, flagged; `02cbfc863cbd40bdfcc60c63bd4a93b55c150a69f3037a17f74636f1a8f2e5b3`), `worst()` (`:123`; mould 1,1,1,1,1,1, seed 1.0, 7 ticks, start `111111`, no lock, target 1.0, budget 40; `2457ce1a0164c7f6027dcdf562694e2ee98499deb589b2b1cb06aaecdbcdbe6f`) through the level initializer |
| Seeded levels | `SnowflakeFoundrySolverFixtures.sf(_ n: Int)` (`SolverTests:144`), n 1 … 12 (other n: `preconditionFailure`), through `make(_:mould:seeds:ticks:start:locked:budget:flagged:target:)` (`:134`) with id `sfID(_:)` (`:129`) ("r03-g24-sf-<nn>"); the literals of spec §Model predictions (cells as "q.r" texts through `SnowflakeFoundryFixtures.cells`, sorted row-major); fingerprints of the model output (sf-01 `f411169b…` … sf-12 `c9dbdda8…`) |
| Expected rows | `SnowflakeFoundryModelRow` (`SolverTests:22`, `init?(line:)` `:57`; id, kind, edits `k<n>-><v>`, budget, solutions, work, entries, dead ends per constraint, start line, start judgement, target line, contrast text, breadth-first discovered count, reach, verifies, flagged), parsed in a loop by `rows()` (`:287`) from the 26 `;`-separated lines of `static let table` (`:247`, split from the private multi-line `tableText`, `:250 … 284`), in the line format of contracts/solver.md §Tests (analyze A4); the lines are §Model rows |
| Plain count | `SnowflakeFoundrySolverFixtures.plainCount(_:)` (`SolverTests:206`): the rules of `SnowflakeFoundryFixtures.allRules` whose `SnowflakeFoundryPlain.judgeText(level, rule.dials)` is "solved" (physical, flag ignored) |
| Breadth-first oracle | `SnowflakeFoundrySolverFixtures.breadthFirst(_:)` (`SolverTests:215`): `PuzzleShortestPath.search(SnowflakeFoundryPuzzle(level:), from: level.startRule, budget: 729, isGoal: isSolved)`; length, target and discovered count, nil when exhausted or refused (clarify Q14; test-only) |
| Node bound | `SnowflakeFoundrySolverFixtures.wholeTree(_:) -> Int` (`SolverTests:231`; 1 + Σ 3^k over the free dials) and the live-prefix count of solver test 20 |
| Replay script | internal `enum SnowflakeFoundryReplayScript` in `SnowflakeFoundryReplayTests.swift` (`:47`): `static let table: [String]` (`:52`; 22 `;`-separated rows of 9 fields: kind, dial id, value, tick, expected result `ok` or the refusal reason, cue, rule line, edits, outcome text; spec §Model predictions' replay table), `static let actions: [SnowflakeFoundryAction]` (`:78`; built in a loop by `build()` `:90` over `fields(_:)` `:81`), `static func actionSevenV2() -> [SnowflakeFoundryAction]` (`:110`) |

State transitions: none (pure functions). The play's transitions (R03-G24-01) are only replayed.

Validation order of `solve`: budget → board → search. Result order: shared refusal → `.budget` or `undecided(work: 0)`;
nil outcome → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best → `unsolvable`; `rule(level, values:
best)` nil, `physicalJudge` not `solved`, `steps` nil or a step index outside the variables → `undecided(work:)`; cost
0 → `trivial`; else `solved`.

## Model rows (26; analyze A6)

Copied at analyze (2026-12-26) from the g2402 model's output, whose prediction digest `a24fe8e1…` was re-computed
from that output and is equal, so the record does not depend on the private model folder: each level's full
fingerprint and its `table` line in the format of contracts/solver.md §Tests (start rule and start judgement, dead ends
per constraint `c0,c1`, breadth-first discovered count, reach, `verify`, flag). The ten fixed fingerprints equal
R03-G24-01's pins (`SnowflakeFoundryLevelTests.swift:35 … 46`); solver test 1 asserts the other 16. Sums: works 1,670,
solutions 628, reach 10,620, 17 lines with `verifies` true. As installed the 26 `table` lines
(`SnowflakeFoundrySolverTests.swift:251 … 283`, a trailing backslash continuing a line) and the 16 fingerprints of
`fingerprints` (`:327`) equal this table; every row held on the first run (research §Tuning).

| Level | Fingerprint | `table` line |
|---|---|---|
| `r03-g24-fx-small` | `29b5a709c233b79670f511730c6c63a55b3c3e2da67f890ade14fa5cad67f387` | `r03-g24-fx-small;solved;k2->1,k3->2,k4->0,k6->1;6;1;25;17;10,6;100220;missing:1.-2;112021;k1->0 missing:1.-3;408;729;true;false` |
| `r03-g24-cx-symmetry` | `31a7398dfa45aaa19aca0a5a51ed8cfb43810b661cfab19a3cc2ccbadf01a8c1` | `r03-g24-cx-symmetry;unsolvable;-;4;0;10;7;2,5;100000;excess:0.-2;-;-;-;729;false;true` |
| `r03-g24-cx-reach` | `4cdb8734ded0f842f989a1e519d39530120d89721d2b7df6afac4302d07b8608` | `r03-g24-cx-reach;unsolvable;-;4;0;1;1;1,0;100220;missing:0.-3;-;-;-;729;false;true` |
| `r03-g24-cx-twins` | `d365516a067360d0192f779abe604bb44bf878d2f99f283c3b2dba698e5ee523` | `r03-g24-cx-twins;unsolvable;-;6;0;25;17;8,9;100220;missing:-1.0;-;-;-;729;false;true` |
| `r03-g24-solo` | `589e39336ff6097431175a7b3748a16eec4b00d9a46a95cb9fd1dca72f8f1863` | `r03-g24-solo;solved;k1->1,k2->0,k3->0;5;1;25;17;9,7;211122;missing:1.-3;100122;k1->0 missing:1.-3;114;729;true;false` |
| `r03-g24-locked` | `1fb5f9a22c8736cc469af50bbbe751a2cdc74bde91f4897256af5602e9ce92e4` | `r03-g24-locked;solved;k3->0,k4->1;3;1;13;9;3,5;101202;missing:0.1;100102;k3->1 excess:0.3;11;81;true;false` |
| `r03-g24-plain` | `1341d3b368ee44e82fdedb401e1ba19e3719e6ee3e8769b40b4831348493930e` | `r03-g24-plain;solved;k1->1,k2->0,k3->0;6;2;91;61;30,29;211121;missing:0.-3;100121;k1->0 missing:0.-3;114;729;true;false` |
| `r03-g24-thaw` | `65b9a92cfab840951efffcc5d6ef0140fd2e6c7cf94b593ee0de3659a02e3afd` | `r03-g24-thaw;solved;k1->1,k2->0,k3->2;5;1;49;33;21,11;210122;missing:-2.-1;102122;k1->0 missing:-1.-2;115;729;true;false` |
| `r03-g24-wide` | `655d35e69d35808a4b83f10c775164e29c502d1afae8ded365efb8781980dcad` | `r03-g24-wide;solved;k1->1,k2->1,k3->2,k5->2,k6->1;40;1;79;53;47,5;000000;missing:0.-6;112021;k1->0 missing:0.-6;496;729;true;false` |
| `r03-g24-tight` | `2ce2570c4a9c13a1e4077757c1d60f796124b2fc42798eb345811780a7c41538` | `r03-g24-tight;solved;k6->0;1;2;37;25;8,15;110222;missing:-1.0;110220;k1->0 missing:0.-2;12;729;true;false` |
| `r03-g24-cx-pinned` | `95faa7f6da886ae09f4c971c757fcde8ed9ccea118140fd41668040bbdb6a289` | `r03-g24-cx-pinned;unsolvable;-;1;0;19;13;8,5;110222;missing:-1.0;-;-;-;243;false;true` |
| `r03-g24-cx-short` | `1fad8986f727e49b3c73c6221137ea8c4c235f78167d5e8d8825189954fd3749` | `r03-g24-cx-short;solved;k2->1,k3->2,k4->0,k6->1;3;1;25;17;10,6;100220;missing:1.-2;112021;k1->0 missing:1.-3;408;729;false;false` |
| `r03-g24-cx-flag` | `02cbfc863cbd40bdfcc60c63bd4a93b55c150a69f3037a17f74636f1a8f2e5b3` | `r03-g24-cx-flag;solved;k3->0,k4->1;3;1;13;9;3,5;101202;missing:0.1;100102;k3->1 excess:0.3;11;81;false;true` |
| `r03-g24-worst` | `2457ce1a0164c7f6027dcdf562694e2ee98499deb589b2b1cb06aaecdbcdbe6f` | `r03-g24-worst;solved;k1->0;40;486;898;599;0,113;111111;excess:0.-1;011111;k1->1 excess:0.-1;2;729;true;false` |
| `r03-g24-sf-01` | `f411169b1cd5295ec55e41cfed342d22d41cad60fba6433e2e2c00ecc8200fa3` | `r03-g24-sf-01;solved;k1->0;1;54;85;57;0,3;110111;excess:1.-2;010111;k1->1 excess:1.-2;2;81;true;false` |
| `r03-g24-sf-02` | `92be94d42f61aba59af7702bdd60f2d3ff0e7c961b00515bbb75146417d17741` | `r03-g24-sf-02;unsolvable;-;4;0;4;3;2,1;011121;missing:-1.-1;-;-;-;81;false;true` |
| `r03-g24-sf-03` | `7f88e38ea4ebee40c74387e2e3aaa5c33983b5334bcfbcffc0b5a84f73d9b844` | `r03-g24-sf-03;solved;k2->1;1;18;34;23;5,0;021112;missing:0.-1;011112;k2->0 missing:0.-1;3;81;true;false` |
| `r03-g24-sf-04` | `a2142a472b6b657348e0f65a8c3f777b15a5afecfa94dcd2e524428bf3ca3a78` | `r03-g24-sf-04;solved;k1->1,k2->1,k3->2;3;6;19;13;2,5;000102;missing:0.1;112102;k1->0 missing:1.1;35;81;true;false` |
| `r03-g24-sf-05` | `16272c90e00439ac5732d6325fe0a700150dbb18dc6b823ca831e95719ad8667` | `r03-g24-sf-05;solved;k2->1;2;27;43;29;2,0;120112;missing:0.0;110112;k2->0 missing:0.0;3;81;true;false` |
| `r03-g24-sf-06` | `119d41b524ce08b8b33462c9434def7a46411763238cd198b584fb1cd42fb222` | `r03-g24-sf-06;solved;k3->2;2;18;43;29;2,9;101012;excess:1.0;102012;k3->0 excess:1.0;3;81;true;false` |
| `r03-g24-sf-07` | `55e9f86367596e453213ca3c15736c74e34a4bdf97e2776dd7dcf5f3d0cd92f4` | `r03-g24-sf-07;unsolvable;-;6;0;4;3;2,1;121020;excess:-1.-1;-;-;-;729;false;true` |
| `r03-g24-sf-08` | `7cb3a5532daaede1ec70683e623f9b30035adebb3331b93b86c164fa8611e5d9` | `r03-g24-sf-08;solved;k2->2;2;5;19;13;4,4;110022;missing:0.-2;120022;k2->0 excess:0.-3;3;81;true;false` |
| `r03-g24-sf-09` | `bac74d445f6e44128c9a9757252c7227cc5fbef9f5ee157f8ea51ae93b095e8f` | `r03-g24-sf-09;unsolvable;-;3;0;7;5;2,3;010202;missing:-2.-1;-;-;-;81;false;true` |
| `r03-g24-sf-10` | `62e5fc06ff929e49cc7a4c6ee75aa89107bbfbcfe2b9e9018f815aa8e0332fc9` | `r03-g24-sf-10;solved;k4->2,k6->1;3;1;58;39;30,8;111010;excess:2.-2;111211;k1->0 missing:1.-2;68;729;true;false` |
| `r03-g24-sf-11` | `8a12418a8ac8b6abfac69cd3b01631e637b179f52976a7af9ca2b7df1f20ee4d` | `r03-g24-sf-11;solved;k1->0,k2->1;2;1;37;25;23,1;200120;missing:2.-3;010120;k1->1 excess:-1.0;10;81;true;false` |
| `r03-g24-sf-12` | `c9dbdda8505853d0d2f5c9345c6ebef425b7a711662831ef793c63e2267bf101` | `r03-g24-sf-12;solved;k1->1,k5->1;4;1;7;5;4,0;020120;missing:3.-3;120110;k1->0 missing:3.-3;7;9;true;false` |
