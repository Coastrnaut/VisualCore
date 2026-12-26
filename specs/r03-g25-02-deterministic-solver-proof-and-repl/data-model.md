# Data model: R03-G25-02 — Geode Locksmith solver, proof and replay

As installed (reconciled 2026-12-26, T-R03G2502-030): every entity below is declared in the solver commit `3451c631e` at
the file and line given (`Solver` = `Core/GeodeLocksmithSolver.swift`, `Replay` = `Core/GeodeLocksmithReplay.swift`,
`SolverTests` and `ReplayTests` the two test files in `CoreTests`); contracts/solver.md lists every declaration. No
VisualCore entity is added or changed (`vc-unchanged` exit 0, empty stat). Values are the g2502 model's (spec §Model
predictions; prediction digest `b0d6decd…`), each one reproduced by the plan-time scratch compile (research §1) and
asserted by the installed suites, which passed in `host-core`, `host-core-r2`, `host-core-r3`, `core-27` and `core-26`
("120 tests in 8 suites" in each).

## GeodeLocksmithCore

| Entity | Fields | Rules |
|---|---|---|
| `GeodeLocksmithSolverError` (`Solver:22`) | `budget(Int)`, `start(String)` | `ReasonCodedError`, reason code `r3-g25.solver`; budget (1 … 100,000,000) before the board; `start` carries `"board"` |
| `GeodeLocksmithContrast` (`Solver:35`) | `move: GeodeLocksmithEdit`, `reason: GeodeLocksmithJudgement` | the first move of `GeodeLocksmithPuzzle.moves(in: target)` whose state does not solve; `reason` = `physicalJudge` (`missing` or `excess`), never `solved` or `impossible`; on the 18 solvable model levels the first listed move (the first free ring +1) |
| `GeodeLocksmithWitness` (`Solver:52`) | `target: GeodeLocksmithState`, `moves: [GeodeLocksmithEdit]`, `changedEntries: Int`, `solutionCount: Int`, `work: Int`, `contrast: GeodeLocksmithContrast?`, `certificate: ProductRefutation?`, `contradictsFlag: Bool` | public init of all eight fields (`Solver:71`; tests build tampered copies); `moveCount = moves.count` (0 … 18, the ring-and-line distance from the start); `changedEntries` the variables that differ (0 … 5; fx-small 4 edits over 3 entries); `isUnique = solutionCount == 1` (1 … 9,072); `target` a board with `physicalJudge` `solved`; `moves` ±1 edits in the shared steps' order (the normal's turns, the offset's shifts, then each free ring inside out), no locked ring; `work` 1 … 10,885 for a valid level; `certificate` never nil for a valid level (at most 9,072 entries); `contradictsFlag = level.certifiedImpossible` |
| `GeodeLocksmithSolverResult` (`Solver:95`) | `solved(GeodeLocksmithWitness)`, `trivial(GeodeLocksmithWitness)`, `unsolvable(work:certificate:)`, `undecided(work:)` | `trivial` exactly when the kept cost is 0 (never from a level's own start); no `stranded` case |
| Search vector (`startValues`, `Solver:196`; `wraps` `:206`) | `[Int]`, length 2 + free rings (2 … 5) | [normal 0 … 5, offset + R 0 … 2R, then free ring turns 0 … 5 inside out]; locked rings are not variables; `wraps` [true, false, true …] |
| Board (`GeodeLocksmithPuzzle.isBoard`, `Solver:271`) | `GeodeLocksmithState` | `isBoard`: exactly R turns, each 0 … 5, every locked ring at its stored turn (a locked index outside 0 ..< R gives false, never a trap; a loaded level never holds one, `GeodeLocksmithLevel.swift:428 … 430`; analyze A3), a normal 0 … 5, an offset −R … R; 6 · (2R + 1) · 6^free boards (1,080 for fx-small, 180 for locked, 30 for cx-pinned, 9,072 for deep) |
| Certificate (checked by `verifyCertificate`, `Replay:89`) | `ProductRefutation` (`domainSizes`, entries `deadEnd(prefix:constraint:)` / `solution(_:)`) | `domainSizes == domainSizes(level)` ([6, 2R + 1, 6 …]); constraint 0 (a target cell surely missing) or 1 (a crystal surely in the key outside the target) on prefixes of length ≥ 2; entries = dead ends + solutions; checked from the level alone |
| Node bound (arithmetic, tests: `wholeTree`, `SolverTests:227`; test 21 `workNeverExceedsTheNodeBound`, `SolverTests:1007`) | sizes s₀ … s_(n−1) | work = 1 + Σ over live proper prefixes of the next size ≤ 1 + Σ_(k = 1 … n) Π_(j < k) s_j (the whole tree): 1,297 for R = 2 with two free rings, 10,885 for R = 3 with three; largest found 3,145 (`r03-g25-worst`) |
| Edit distance (internal; `Solver:228`) | `editDistance(level, from:, to:) -> Int?` | Σ of `RingTurns.costRows(from: vector(from), sizes:, wraps:)` at vector(to); nil unless both are boards; equals the breadth-first distance over `GeodeLocksmithPuzzle` (asserted on the 18 solvable levels by solver test 5) |
| Replay digest (`digest`, `Replay:22`) | `String`, 64 lowercase hex | `FingerprintChain` over the play's `fingerprint` before the first action and after each: actions + 1 fingerprints; model `ac62c557…` for the 27-action list on `r03-g25-locked`, `host-core` and `host-core-r2` printed `ac62c5579444af09016657f9b2a7a796ed54639f57704f8e334a3ac3e6090a3e` identically and it is pinned (`pinnedReplayDigest`, `ReplayTests:235`), compared in `host-core-r3`, `core-27` and `core-26`; action 15 turned g1− `39a9eed1…`; empty list `157f6a5d…`; locked's witness (4 actions) `26fc2c3c…`; the last three printed equal to the model in every log of the target, never asserted |
| R03-F07 parts (`pipelineParts`, `Replay:109`) | `(solution: [GeodeLocksmithEdit], shortest: Int, explored: Int)` | (moves, move count, work) |
| Search shape (internal; `searched`, `Solver:138`) | `sizes: [Int]` from `searched` | equal to `domainSizes(level)`: 2 … 5 entries |

## Model levels (26; spec §Model predictions)

| Group | Levels | Results |
|---|---|---|
| R03-G25-01 fixed | fx-small, cx-mass, cx-shape, cx-cleave, solo, locked, plain, deep, wide, tight | 7 solved, 3 unsolvable; works 145, 121, 121, 97, 55, 49, 97, 211, 175, 169 |
| Data-only | cx-pinned, cx-short, cx-flag, worst | unsolvable (37); solved, `verify` false (145); solved, `contradictsFlag` (49); unsolvable (3,145) |
| Seeded (seed 2502) | sd-01 … sd-12 | 3 unsolvable (sd-09, -10, -11), 3 unique (sd-01, -03, -12), 6 several; works together 1,812 |

All 26: 18 solvable, 8 unsolvable, 41 solving states, 79,806 states over the free coordinates, works 6,428 together,
certificates 5,351 entries together (as asserted by `modelTableHoldsOnEveryLevel`, `SolverTests:573`, which passed in
every log).

## Test fixtures (format)

| Item | Format |
|---|---|
| Fixed levels | `GeodeLocksmithFixtures.fxSmall()` … `tight()`, `all()` (R03-G25-01, read-only; `GeodeLocksmithTestFixtures.swift:85 … 160`) |
| Further levels (analyze A4) | the lock-free copy of `r03-g25-locked` (id `r03-g25-locked-free`, inside solver test 14 only, `SolverTests:1224 … 1227`) and `ReplayLevels.fxSmallBudgetFour()` (id `r03-g25-fx-small-b4`, `ReplayTests:207`, replay test 8), both through `GeodeLocksmithFixtures.level`, literals in contracts/solver.md §Tests |
| Data-only levels | `GeodeLocksmithSolverFixtures` (`SolverTests:94`): `cxPinned()` (`:100`; locked's data with both rings locked, flagged; `74f004640b102d1f1d22d20e40226a3832e83afd0362a46d31ce6dbf6cb4704a`), `cxShort()` (`:106`; fx-small's data with budget 3; `b249cc15ccd19516d81d5f743810a9a00806b1b7e47a86eb24140b7f5811c218`), `cxFlag()` (`:112`; locked's data, flagged; `4beb07fb6b6136a0d9495a209cbb05413291aaa4370d24f74f4ac54ba89d50c7`), `worst()` (`:119`; R 3, the 30 crystals of spec §Model predictions, start `000/0/-3`, no lock, the 18-cell target of rings 1 and 2, budget 40, flagged; `539d8d2e566e7618e407ba30237fc3214ae473326ed3eabf094bf471b0642385`), each through `GeodeLocksmithFixtures.level(_:rings:crystals:start:locked:target:budget:certified:)` |
| Seeded levels | `GeodeLocksmithSolverFixtures.sd(_ n: Int)` (`SolverTests:142`), n 1 … 12 (other n: `preconditionFailure`), through `make(_:rings:crystals:start:locked:budget:flagged:target:)` (`:134`) with id `sdID(_:)` (`:129`) ("r03-g25-sd-<nn>"); the literals of spec §Model predictions (crystals and target as row-major "q.r" texts, the start a model line, locked rings as indices); fingerprints of the model output (sd-01 `76778d49…`, sd-02 `4b85c6a5…`, sd-03 `3986a9fc…`, sd-04 `170c3506…`, sd-05 `6f721e76…`, sd-06 `0cb2f2f3…`, sd-07 `cf0c9314…`, sd-08 `eb276b3d…`, sd-09 `6b1595f4…`, sd-10 `1339c0f9…`, sd-11 `fe712717…`, sd-12 `0ba990a9…`; the tests hold all 64 digits) |
| Expected rows | `GeodeLocksmithModelRow` (`SolverTests:21`, `init?(line:)` `:58`; id, kind, edits `cut±` / `shift±` / `g<k>±`, budget, changed, solutions, work, entries, dead ends per constraint, start line, start judgement, target line, contrast text, breadth-first discovered count, reach, verifies, flagged), parsed in a loop by `rows()` (`:296`) from the 26 `;`-separated lines of `static let table` (`:247`, split from the private multi-line `tableText`, `:250 … 293`), in the line format frozen in contracts/solver.md §Tests (analyze A2); the lines are §Model rows (analyze A1) |
| Plain count | `GeodeLocksmithSolverFixtures.plainCount(_:)` (`SolverTests:203`): the states of `GeodeLocksmithFixtures.allStates` whose `GeodeLocksmithPlain.judgeText(level, state)` is "solved" (physical, flag ignored) |
| Breadth-first oracle | `GeodeLocksmithSolverFixtures.breadthFirst(_:)` (`SolverTests:211`): `PuzzleShortestPath.search(GeodeLocksmithPuzzle(level:), from: level.startState, budget: 9,072, isGoal: isSolved)`; length, target and discovered count, nil when exhausted, unfinished or refused (Q14; test-only) |
| Node bound | `GeodeLocksmithSolverFixtures.wholeTree(_:) -> Int` (`SolverTests:227`; 1 + Σ_k Π_(j < k) s_j over `domainSizes`) and the live-prefix count of solver test 21 |
| Replay script | internal `enum GeodeLocksmithReplayScript` in `GeodeLocksmithReplayTests.swift` (`:52`): `static let table: [String]` (`:57`; 27 `;`-separated rows of 9 fields: kind (`turnRing`, `turnCut`, `shiftCut`, `undo`, `redo`, `restart`, `commit`), ring id, step, tick, expected result `ok` or the refusal reason, cue, state line, edits, outcome text; spec §Model predictions' replay table), `static let actions: [GeodeLocksmithAction]` (`:88`; built in a loop by `build()` `:100` over `fields(_:)` `:91`), `static func actionFifteenV2() -> [GeodeLocksmithAction]` (`:122`) |

State transitions: none (pure functions). The play's transitions (R03-G25-01) are only replayed.

Validation order of `solve`: budget → board → search. Result order: shared refusal → `.budget` or `undecided(work: 0)`;
nil outcome → `undecided(work: 0)`; unfinished → `undecided(work:)`; no best → `unsolvable`; `state(level, values:
best)` nil, `physicalJudge` not `solved`, `steps` nil or a step outside the variables or not ±1 → `undecided(work:)`;
cost 0 → `trivial`; else `solved`.

## Model rows (26; analyze A1)

Copied at analyze (2026-12-26) by a script from the g2502 model's output (`out.txt`, 223 lines), never typed by hand;
the prediction digest `b0d6decd…` was re-computed from that output and is equal, so the record does not depend on the
private model folder. Each level's full fingerprint and its `table` line in the format of contracts/solver.md §Tests
(analyze A2): edits with ASCII `+` and `-`, start line and start judgement, dead ends per constraint `c0,c1`,
breadth-first discovered count, reach, `verifies`, flag. The ten fixed fingerprints equal R03-G25-01's pins
(`GeodeLocksmithLevelTests.swift:38 … 47`); solver test 1 asserts the other 16. Sums (from the lines): works 6,428,
solutions 41, certificate entries 5,351, reach 79,806; 18 `solved` and 8 `unsolvable` lines, 16 with `verifies` true.
As installed the 26 `table` lines (`GeodeLocksmithSolverTests.swift:251 … 292`, a trailing backslash continuing a line)
and the 16 fingerprints of `fingerprints` (`:333`) equal this table (compared by script at the reconcile); every row
held on the first run (research §Tuning).

| Level | Fingerprint | `table` line |
|---|---|---|
| `r03-g25-fx-small` | `ed55e530990641e882eab00deedc3b03572a938b09b78c435ea14ab05da367c1` | `r03-g25-fx-small;solved;cut+,g1-,g2+,g2+;6;3;1;145;120;111,8;51/1/1;missing:2.-1;43/2/1;g1+ missing:-1.1;191;1080;true;false` |
| `r03-g25-cx-mass` | `9b14d993a579bb775cf9c9e63cbf94e3024c0b3a93d4a64eca386b8d9f09ac2d` | `r03-g25-cx-mass;unsolvable;-;4;0;0;121;100;100,0;51/1/1;missing:1.0;-;-;-;1080;false;true` |
| `r03-g25-cx-shape` | `74f063628f6f0ff214187c7454431248f4691108a4e5e85a4528d256161a63c5` | `r03-g25-cx-shape;unsolvable;-;4;0;0;121;100;44,56;00/0/0;missing:2.-2;-;-;-;1080;false;true` |
| `r03-g25-cx-cleave` | `0f8eb52e46cca980f128d139518ac9dffeda56d92070b82201892af614f15eec` | `r03-g25-cx-cleave;unsolvable;-;6;0;0;97;80;20,60;01/0/0;missing:2.-2;-;-;-;1080;false;true` |
| `r03-g25-solo` | `bb3d43ffc4bdcdfecc120b9aadb6bcc14a67d5a995706c68b80b676af52ec8e7` | `r03-g25-solo;solved;cut-,cut-,shift+;5;2;1;55;45;31,13;20/5/-1;missing:2.0;20/3/0;g2+ missing:2.0;52;180;true;false` |
| `r03-g25-locked` | `53b292fd3c1dec1899c6a4fd03d1907b3496f42d0143d85864aa8dbe06be7c26` | `r03-g25-locked;solved;cut+,cut+,g1+;5;2;1;49;40;28,11;00/2/0;missing:1.-1;10/4/0;g1+ excess:1.0;31;180;true;false` |
| `r03-g25-plain` | `3f0f5d09094d00042387e6f82cfd8979f0c30f272a9233893cd391769478b61e` | `r03-g25-plain;solved;cut-,cut-,shift+,g1+,g1+;8;3;1;97;80;62,17;04/3/-1;missing:0.-2;24/1/0;g1+ excess:0.-1;305;1080;true;false` |
| `r03-g25-deep` | `8548d8fcd228b1e375b7ef89d9fadce6f9d57f8c7f1c0a09646b7705ba3589b9` | `r03-g25-deep;solved;cut-,cut-,shift+,g2+,g2+;8;3;1;211;177;151,25;315/5/0;missing:2.-1;335/3/1;g1+ missing:0.1;1218;9072;true;false` |
| `r03-g25-wide` | `291a79b74e569c2ca88f7d9fe8e1f1cb9e3bc788546c455524b1fdbbfaf077bd` | `r03-g25-wide;solved;cut-,cut-,shift-,shift-,g1+,g3-;12;4;1;175;147;137,9;341/5/3;missing:0.-3;440/3/1;g1+ missing:1.-1;1294;9072;true;false` |
| `r03-g25-tight` | `864d147774d78b52db958e9e72d2c2c8e48ac2bd374dd4c4a58ba613e4333a8b` | `r03-g25-tight;solved;g2-;1;1;2;169;140;129,9;13/0/1;missing:0.-2;12/0/1;g1+ missing:0.-1;5;1080;true;false` |
| `r03-g25-cx-pinned` | `74f004640b102d1f1d22d20e40226a3832e83afd0362a46d31ce6dbf6cb4704a` | `r03-g25-cx-pinned;unsolvable;-;5;0;0;37;30;30,0;00/2/0;missing:1.-1;-;-;-;30;false;true` |
| `r03-g25-cx-short` | `b249cc15ccd19516d81d5f743810a9a00806b1b7e47a86eb24140b7f5811c218` | `r03-g25-cx-short;solved;cut+,g1-,g2+,g2+;3;3;1;145;120;111,8;51/1/1;missing:2.-1;43/2/1;g1+ missing:-1.1;191;1080;false;false` |
| `r03-g25-cx-flag` | `4beb07fb6b6136a0d9495a209cbb05413291aaa4370d24f74f4ac54ba89d50c7` | `r03-g25-cx-flag;solved;cut+,cut+,g1+;5;2;1;49;40;28,11;00/2/0;missing:1.-1;10/4/0;g1+ excess:1.0;31;180;false;true` |
| `r03-g25-worst` | `539d8d2e566e7618e407ba30237fc3214ae473326ed3eabf094bf471b0642385` | `r03-g25-worst;unsolvable;-;40;0;0;3145;2622;30,2592;000/0/-3;missing:0.-2;-;-;-;9072;false;true` |
| `r03-g25-sd-01` | `76778d49293f5ea4f38fd9793b3ae24a39841f3ca8bd63151f3ffeb82798b2d7` | `r03-g25-sd-01;solved;shift-,shift-,g1-,g2-;4;3;1;145;120;111,8;53/4/2;missing:1.-1;42/4/0;g1+ missing:1.-1;164;1080;true;false` |
| `r03-g25-sd-02` | `4b85c6a5afa8fe6a270a0af88f0f4c2b32c47e8f758106f45b4f30d2c5fdbf9e` | `r03-g25-sd-02;solved;shift-,shift-,g1+,g2+,g2+;5;3;2;97;80;64,14;22/3/2;missing:0.-2;34/3/0;g1+ missing:1.0;245;1080;true;false` |
| `r03-g25-sd-03` | `3986a9fc54e3cf3946f24b750e95d3a50b2ec0553c32a694123f94e16b361d5c` | `r03-g25-sd-03;solved;cut+,cut+,shift+,g1-,g2+,g2+,g2+,g3+,g3+,g3+;10;5;1;151;127;119,7;140/0/0;missing:1.-3;013/2/1;g1+ missing:-1.0;7994;9072;true;false` |
| `r03-g25-sd-04` | `170c350646f627c229a8fda8657a9e67d267129d0eb776d608e3a91aed6e2f46` | `r03-g25-sd-04;solved;cut+,shift+,shift+,shift+,g1-,g1-;7;3;2;73;62;48,12;550/4/-3;missing:-2.0;350/5/0;g1+ missing:-1.1;474;1512;true;false` |
| `r03-g25-sd-05` | `6f721e769a8aee9822e7a375755b174a6f0d7520542f3dcf5674e74c7e5a6de1` | `r03-g25-sd-05;solved;shift+,g1+,g1+,g1+,g2+;6;3;12;181;150;138,0;25/0/0;missing:1.-1;50/0/1;g1+ missing:1.-1;282;1080;true;false` |
| `r03-g25-sd-06` | `0cb2f2f327743dce49781569b810977702aaacaaf41997a8b54ea48068871124` | `r03-g25-sd-06;solved;g1-,g2+;3;2;7;175;147;140,0;153/2/3;missing:2.-1;003/2/3;g1+ missing:0.1;20;9072;true;false` |
| `r03-g25-sd-07` | `cf0c9314d219bc47f1984dc29bdbc82370fd57881dcdbfe9942928dccdbbcd7d` | `r03-g25-sd-07;solved;cut-,shift+,shift+,shift+,shift+,g1+,g2+,g3+,g3+,g3+;12;5;2;277;232;184,46;053/1/-3;missing:0.-1;100/0/1;g1+ missing:0.-1;5635;9072;true;false` |
| `r03-g25-sd-08` | `eb276b3dd4ab34a178470add7bf6f40213cc3465bcd9674cf4deea026f059ab0` | `r03-g25-sd-08;solved;cut-,shift-,g2+;3;3;3;49;40;24,13;03/3/0;missing:1.-2;04/2/-1;g2+ missing:-1.-1;36;180;true;false` |
| `r03-g25-sd-09` | `6b1595f43f8ff866146539db94f9685bdf75b18e7b06848c1acbe26bbe93be46` | `r03-g25-sd-09;unsolvable;-;2;0;0;91;75;66,9;52/4/0;missing:1.-1;-;-;-;1080;false;true` |
| `r03-g25-sd-10` | `1339c0f9e9e17891ab320849d935b6acee7bde4bd6d4a34283b5161f8805d209` | `r03-g25-sd-10;unsolvable;-;1;0;0;193;160;84,76;01/5/-1;excess:1.1;-;-;-;1080;false;true` |
| `r03-g25-sd-11` | `fe7127174e7a09737cfd60ba89ac8292f1f6e1137d6679f5c5eec50db504596b` | `r03-g25-sd-11;unsolvable;-;3;0;0;253;210;102,108;30/0/0;missing:1.0;-;-;-;1080;false;true` |
| `r03-g25-sd-12` | `0ba990a9127493730420b767934e40a0cfe00d0ffee95c4532716c7a427c76f4` | `r03-g25-sd-12;solved;cut+,cut+,shift-,shift-,shift-,g1+,g2+,g3-,g3-;11;5;1;127;107;85,21;520/2/3;missing:3.-1;034/4/0;g1+ missing:-1.1;4419;9072;true;false` |
